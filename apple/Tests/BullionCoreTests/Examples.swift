import XCTest
@testable import BullionCore

class ExampleTests: XCTestCase {
    let now = Sample.time
    var q = Sample.quote
    var h = Sample.lot()
    var s = fixture()
    var remote = fixture()
    var chart = ChartPrices()
    var draft = Draft()
    var gate = AlertGate(consent: Sample.time, permitted: true)
    var day = MarketDay(day: "2026-11-14", goldCAD: 3000, silverCAD: 32)
    lazy var offer: SwapRequest = {
        var r = SwapRequest(holdingID: h.id)
        r.sellUnits = 2
        r.sellBidCAD = 2900
        r.buyAskCAD = 32
        r.buyAvailableUnits = 200
        r.quotedAt = now
        return r
    }()

    static func fixture() -> Ledger {
        var state = Ledger()
        var lot = Sample.lot()
        lot.id = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        state.holdings = [lot]
        state.quote = Sample.quote
        state.rules.enabled = true
        let event = Activity(at: Sample.time, kind: "review", message: "Example", key: "one")
        state.events = [event]
        state.outbox = [NotificationItem(eventID: event.id, createdAt: Sample.time)]
        return state
    }

    func at(_ seconds: Double) -> Date { now.addingTimeInterval(seconds) }
    func valid(_ lot: Holding) -> Bool { (try? lot.validate()) != nil }
    func saveable(_ state: Ledger) -> Bool { (try? LedgerStore.encode(state)) != nil }
    func value(_ lots: [Holding], _ quote: MarketQuote) -> Valuation { Valuation(holdings: lots, quote: quote) }
    func resale(_ lot: Holding, _ quote: MarketQuote) -> ResaleEstimate {
        ResaleEstimate(holdings: [lot], quote: quote, now: now)
    }
    func swap(_ request: SwapRequest, _ minimum: Double = 0) -> SwapResult? {
        try? SwapPlanner.calculate(request, holdings: [h], quote: q, minimumCAD: minimum, now: now)
    }
    func rule(_ low: Double?, _ high: Double?, _ gap: Double) -> Bool {
        (try? RatioRule(lower: low, upper: high, resetDistance: gap).validate()) != nil
    }
    func accept(_ new: Ledger, _ old: Ledger, _ version: Int) -> Bool {
        var copy = old
        return (try? Portfolio(new).write(to: &copy, expected: Portfolio(old), version: version)) != nil
    }
    var baseline: Portfolio { Portfolio(Self.fixture()) }
    func direction(_ a: Ledger, _ b: Ledger) -> SyncChoice {
        SyncChoice.compare(base: baseline, local: Portfolio(a), remote: Portfolio(b))
    }
    func pull(_ local: inout Ledger, _ current: Ledger) -> Bool {
        (try? Preview(local: baseline, remote: baseline).pull(into: &local, current: current)) != nil
    }
    func replace(_ local: inout Ledger, _ current: Ledger) -> Bool {
        (try? Portfolio(current).write(to: &local, expected: baseline, version: 3)) != nil
    }
    func pending(_ state: Ledger) -> Int { gate.pending(state, at: now).count }
    func marks(_ metric: MarketMetric, _ period: MarketPeriod = .day) -> [PriceMark] {
        chart.series(metric: metric, period: period, quote: nil, now: now)
    }
    var bars: [Candle] {
        Candle.hours([at(-30): 2, at(-40): 8, at(-20): 10, at(-10): 7], through: now)
    }
    func scenario(_ move: Double) -> (baseline: Double, projected: Double)? {
        DecisionMonitor.scenario(holdings: [h], pricesCAD: [.gold: 3000], moves: [.gold: move])
    }
}
