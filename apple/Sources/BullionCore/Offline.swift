import Foundation

public enum Sample {
    public static let time = ISO8601DateFormatter().date(from: "2026-11-15T17:00:00Z")!
    public static var quote: MarketQuote {
        MarketQuote(goldCAD: 3000, silverCAD: 32, goldAt: time, silverAt: time, fetchedAt: time)
    }
    public static func lot(_ metal: Metal = .gold, count: Int = 2) -> Holding {
        var h = Holding()
        h.name = "Example " + metal.rawValue
        h.metal = metal
        h.acquiredAt = time
        h.quantity = count
        h.weight = 0.5
        h.purity = 1
        return h
    }
}

// Compare only user-editable fields. A monitor tick must not cause a write conflict.
struct Portfolio: Equatable {
    let holdings: [Holding]
    let rules: Rules
    let swap: SwapRequest?
    let products: [BullionProduct]?
    init(_ state: Ledger) {
        holdings = state.holdings
        rules = state.rules
        swap = state.swap
        products = state.customProducts
    }
    var writer: Int {
        if holdings.contains(where: { $0.rewardPolicy != nil || $0.confirmedRewardCAD != nil || $0.eligibleSubtotalCAD != nil }) { return 3 }
        if products?.isEmpty == false || holdings.contains(where: {
            $0.serialNumber != nil || $0.manufacturer != nil || $0.vendorItemNumber != nil ||
            $0.usesFineWeight != nil || !Metal.rotationMetals.contains($0.metal) ||
            ![WeightUnit.grams, .troyOunces].contains($0.unit)
        }) { return 2 }
        return 1
    }
    func write(to state: inout Ledger, expected: Portfolio, version: Int) throws {
        try require(Portfolio(state) == expected, "Review changed data first.")
        try require((1...3).contains(version) && version >= max(writer, expected.writer), "Unsupported writer.")
        var next = state
        next.holdings = holdings
        next.rules = rules
        next.swap = swap
        next.customProducts = products
        try next.validate()
        state = next
    }
}

public enum QuoteCard {
    public static func reuse(_ quote: MarketQuote?, at now: Date) -> Bool {
        guard let quote, quote.isFresh(at: now) else { return false }
        return (0..<900).contains(now.timeIntervalSince(quote.fetchedAt))
    }
    public static func text(_ quote: MarketQuote?, at now: Date) -> String {
        guard let quote else { return "Unavailable" }
        guard quote.isFresh(at: now) else { return "Stale" }
        return "Gold / silver " + Display.number(quote.ratio)
    }
}

public struct Candle: Identifiable {
    public var id: Date { start }
    public let start: Date
    public let open, high, low, close: Double
    public static func hours(_ values: [Date: Double], through end: Date) -> [Self] {
        let rows = values.filter { $0.key <= end && positive($0.value) }
        return Dictionary(grouping: rows.keys) { floor($0.timeIntervalSince1970 / 3600) }
            .compactMap { hour, times -> Self? in
                let prices = times.sorted().compactMap { rows[$0] }
                guard let first = prices.first, let last = prices.last,
                      let high = prices.max(), let low = prices.min() else { return nil }
                return Self(start: Date(timeIntervalSince1970: hour * 3600), open: first, high: high, low: low, close: last)
            }.sorted { $0.start < $1.start }
    }
    public static func example(_ metal: Metal) -> [Self] {
        guard let price = Sample.quote.priceIfAvailable(metal) else { return [] }
        let changes = [0.98, 0.99, 0.97, 1.01, 1.02, 0.99, 1.03, 1.01, 1.02, 1.0, 0.99, 1.0]
        let points = Dictionary(uniqueKeysWithValues: changes.enumerated().map {
            (Sample.time.addingTimeInterval(Double($0.offset - changes.count) * 1200), price * $0.element)
        })
        return hours(points, through: Sample.time)
    }
}

struct AlertGate {
    var consent: Date?
    var permitted = false
    func pending(_ state: Ledger, at now: Date) -> [NotificationItem] {
        guard permitted, let consent, state.rules.enabled, state.quoteError == nil,
              state.quote?.isFresh(at: now) == true else { return [] }
        let known = Set(state.events.map(\.id))
        return state.outbox.filter {
            known.contains($0.eventID) && $0.status == .queued &&
            $0.createdAt >= consent && (0..<86400).contains(now.timeIntervalSince($0.createdAt))
        }
    }
}

enum SyncChoice: Equatable {
    case unchanged, pull, push, review
    static func compare(base: Portfolio?, local: Portfolio, remote: Portfolio) -> Self {
        if local == remote { return .unchanged }
        guard let base else { return .review }
        if local == base { return .pull }
        if remote == base { return .push }
        return .review
    }
}

struct Preview {
    let local: Portfolio
    let remote: Portfolio
    func pull(into state: inout Ledger, current: Ledger) throws {
        try require(remote == Portfolio(current), "Remote changed after preview.")
        try remote.write(to: &state, expected: local, version: 3)
    }
}
