import XCTest
@testable import BullionCore

final class TradeExecutionTests: ExampleTests {
    func testMatchTheWebExampleAfterBothFees() {
        offer.sellCostCAD = 10
        offer.buyCostCAD = 10
        XCTAssertTrue(swap(offer)?.boughtUnits == 90 && swap(offer)?.residualCAD == 0)
    }
    func testKeepChangeAfterWholePieceRounding() {
        XCTAssertTrue(swap(offer)?.residualCAD == 20)
    }
    func testRespectTheAvailablePieceCountBeforeSpending() {
        offer.buyAvailableUnits = 2
        XCTAssertTrue(swap(offer)?.residualCAD == 2836)
    }
    func testAccountForFineContentInPurchaseCapacity() {
        offer.buyFineOuncesPerUnit = 2
        XCTAssertTrue(swap(offer)?.boughtUnits == 45)
    }
    func testApplyTheTradeFloorToTheSmallerPurchaseLeg() {
        offer.buyAvailableUnits = 1
        XCTAssertTrue(swap(offer,100) == nil)
    }
    func testDoNotSellARemovedHolding() {
        offer.holdingID = UUID()
        XCTAssertTrue(swap(offer) == nil)
    }
    func testStopBeforeTurningOverflowIntoAPurchaseCount() {
        offer.buyAskCAD = .greatestFiniteMagnitude
        offer.buyFineOuncesPerUnit = 2
        XCTAssertTrue(swap(offer) == nil)
    }
    func testDistinguishAFutureDealerOfferFromFreshSpot() {
        offer.quotedAt = at(301)
        XCTAssertTrue(swap(offer) == nil)
    }
    func testIncludeUnspentChangeInTheMarkToMarketEffect() {
        XCTAssertTrue(swap(offer)?.spotValueChangeIncludingCashCAD == -100)
    }
}
