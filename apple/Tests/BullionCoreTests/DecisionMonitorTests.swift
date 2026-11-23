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












}
