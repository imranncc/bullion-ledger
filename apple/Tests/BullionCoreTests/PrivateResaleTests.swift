import XCTest
@testable import BullionCore

final class PrivateResaleTests: ExampleTests {
    func testExcludeAskOnlyLotsFromResaleCoverage() {
        h.observedAskCAD = 40
        h.observedAt = now
        XCTAssertTrue(resale(h,q).coveredLots == 0)
    }
}
