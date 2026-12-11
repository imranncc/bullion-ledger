import XCTest
@testable import BullionCore

final class PrivateResaleTests: ExampleTests {
    func testExcludeAskOnlyLotsFromResaleCoverage() {
        h.observedAskCAD = 40
        h.observedAt = now
        XCTAssertTrue(resale(h,q).coveredLots == 0)
    }
    func testCountExpiredBidsSeparatelyFromMissingBids() {
        h.observedBidCAD = 50
        h.observedAt = at(-86401)
        XCTAssertTrue(resale(h,q).expiredLots == 1)
    }
    func testPreserveValidProceedsWithoutMatchingSpot() {
        h.metal = .platinum
        h.observedBidCAD = 50
        h.observedAt = now
        XCTAssertTrue(resale(h,q).bidValueCAD == 50 && resale(h,q).comparableLots == 0)
    }
    func testCompareABidAgainstItsOwnMetalClock() {
        h.observedBidCAD = 2500
        h.observedAt = now
        q.goldAt = at(-90000)
        XCTAssertTrue(resale(h,q).comparableLots == 0)
    }
    func testScaleTheBidDiscountByFineContent() {
        h.observedBidCAD = 2900
        h.observedAt = now
        h.purity = 0.5
        XCTAssertTrue(resale(h,q).bidMinusSpotCAD == -50)
    }
}
