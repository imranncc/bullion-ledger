import Foundation

public struct StrategyDecision: Sendable {
    public var opportunity: Bool
    public var reason: String
    public init(opportunity: Bool, reason: String) { self.opportunity = opportunity; self.reason = reason }
}
/// Research candidates must implement this interface and be explicitly selected in a future version.
public protocol ReviewStrategy: Sendable {
    var id: String { get }
    func evaluate(ledger: Ledger, now: Date) -> StrategyDecision
}
public struct AllocationBandStrategy: ReviewStrategy {
    public let id = "allocation-band-paper-v1"
    public init() {}
    public func evaluate(ledger: Ledger, now: Date) -> StrategyDecision {
        guard let quote = ledger.quote, quote.isFresh(at: now), ledger.quoteError == nil else { return .init(opportunity: false, reason: "Fresh, verified market data required.") }
        let valuation = Valuation(holdings: ledger.holdings, quote: quote)
        guard let silver = valuation.silverFraction else { return .init(opportunity: false, reason: "No holdings to review.") }
        let rules = ledger.rules
        guard silver < rules.lowerSilver || silver > rules.upperSilver else { return .init(opportunity: false, reason: "Silver allocation is within configured bands.") }
        let drift = "Silver \((silver * 100).formatted(.number.precision(.fractionLength(2))))% outside \(rules.lowerSilver * 100)–\(rules.upperSilver * 100)% bands."
        guard let request = ledger.swap else { return .init(opportunity: false, reason: drift + " Enter actual bid/ask, costs and physical units in the swap planner.") }
        do {
            let result = try SwapPlanner.calculate(request, holdings: ledger.holdings, quote: quote, minimumCAD: rules.minimumTradeCAD, now: now)
            try require((silver < rules.lowerSilver && result.sellMetal == .gold) || (silver > rules.upperSilver && result.sellMetal == .silver), "Saved swap moves in the wrong direction.")
            try require(abs(result.postSilverFraction - rules.targetSilver) < abs(silver - rules.targetSilver), "Whole-piece swap does not improve distance from the target.")
            return .init(opportunity: true, reason: "Review opportunity — unvalidated paper rule. \(drift) Sell \(request.sellUnits) \(result.sellMetal.rawValue) pieces; buy \(result.boughtUnits) \(result.sellMetal.other.rawValue) pieces. Bid \(Display.cad(request.sellBidCAD))/fine oz, ask \(Display.cad(request.buyAskCAD))/fine oz; fees \(Display.cad(result.feesCAD)); purchase \(Display.cad(result.purchaseCAD)); cash remaining \(Display.cad(result.residualCAD)); post-trade silver \(Display.number(result.postSilverFraction * 100))%. Private quote \(request.quotedAt.ISO8601Format()); gold \(quote.goldAt.ISO8601Format()); silver \(quote.silverAt.ISO8601Format()). No trade executed; taxes and execution risk require review.")
        } catch { return .init(opportunity: false, reason: drift + " " + error.localizedDescription) }
    }
}
public protocol NotificationProvider: Sendable {
    func send(_ item: NotificationItem, event: Activity) async -> (DeliveryStatus, String)
}
public struct DisabledNotifications: NotificationProvider {
    public init() {}
    public func send(_ item: NotificationItem, event: Activity) async -> (DeliveryStatus, String) { (.disabled, "Push transport is unconfigured. Nothing sent.") }
}
public struct TestNotifications: NotificationProvider {
    public init() {}
    public func send(_ item: NotificationItem, event: Activity) async -> (DeliveryStatus, String) { (.simulated, "TEST delivery recorded locally. No network notification sent.") }
}
public enum Monitor {
    public static func refresh(store: LedgerStore, provider: any QuoteProvider = GoldAPIProvider(), now: Date = Date(), minimumFetchInterval: TimeInterval = 900) async throws -> Ledger {
        // Reserve the fetch before I/O, preventing app/CLI concurrent or aggressive polling.
        var shouldFetch = false
        let reserved = try store.transaction { ledger in
            if let attempt = ledger.lastFetchAttempt, now.timeIntervalSince(attempt) < minimumFetchInterval { return }
            ledger.lastFetchAttempt = now; shouldFetch = true
        }
        if !shouldFetch { return reserved }
        do {
            let quote = try await provider.fetch(now: now)
            try quote.validate(); try require(quote.isFresh(at: now), "Provider returned stale quotes.")
            return try store.transaction { state in
                state.quote = quote; state.quoteError = nil
                // One local observation per UTC day. This is not a monthly average or a backtest.
                let day = String(now.ISO8601Format().prefix(10))
                if state.quoteHistory.last.map({ String($0.fetchedAt.ISO8601Format().prefix(10)) == day }) == true { state.quoteHistory.removeLast() }
                state.quoteHistory.append(quote); state.quoteHistory = Array(state.quoteHistory.suffix(400))
            }
        } catch {
            try Task.checkCancellation()
            return try store.transaction { $0.quoteError = error.localizedDescription }
        }
    }
    public static func review(_ state: inout Ledger, now: Date, strategy: any ReviewStrategy = AllocationBandStrategy()) {
        guard state.rules.enabled, let quote = state.quote, quote.isFresh(at: now), state.quoteError == nil else { return }
        reviewRatio(&state, quote: quote, now: now)
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "America/Toronto")!
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        guard (parts.day ?? 0) >= state.rules.reviewDay else { return }
        let month = String(format: "%04d-%02d", parts.year!, parts.month!)
        guard state.lastReviewMonth != month else { return }
        let decision = strategy.evaluate(ledger: state, now: now)
        if !decision.opportunity, state.rules.notifyDrift == true,
           let fraction = Valuation(holdings: state.holdings, quote: quote).silverFraction,
           fraction < state.rules.lowerSilver || fraction > state.rules.upperSilver {
            let key = "allocation-drift:" + month
            if !state.events.contains(where: { $0.key == key }) {
                let reason = "Silver represents " + Display.number(fraction * 100) + "% of your combined gold and silver value, outside your " + Display.number(state.rules.lowerSilver * 100) + "–" + Display.number(state.rules.upperSilver * 100) + "% band. Review your holdings and current private offers."
                record(&state, event: Activity(at: now, kind: "allocation drift", message: reason, key: key), notify: true)
            }
            return
        }
        // Missing executable inputs are recorded, but may be corrected and reviewed later that month.
        let key = "\(strategy.id):\(month):\(decision.opportunity ? "opportunity" : "status")"
        guard !state.events.contains(where: { $0.key == key }) else { return }
        if decision.opportunity {
            if let recent = state.events.last(where: { $0.kind == "review opportunity" }), now.timeIntervalSince(recent.at) < Double(state.rules.cooldownDays) * 86_400 { return }
            state.lastReviewMonth = month
        }
        let event = Activity(at: now, kind: decision.opportunity ? "review opportunity" : "review status", message: decision.reason, key: key)
        record(&state, event: event, notify: decision.opportunity)
    }
    static func record(_ state: inout Ledger, event: Activity, notify: Bool) {
        state.events.append(event)
        if notify { state.outbox.append(NotificationItem(eventID: event.id, createdAt: event.at)) }
        // Keep referential integrity while bounding persisted history.
        if state.events.count > 2_000 { state.events.removeFirst(state.events.count - 2_000) }
        let ids = Set(state.events.map(\.id)); state.outbox.removeAll { !ids.contains($0.eventID) }
    }
    public static func check(store: LedgerStore, provider: any QuoteProvider = GoldAPIProvider(), now: Date = Date(), force: Bool = false, minimumFetchInterval: TimeInterval = 900, strategy: any ReviewStrategy = AllocationBandStrategy()) async throws -> Ledger {
        let initial = try store.load()
        guard initial.rules.enabled else { return initial }
        if !force, let last = initial.lastMonitorCheck, now.timeIntervalSince(last) < 20 * 3_600 { return initial }
        _ = try await refresh(store: store, provider: provider, now: now, minimumFetchInterval: minimumFetchInterval)
        try Task.checkCancellation()
        return try store.transaction { state in
            state.lastMonitorCheck = now
            review(&state, now: now, strategy: strategy)
        }
    }
    public static func deliver(store: LedgerStore, provider: any NotificationProvider = DisabledNotifications()) async throws -> Ledger {
        let snapshot = try store.load()
        for item in snapshot.outbox where item.status == .queued {
            guard let event = snapshot.events.first(where: { $0.id == item.eventID }) else { continue }
            let (status, detail) = await provider.send(item, event: event)
            _ = try store.transaction { state in
                guard let index = state.outbox.firstIndex(where: { $0.id == item.id && $0.status == .queued }) else { return }
                state.outbox[index].status = status; state.outbox[index].detail = detail; state.outbox[index].attempts += 1
            }
        }
        return try store.load()
    }
}
