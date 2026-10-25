import XCTest
@testable import BullionCore

final class AlertRulesTests: ExampleTests {
    func testPreventTheResetZoneFromSpanningBothLimits() {
        XCTAssertTrue(!rule(70,71,1))
    }
    func testRejectAResetDistanceEqualToTheUpperLimit() {
        XCTAssertTrue(!rule(nil,5,5))
    }
}
