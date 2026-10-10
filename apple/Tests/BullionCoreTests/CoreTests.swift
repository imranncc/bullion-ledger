#if canImport(XCTest)
import XCTest
#else
import Foundation
#endif
@testable import BullionCore

final class CoreTests: XCTestCase {
    let now = ISO8601DateFormatter().date(from: "2026-11-11T16:00:00Z")!
    func quote(_ now: Date? = nil) -> MarketQuote {
        let date = now ?? self.now
        return MarketQuote(goldCAD: 4000, silverCAD: 50, goldAt: date, silverAt: date, fetchedAt: date, source: "TEST ONLY")
    }
    func holding(_ metal: Metal = .gold, count: Int = 10) -> Holding {
        var h = Holding(); h.name = "TEST ONLY"; h.metal = metal; h.quantity = count; h.purity = 1; return h
    }
    func request(_ h: Holding) -> SwapRequest {
        var r = SwapRequest(holdingID: h.id); r.sellBidCAD = 3900; r.buyAskCAD = 55; r.buyAvailableUnits = 100; r.quotedAt = now; r.sellCostCAD = 10; r.buyCostCAD = 20; return r
    }
    func store() -> LedgerStore { LedgerStore(url: FileManager.default.temporaryDirectory.appendingPathComponent("bullion-tests-\(UUID())/ledger.json")) }
    func testPrivateResaleUsesOnlyDatedBidsAndComparableSpot() {
        var recent = holding(.silver, count: 2)
        recent.observedAt = now; recent.observedBidCAD = 51
        var stale = holding(.gold, count: 1)
        stale.observedAt = now.addingTimeInterval(-86_401); stale.observedBidCAD = 3900
        var copper = holding(.copper, count: 1)
        copper.observedAt = now; copper.observedBidCAD = 0.25
        let result = ResaleEstimate(holdings: [recent, stale, copper, holding()], quote: quote(), now: now)
        XCTAssertEqual(result.bidValueCAD, 102.25, accuracy: 0.0001)
        XCTAssertEqual(result.coveredLots, 2)
        XCTAssertEqual(result.expiredLots, 1)
        XCTAssertEqual(result.comparableLots, 1)
        XCTAssertEqual(result.bidMinusSpotCAD, 2, accuracy: 0.0001)
    }

    func testRotationPlannerRejectsNonRotationMetals() {
        for metal in [Metal.platinum, .copper] {
            let lot = holding(metal, count: 1)
            XCTAssertThrowsError(try SwapPlanner.calculate(request(lot), holdings: [lot], quote: quote(), minimumCAD: 0, now: now))
        }
    }

    func testDailyChartRatesAreConvertedToCanadianDollarsPerOunce() throws {
        let body = Data(#"{"date":"2026-11-03","cad":{"xau":0.0002,"xag":0.0125}}"#.utf8)
        let day = try DailyMarketProvider.decode(body, for: "2026-11-03")
        XCTAssertEqual(day.goldCAD, 5000, accuracy: 0.00001)
        XCTAssertEqual(day.silverCAD, 80, accuracy: 0.00001)
        XCTAssertEqual(day.date.map(MarketDay.key), "2026-11-03")
        XCTAssertThrowsError(try DailyMarketProvider.decode(body, for: "2026-11-04"))
    }

    func testDailyChartRejectsMissingMetalAndImpossibleRates() {
        for fields in [#""xau":0,"xag":0.01"#, #""xau":0.001"#, #""xau":0.001,"xag":-1"#] {
            let body = Data("{\"date\":\"2026-11-03\",\"cad\":{\(fields)}}".utf8)
            XCTAssertThrowsError(try DailyMarketProvider.decode(body, for: "2026-11-03"))
        }
    }

    func testDailyChartRollsForwardAtUTCMidnightAndBackfillsGaps() throws {
        let before = try Date("2027-01-01T23:59:59Z", strategy: .iso8601)
        let full = Set(MarketDay.missingDates(before: before, knownDays: []).map(MarketDay.key))
        XCTAssertEqual(full.count, 30)
        XCTAssertTrue(MarketDay.missingDates(before: before, knownDays: full).isEmpty)
        let after = before.addingTimeInterval(2)
        let missing = MarketDay.missingDates(before: after, knownDays: full.subtracting(["2026-12-31"]))
        XCTAssertEqual(missing.map(MarketDay.key), ["2027-01-01", "2026-12-31"])
    }

    func testGramsPurityAndQuantity() throws {
        var h = holding(); h.weight = 31.1034768; h.unit = .grams; h.purity = 0.9999; h.quantity = 2
        try h.validate(); XCTAssertEqual(h.fineOunces, 1.9998, accuracy: 0.00000001)
    }
    func testInvalidHoldings() {
        var h = holding(); h.quantity = 0; XCTAssertThrowsError(try h.validate())
        h.quantity = 1; h.purity = 1.1; XCTAssertThrowsError(try h.validate())
        h.purity = 1; h.weight = .nan; XCTAssertThrowsError(try h.validate())
        h.weight = 1; h.costCAD = -1; XCTAssertThrowsError(try h.validate())
        h.costCAD = nil; h.observedBidCAD = 50; XCTAssertThrowsError(try h.validate())
    }
    func testKnownCostOnlyAndEmptyPortfolio() {
        var gold = holding(count: 1); gold.costCAD = 3000
        let v = Valuation(holdings: [gold, holding(.silver, count: 10)], quote: quote())
        XCTAssertEqual(v.totalCAD, 4500); XCTAssertEqual(v.knownCostGainCAD, 1000); XCTAssertEqual(v.costCoverageCount, 1)
        XCTAssertNil(Valuation(holdings: [], quote: quote()).silverFraction)
    }
    func testLegacyCostcoGrossReceiptsGainTheRewardOnlyOnce() throws {
        var receipt = holding(count: 2)
        receipt.costCAD = 1234.75
        receipt.notes = "Costco item TEST. Gross cost before Executive reward."
        var other = holding(.silver, count: 1)
        other.costCAD = 100.00
        other.notes = "Private purchase. Similar to a Costco item."
        var state = Ledger()
        state.holdings = [receipt, other]
        for _ in 0..<2 {
            let encoded = try LedgerStore.encode(state)
            state = try LedgerStore.decode(encoded)
            XCTAssertEqual(state.holdings[0].costCAD, 1234.75)
            XCTAssertEqual(state.holdings[0].effectiveRewardPolicy, .costcoExecutive)
            XCTAssertEqual(state.holdings[0].rewardCAD, 24.70)
            XCTAssertEqual(state.holdings[0].netCostCAD ?? -1, 1210.05, accuracy: 0.000001)
            XCTAssertEqual(state.holdings[1].effectiveRewardPolicy, .noReward)
            XCTAssertEqual(state.holdings[1].netCostCAD, 100.00)
        }
        let value = Valuation(holdings: state.holdings, quote: quote())
        XCTAssertEqual(value.totalCAD, 8050)
        XCTAssertEqual(value.knownCostCAD, 1310.05, accuracy: 0.000001)
        XCTAssertEqual(value.knownCostGainCAD, 6739.95, accuracy: 0.000001)

        state.holdings[0].rewardPolicy = .noReward
        let restored = try LedgerStore.decode(LedgerStore.encode(state))
        XCTAssertEqual(restored.holdings[0].rewardCAD, 0)
        XCTAssertEqual(restored.holdings[0].netCostCAD, 1234.75)
    }

    func testRewardUsesEligibleSubtotalAnnualMaximumAndConfirmedOverride() throws {
        var lot = holding()
        lot.rewardPolicy = .costcoExecutive
        XCTAssertNil(lot.netCostCAD)
        lot.costCAD = 100_000
        XCTAssertEqual(lot.rewardCAD, 1250)
        lot.eligibleSubtotalCAD = 115.25
        XCTAssertEqual(lot.rewardCAD, 2.31)
        lot.eligibleSubtotalCAD = 0
        XCTAssertEqual(lot.rewardCAD, 0)
        lot.eligibleSubtotalCAD = 100_001
        XCTAssertThrowsError(try lot.validate())
        lot.eligibleSubtotalCAD = nil
        lot.costCAD = 200
        lot.rewardPolicy = .confirmedAmount
        for invalid: Double? in [nil, -1, .nan, 201, 1.234] {
            lot.confirmedRewardCAD = invalid
            XCTAssertThrowsError(try lot.validate())
        }
        lot.confirmedRewardCAD = 3.55
        try lot.validate()
        XCTAssertEqual(lot.netCostCAD, 196.45)
        lot.confirmedRewardCAD = 0
        try lot.validate()
        XCTAssertEqual(lot.netCostCAD, 200)
        lot.rewardPolicy = .noReward
        XCTAssertThrowsError(try lot.validate())
    }
    func testFreshnessFutureStaleAndSkew() {
        XCTAssertTrue(quote().isFresh(at: now)); XCTAssertEqual(quote().ratio, 80)
        XCTAssertFalse(quote(now.addingTimeInterval(-86_401)).isFresh(at: now))
        XCTAssertFalse(quote(now.addingTimeInterval(301)).isFresh(at: now))
        var q = quote(); q.silverAt = now.addingTimeInterval(-3601); XCTAssertFalse(q.isFresh(at: now))
        q = quote(); q.goldCAD = .infinity; XCTAssertFalse(q.isFresh(at: now))
    }
    func testProviderContract() throws {
        let valid = Data(#"{"symbol":"XAU","currency":"CAD","price":4000,"updatedAt":"2026-11-11T16:00:00.000Z"}"#.utf8)
        XCTAssertEqual(try GoldAPIProvider.decode(valid, metal: .gold, now: now).0, 4000)
        XCTAssertThrowsError(try GoldAPIProvider.decode(valid, metal: .silver, now: now))
        for replacement in ["USD", "EUR"] {
            XCTAssertThrowsError(try GoldAPIProvider.decode(Data(String(decoding: valid, as: UTF8.self).replacingOccurrences(of: "CAD", with: replacement).utf8), metal: .gold, now: now))
        }
        XCTAssertThrowsError(try GoldAPIProvider.decode(valid, metal: .gold, now: now.addingTimeInterval(90_000)))
        XCTAssertThrowsError(try GoldAPIProvider.decode(Data("{}".utf8), metal: .gold, now: now))
        XCTAssertThrowsError(try GoldAPIProvider.decode(Data(String(decoding: valid, as: UTF8.self).replacingOccurrences(of: "4000", with: "-1").utf8), metal: .gold, now: now))
    }
    func testSwapCostsDenominationsAndResidual() throws {
        let h = holding(); let r = request(h)
        let result = try SwapPlanner.calculate(r, holdings: [h], quote: quote(), minimumCAD: 250, now: now)
        XCTAssertEqual(result.boughtUnits, 70); XCTAssertEqual(result.feesCAD, 30)
        XCTAssertEqual(result.purchaseCAD, 3850); XCTAssertEqual(result.residualCAD, 20)
        XCTAssertEqual(result.remainingSellUnits, 9); XCTAssertEqual(result.postGoldOunces, 9)
        XCTAssertEqual(result.postSilverOunces, 70); XCTAssertEqual(result.spotValueChangeIncludingCashCAD, -480)
    }
    func testNoOversellOrUnaffordablePiece() {
        let h = holding(count: 1); var r = request(h); r.sellUnits = 2
        XCTAssertThrowsError(try SwapPlanner.calculate(r, holdings: [h], quote: quote(), minimumCAD: 250, now: now))
        r.sellUnits = 1; r.buyFineOuncesPerUnit = 100
        XCTAssertThrowsError(try SwapPlanner.calculate(r, holdings: [h], quote: quote(), minimumCAD: 250, now: now))
        r.buyFineOuncesPerUnit = 1; r.buyAvailableUnits = 1
        XCTAssertThrowsError(try SwapPlanner.calculate(r, holdings: [h], quote: quote(), minimumCAD: 250, now: now))
    }
    func testReverseSwapAndAvailability() throws {
        let h = holding(.silver, count: 100); var r = request(h)
        r.sellUnits = 100; r.sellBidCAD = 49; r.buyAskCAD = 4100; r.buyAvailableUnits = 1
        let result = try SwapPlanner.calculate(r, holdings: [h], quote: quote(), minimumCAD: 250, now: now)
        XCTAssertEqual(result.boughtUnits, 1); XCTAssertEqual(result.postGoldOunces, 1); XCTAssertEqual(result.postSilverOunces, 0)
        XCTAssertEqual(result.residualCAD, 770)
    }
    func testStalePrivateQuoteAndFees() {
        let h = holding(); var r = request(h); r.quotedAt = now.addingTimeInterval(-86_401)
        XCTAssertThrowsError(try SwapPlanner.calculate(r, holdings: [h], quote: quote(), minimumCAD: 250, now: now))
        r.quotedAt = now; r.buyCostCAD = -1
        XCTAssertThrowsError(try r.validate())
    }
    func sampleLedger() -> Ledger {
        var s = Ledger(); let h = holding(); s.holdings = [h]; s.quote = quote(); s.swap = request(h); s.rules.enabled = true; return s
    }
    func testDisabledAndEmptyNoSignals() {
        var s = sampleLedger(); s.rules.enabled = false; Monitor.review(&s, now: now); XCTAssertTrue(s.events.isEmpty)
        s.rules.enabled = true; s.holdings = []; Monitor.review(&s, now: now); XCTAssertTrue(s.outbox.isEmpty)
    }
    func testLegacyLedgerWithNoAlertFieldsAndNoQuoteOffer() throws {
        let legacy = #"{"schemaVersion":1,"holdings":[],"rules":{"enabled":true,"targetSilver":0.1,"lowerSilver":0.075,"upperSilver":0.125,"minimumTradeCAD":250,"reviewDay":1,"cooldownDays":28},"events":[],"outbox":[],"quoteHistory":[]}"#
        var s = try LedgerStore.decode(Data(legacy.utf8))
        XCTAssertNil(s.rules.ratioRule)
        XCTAssertNil(s.rules.notifyDrift)
        s.holdings = [holding()]
        s.quote = quote()
        Monitor.review(&s, now: now)
        XCTAssertTrue(s.outbox.isEmpty)
        s.rules.notifyDrift = true
        Monitor.review(&s, now: now)
        Monitor.review(&s, now: now)
        XCTAssertEqual(s.outbox.count, 1)
        XCTAssertEqual(s.events.last?.kind, "allocation drift")
        s.swap = request(s.holdings[0])
        Monitor.review(&s, now: now)
        XCTAssertEqual(s.events.last?.kind, "review opportunity")
        XCTAssertEqual(s.outbox.count, 2)
    }

    func testCrossingsUseDistinctFreshSamplesHysteresisAndNewConfigBaseline() throws {
        var s = Ledger()
        s.rules.enabled = true
        s.rules.reviewDay = 28
        s.rules.ratioRule = RatioRule(lower: 60, upper: 80, resetDistance: 2)
        func sample(_ sec: Int, _ ratio: Double, stale: Bool = false) {
            let at = now.addingTimeInterval(Double(sec))
            s.quote = MarketQuote(goldCAD: ratio * 50, silverCAD: 50, goldAt: at, silverAt: at, fetchedAt: at)
            Monitor.review(&s, now: stale ? at.addingTimeInterval(90_000) : at)
        }
        sample(0, 81)   // first observation creates baseline, already above
        sample(1, 79)
        sample(2, 80)
        XCTAssertTrue(s.outbox.isEmpty)
        sample(3, 78)
        sample(4, 80, stale: true)
        XCTAssertTrue(s.outbox.isEmpty)
        sample(5, 80)
        sample(5, 80)
        sample(6, 79.9)
        sample(7, 80.1)
        XCTAssertEqual(s.outbox.count, 1)
        sample(8, 59)
        XCTAssertEqual(s.outbox.count, 2)
        sample(9, 61)
        sample(10, 59)
        XCTAssertEqual(s.outbox.count, 2)
        sample(11, 62)
        sample(12, 60)
        XCTAssertEqual(s.outbox.count, 3)
        XCTAssertTrue(s.events.allSatisfy { $0.kind == "ratio crossing" })
        s = try LedgerStore.decode(LedgerStore.encode(s))
        sample(13, 59)
        XCTAssertEqual(s.outbox.count, 3)
        s.rules.ratioRule = RatioRule(upper: 50, resetDistance: 1)
        sample(14, 59)
        XCTAssertEqual(s.outbox.count, 3)
        s.rules.enabled = false
        s.rules.enabled = true
        sample(15, 60)
        XCTAssertEqual(s.outbox.count, 3)
    }

    func testRatioRuleRequiresUsableUserThresholds() {
        XCTAssertThrowsError(try RatioRule().validate())
        XCTAssertThrowsError(try RatioRule(lower: 79, upper: 80, resetDistance: 2).validate())
        XCTAssertThrowsError(try RatioRule(upper: -1).validate())
    }

    func testMonthlyDedupAndCooldown() {
        var s = sampleLedger(); Monitor.review(&s, now: now); Monitor.review(&s, now: now)
        XCTAssertEqual(s.events.count, 1); XCTAssertEqual(s.outbox.count, 1); XCTAssertEqual(s.events.first?.kind, "review opportunity")
        let nextMonth = now.addingTimeInterval(21 * 86_400); s.quote = quote(nextMonth); s.swap?.quotedAt = nextMonth
        Monitor.review(&s, now: nextMonth); XCTAssertEqual(s.outbox.count, 1)
        let later = now.addingTimeInterval(30 * 86_400); s.quote = quote(later); s.swap?.quotedAt = later
        Monitor.review(&s, now: later); XCTAssertEqual(s.outbox.count, 2)
    }
    func testReviewDayAndNoFreshQuotes() {
        var s = sampleLedger(); s.rules.reviewDay = 12; Monitor.review(&s, now: now); XCTAssertTrue(s.events.isEmpty)
        s.rules.reviewDay = 1; s.quoteError = "offline"; Monitor.review(&s, now: now); XCTAssertTrue(s.events.isEmpty)
        s.quoteError = nil; s.quote = quote(now.addingTimeInterval(-90_000)); Monitor.review(&s, now: now); XCTAssertTrue(s.events.isEmpty)
    }
    func testDriftRequiresExecutableOfferAndCanRecoverSameMonth() {
        var s = sampleLedger(); let saved = s.swap; s.swap = nil
        Monitor.review(&s, now: now); XCTAssertEqual(s.events.count, 1); XCTAssertTrue(s.outbox.isEmpty)
        s.swap = saved; Monitor.review(&s, now: now); XCTAssertEqual(s.events.count, 2); XCTAssertEqual(s.outbox.count, 1)
    }
    func testRuleValidationAndOvershoot() {
        var s = sampleLedger(); s.rules.lowerSilver = 0.2; XCTAssertThrowsError(try s.validate())
        s = sampleLedger(); s.swap?.sellUnits = 9; s.swap?.buyAvailableUnits = 1000
        XCTAssertFalse(AllocationBandStrategy().evaluate(ledger: s, now: now).opportunity)
    }
    func testRoundTripBackupAndCorruptionPreserved() throws {
        let store = store(); XCTAssertTrue(try store.load().holdings.isEmpty)
        _ = try store.transaction { $0 = sampleLedger() }
        _ = try store.transaction { $0.holdings[0].notes = "edited" }
        XCTAssertEqual(try store.load().holdings[0].notes, "edited")
        let backup = try LedgerStore.decode(Data(contentsOf: URL(fileURLWithPath: store.url.path + ".backup")))
        XCTAssertEqual(backup.holdings[0].notes, "")
        try Data("corrupt".utf8).write(to: store.url)
        XCTAssertThrowsError(try store.transaction { $0 = Ledger() })
        XCTAssertEqual(try String(contentsOf: store.url, encoding: .utf8), "corrupt")
    }
    func testExplicitRecoveryPreservesCorruptFile() throws {
        let store = store()
        _ = try store.transaction { $0 = sampleLedger() }
        _ = try store.transaction { $0.holdings[0].notes = "newer" }
        try Data("damaged-original".utf8).write(to: store.url)
        let recovered = try store.restoreBackup()
        XCTAssertEqual(recovered.holdings.count, 1)
        let archives = try FileManager.default.contentsOfDirectory(at: store.url.deletingLastPathComponent(), includingPropertiesForKeys: nil).filter { $0.lastPathComponent.contains("before-recovery") }
        XCTAssertEqual(archives.count, 1)
        XCTAssertEqual(try String(contentsOf: archives[0], encoding: .utf8), "damaged-original")
    }
    func testImportRejectsUnknownVersionDuplicateAndFractionalPieces() throws {
        var s = sampleLedger(); s.schemaVersion = 2; XCTAssertThrowsError(try LedgerStore.encode(s))
        s = sampleLedger(); s.holdings.append(s.holdings[0]); XCTAssertThrowsError(try LedgerStore.encode(s))
        let data = try LedgerStore.encode(sampleLedger())
        let text = String(decoding: data, as: UTF8.self).replacingOccurrences(of: "\"quantity\" : 10", with: "\"quantity\" : 1.5")
        XCTAssertThrowsError(try LedgerStore.decode(Data(text.utf8)))
    }
    func testImportMetadataValidation() throws {
        var state = sampleLedger(); state.lastReviewMonth = "2026-99"
        XCTAssertThrowsError(try LedgerStore.encode(state))
        state = sampleLedger(); Monitor.review(&state, now: now)
        state.outbox[0].attempts = -1; XCTAssertThrowsError(try LedgerStore.encode(state))
        state.outbox[0].attempts = 0
        state.outbox.append(NotificationItem(eventID: state.outbox[0].eventID, createdAt: now))
        XCTAssertThrowsError(try LedgerStore.encode(state))
    }
    func testExportCannotOverwriteLiveOrBackup() throws {
        let store = store(); _ = try store.transaction { _ in }
        XCTAssertThrowsError(try store.export(to: store.url))
        XCTAssertThrowsError(try store.export(to: URL(fileURLWithPath: store.url.path + ".backup")))
    }
}

struct FailingProvider: QuoteProvider {
    func fetch(now: Date) async throws -> MarketQuote { throw LedgerError.invalid("TEST network unavailable") }
}
actor CountingProvider: QuoteProvider {
    var calls = 0
    func fetch(now: Date) async throws -> MarketQuote {
        calls += 1
        return MarketQuote(goldCAD: 4000, silverCAD: 50, goldAt: now, silverAt: now, fetchedAt: now, source: "TEST ONLY")
    }
}
final class MonitorTests: XCTestCase, @unchecked Sendable {
    func store() -> LedgerStore { LedgerStore(url: FileManager.default.temporaryDirectory.appendingPathComponent("bullion-monitor-tests-\(UUID())/ledger.json")) }
    func testFailurePreservesLastValidQuote() async throws {
        let store = store(); let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let q = MarketQuote(goldCAD: 4000, silverCAD: 50, goldAt: now, silverAt: now, fetchedAt: now)
        _ = try store.transaction { $0.quote = q }
        let state = try await Monitor.refresh(store: store, provider: FailingProvider(), now: now)
        XCTAssertEqual(state.quote, q); XCTAssertNotNil(state.quoteError)
    }
    func testRefreshCacheAndDailyThrottle() async throws {
        let store = store(); let provider = CountingProvider(); let now = Date()
        _ = try store.transaction { $0.rules.enabled = true }
        _ = try await Monitor.check(store: store, provider: provider, now: now)
        _ = try await Monitor.check(store: store, provider: provider, now: now.addingTimeInterval(3600))
        _ = try await Monitor.refresh(store: store, provider: provider, now: now.addingTimeInterval(100))
        let calls = await provider.calls; XCTAssertEqual(calls, 1)
        _ = try await Monitor.check(store: store, provider: provider, now: now.addingTimeInterval(86_400))
        let next = await provider.calls; XCTAssertEqual(next, 2)
    }
    func testForegroundRefreshRateIsBoundedAndSharedWithRules() async throws {
        let store = store()
        let provider = CountingProvider()
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        _ = try store.transaction { $0.rules.enabled = true }
        _ = try await Monitor.refresh(store: store, provider: provider, now: now, minimumFetchInterval: 60)
        _ = try await Monitor.check(store: store, provider: provider, now: now.addingTimeInterval(59), force: true, minimumFetchInterval: 60)
        let first = await provider.calls
        XCTAssertEqual(first, 1)
        _ = try await Monitor.check(store: store, provider: provider, now: now.addingTimeInterval(60), force: true, minimumFetchInterval: 60)
        let second = await provider.calls
        XCTAssertEqual(second, 2)
    }
    func testDisabledDoesNotFetch() async throws {
        let provider = CountingProvider(); _ = try await Monitor.check(store: store(), provider: provider)
        let calls = await provider.calls; XCTAssertEqual(calls, 0)
    }
    func testOutboxSimulatedAndDisabledAreNotDelivered() async throws {
        let store = store(); let event = Activity(at: Date(), kind: "TEST", message: "TEST", key: "test")
        _ = try store.transaction { $0.events = [event]; $0.outbox = [NotificationItem(eventID: event.id, createdAt: Date())] }
        let simulated = try await Monitor.deliver(store: store, provider: TestNotifications())
        XCTAssertEqual(simulated.outbox[0].status, .simulated); XCTAssertEqual(simulated.outbox[0].attempts, 1)
        let repeated = try await Monitor.deliver(store: store, provider: TestNotifications())
        XCTAssertEqual(repeated.outbox[0].attempts, 1)
        _ = try store.transaction { $0.outbox[0].status = .queued }
        let disabled = try await Monitor.deliver(store: store)
        XCTAssertEqual(disabled.outbox[0].status, .disabled)
    }
}
