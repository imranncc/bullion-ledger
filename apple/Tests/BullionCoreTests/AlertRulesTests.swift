import XCTest
@testable import BullionCore

final class AlertRulesTests: ExampleTests {
    func testPreventTheResetZoneFromSpanningBothLimits() {
        XCTAssertTrue(!rule(70,71,1))
    }
    func testRejectAResetDistanceEqualToTheUpperLimit() {
        XCTAssertTrue(!rule(nil,5,5))
    }
    func testPermitALowerOnlyWatch() {
        XCTAssertTrue(rule(70,nil,1))
    }
    func testRejectAMissingWatchDirection() {
        XCTAssertTrue(!rule(nil,nil,1))
    }
    func testRejectInfiniteRearmDistance() {
        XCTAssertTrue(!rule(70,nil,.infinity))
    }
    func testClearOldCrossingStateWhenTheRuleChanges() {
        s.rules.ratioRule = RatioRule(upper:100)
        Monitor.reviewRatio(&s,quote:q,now:now)
        XCTAssertNotNil(s.ratioCursor)
        s.rules.ratioRule = RatioRule(upper:120)
        XCTAssertTrue(s.ratioCursor == nil)
    }
    func testKeepABaselineThroughUnrelatedCalendarEdits() {
        s.rules.ratioRule = RatioRule(upper:100)
        Monitor.reviewRatio(&s,quote:q,now:now)
        s.rules.reviewDay = 2
        XCTAssertTrue(s.ratioCursor != nil)
    }
}
