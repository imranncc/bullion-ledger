import Foundation
import XCTest
@testable import BullionCore

final class DecisionMonitorTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_740_000_000)

    private func holding(_ metal: Metal, pieces: Int) -> Holding {
        var lot = Holding()
        lot.name = "Fixture"
        lot.quantity = pieces
        lot.metal = metal
        lot.purity = 1
        return lot
    }

    private func ledger(gold: Int, silver: Int) -> Ledger {
        var state = Ledger()
        if gold > 0 { state.holdings.append(holding(.gold, pieces: gold)) }
        if silver > 0 { state.holdings.append(holding(.silver, pieces: silver)) }
        state.quote = MarketQuote(goldCAD: 100, silverCAD: 1, goldAt: now, silverAt: now, fetchedAt: now)
        state.rules.minimumTradeCAD = 0
        return state
    }

    private func review(_ ledger: Ledger, plan: PurchaseAssumptions = PurchaseAssumptions()) -> ReviewReading {
        DecisionMonitor.evaluate(ledger, assumptions: plan, at: now)
    }

    private func offer(_ holding: Holding, sellUnits: Int = 1, bid: Double, ask: Double, available: Int) -> SwapRequest {
        var offer = SwapRequest(holdingID: holding.id)
        offer.sellUnits = sellUnits
        offer.sellBidCAD = bid
        offer.buyAskCAD = ask
        offer.buyAvailableUnits = available
        offer.quotedAt = now
        return offer
    }

    func testManualAssessmentWorksWithAutomatedRulesOff() {
        let state = ledger(gold: 1, silver: 11)
        XCTAssertEqual(review(state).action, .hold)
        XCTAssertEqual(review(state).ratio, 100)
    }

    func testMissingAndStalePricesSuspendRecommendations() {
        var state = ledger(gold: 5, silver: 5)
        let plan = PurchaseAssumptions(budgetCAD: 500)
        state.quote?.goldAt = now.addingTimeInterval(-25 * 3600)
        XCTAssertEqual(review(state, plan: plan).action, .waiting)
        state.quote = nil
        XCTAssertEqual(review(state, plan: plan).action, .waiting)
    }

    func testContributionChoosesWholePiecesNearTargetAndIncludesBothCosts() throws {
        let state = ledger(gold: 1, silver: 1)
        let plan = PurchaseAssumptions(budgetCAD: 20, premiumPercent: 10, feeCAD: 1)
        let result = review(state, plan: plan)
        XCTAssertEqual(result.action, .contribution)
        XCTAssertEqual(try XCTUnwrap(result.afterSilverFraction), 11.0 / 111.0, accuracy: 0.00001)
        XCTAssertEqual(try XCTUnwrap(result.remainingCashCAD), 8, accuracy: 0.000001)
        XCTAssertEqual(review(state, plan: PurchaseAssumptions(budgetCAD: 1, feeCAD: 2)).action, .hold)
    }

    func testExecutableRatioAndReverseBreakEvenForBothDirections() throws {
        var state = ledger(gold: 100, silver: 1000)
        state.rules.ratioRule = RatioRule(upper: 99)
        state.swap = offer(state.holdings[0], bid: 100, ask: 1, available: 100)
        state.swap?.sellCostCAD = 1
        let intoSilver = review(state, plan: PurchaseAssumptions(returnCostPercent: 2))
        XCTAssertEqual(intoSilver.action, .swap)
        XCTAssertEqual(try XCTUnwrap(intoSilver.offerRatio), 99, accuracy: 0.00001)
        XCTAssertEqual(try XCTUnwrap(intoSilver.returnBreakEven), 97.02, accuracy: 0.00001)
        XCTAssertTrue(intoSilver.returnBuysGold)
        state.rules.ratioRule = RatioRule(lower: 101)
        state.swap = offer(state.holdings[1], sellUnits: 100, bid: 1, ask: 100, available: 1)
        let intoGold = review(state, plan: PurchaseAssumptions(returnCostPercent: 2))
        XCTAssertEqual(intoGold.action, .swap)
        XCTAssertFalse(intoGold.returnBuysGold)
        XCTAssertEqual(try XCTUnwrap(intoGold.returnBreakEven), 100 / 0.98, accuracy: 0.00001)
    }

    func testFeeAdjustedRatioAndOvershootingTheBandPreventSwap() {
        var state = ledger(gold: 100, silver: 1000)
        state.rules.ratioRule = RatioRule(upper: 100)
        state.swap = offer(state.holdings[0], bid: 99.8, ask: 1, available: 100)
        XCTAssertEqual(review(state).action, .hold)
        state.swap = offer(state.holdings[0], sellUnits: 10, bid: 100, ask: 1, available: 1000)
        XCTAssertEqual(review(state).action, .hold)
    }

    func testStaleOffersAndLossLimitCannotTriggerSwap() {
        var state = ledger(gold: 100, silver: 100)
        state.swap = offer(state.holdings[0], bid: 80, ask: 1, available: 80)
        XCTAssertEqual(review(state).action, .hold)
        let highLimit = PurchaseAssumptions(maximumSwapCostPercent: 25)
        XCTAssertEqual(review(state, plan: highLimit).action, .swap)
        state.swap?.quotedAt = now.addingTimeInterval(-90_000)
        XCTAssertEqual(review(state, plan: highLimit).action, .hold)
    }

    func testDeviceCheckUsesInjectedAssumptionsAndLeavesDriftInformational() async throws {
        let suite = "bullion-monitor-fixture-" + UUID().uuidString
        
        
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LedgerStore(url: folder.appendingPathComponent("ledger.json"))
        var state = ledger(gold: 100, silver: 100)
        state.lastFetchAttempt = now
        state.rules.enabled = true
        state.rules.notifyDrift = true
        state.swap = offer(state.holdings[0], bid: 80, ask: 1, available: 80)
        try store.transaction { $0 = state }

        let initial = DecisionReviewStrategy(assumptions: PurchaseAssumptions())
        let held = try await Monitor.check(store: store, now: now, force: true, strategy: initial)
        XCTAssertEqual(held.events.map(\.kind), ["allocation drift"])
        XCTAssertFalse(initial.evaluate(ledger: held, now: now).opportunity)

        
        let withCash = DecisionReviewStrategy(assumptions: PurchaseAssumptions(budgetCAD: 200))
        let saved = try await Monitor.check(store: store, now: now, force: true, strategy: withCash)
        XCTAssertEqual(saved.events.last?.kind, "review opportunity")
        XCTAssertTrue(saved.events.last?.message.contains("Review a silver purchase") == true)
        XCTAssertEqual(saved.outbox.count, 2)
        let repeatCheck = try await Monitor.check(store: store, now: now, force: true, strategy: withCash)
        XCTAssertEqual(repeatCheck.outbox.count, 2)
    }

    func testScenarioTreatsStaleSupplementalPricesAsMissing() throws {
        var quote = try XCTUnwrap(ledger(gold: 1, silver: 0).quote)
        quote.platinumCAD = 400
        quote.platinumAt = now.addingTimeInterval(-90_000)
        quote.copperCAD = 2
        quote.copperAt = now
        let prices = DecisionMonitor.scenarioPrices(quote, at: now)
        XCTAssertNil(prices[.platinum])
        XCTAssertEqual(prices[.copper], 2)
        XCTAssertEqual(prices[.gold], 100)
    }

    func testPortfolioScenariosRequireEveryHeldMetalAndUseItsFineContent() throws {
        let lots = [holding(.platinum, pieces: 2), holding(.copper, pieces: 10)]
        XCTAssertNil(DecisionMonitor.scenario(holdings: lots, pricesCAD: [.platinum: 300], moves: [:]))
        let result = try XCTUnwrap(DecisionMonitor.scenario(holdings: lots, pricesCAD: [.platinum: 300, .copper: 2], moves: [.platinum: 0.1, .copper: -0.5]))
        XCTAssertEqual(result.baseline, 620, accuracy: 0.0001)
        XCTAssertEqual(result.projected, 670, accuracy: 0.0001)
    }
}
