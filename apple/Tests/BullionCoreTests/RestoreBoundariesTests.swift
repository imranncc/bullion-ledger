import XCTest
@testable import BullionCore

final class RestoreBoundariesTests: ExampleTests {
    func testGuardTheMonthlyKeyAgainstAnImpossibleMonth() {
        s.lastReviewMonth = "2026-13"
        XCTAssertTrue(!saveable(s))
    }
    func testKeepReviewDaysValidInEveryFebruary() {
        s.rules.reviewDay = 29
        XCTAssertTrue(!saveable(s))
    }
    func testRequireAStrictLowerAllocationBoundary() {
        s.rules.lowerSilver = s.rules.targetSilver
        XCTAssertTrue(!saveable(s))
    }
    func testDisallowANegativeTradeMinimum() {
        s.rules.minimumTradeCAD = -1
        XCTAssertTrue(!saveable(s))
    }
    func testEnforceTheHistoryBoundOnOtherwiseValidQuotes() {
        s.quoteHistory = Array(repeating:q,count:401)
        XCTAssertTrue(!saveable(s))
    }
    func testInspectAMalformedQuoteBuriedInHistory() {
        q.goldCAD = -1
        s.quoteHistory = [q]
        XCTAssertTrue(!saveable(s))
    }
    func testRejectARepeatedSemanticEventWithANewIdentity() {
        s.events.append(Activity(at:now,kind:"review",message:"repeat",key:"one"))
        XCTAssertTrue(!saveable(s))
    }
    func testRequireAParentEventForEveryQueuedItem() {
        s.events = []
        XCTAssertTrue(!saveable(s))
    }
    func testPreventTwoDeliveryRecordsForOneEvent() {
        s.outbox.append(NotificationItem(eventID:s.events[0].id,createdAt:now))
        XCTAssertTrue(!saveable(s))
    }
    func testStopACorruptedRetryCountAtImport() {
        s.outbox[0].attempts = -1
        XCTAssertTrue(!saveable(s))
    }
}
