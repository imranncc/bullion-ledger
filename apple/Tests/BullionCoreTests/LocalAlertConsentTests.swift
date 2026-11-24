import XCTest
@testable import BullionCore

final class LocalAlertConsentTests: ExampleTests {
    func testAdmitAnEventCreatedAtOptIn() {
        XCTAssertTrue(pending(s) == 1)
    }
    func testKeepPreConsentEventsOutOfTheQueue() {
        s.outbox[0].createdAt = at(-1)
        XCTAssertTrue(pending(s) == 0)
    }
    func testRequireExplicitDevicePermission() {
        gate.permitted = false
        XCTAssertTrue(pending(s) == 0)
    }
    func testStopSelectingEventsAfterConsentIsWithdrawn() {
        gate.consent = nil
        XCTAssertTrue(pending(s) == 0)
    }
    func testSuppressStaleResultsAfterAFailedRefresh() {
        s.quoteError = "offline"
        XCTAssertTrue(pending(s) == 0)
    }
    func testHonorDisabledRulesBeforeDelivery() {
        s.rules.enabled = false
        XCTAssertTrue(pending(s) == 0)
    }
    func testSuppressEventsWithoutMarketData() {
        s.quote = nil
        XCTAssertTrue(pending(s) == 0)
    }
    func testDoNotRedeliverSimulatedAlerts() {
        s.outbox[0].status = .simulated
        XCTAssertTrue(pending(s) == 0)
    }
    func testDropEventsAtTheFullDayBoundary() {
        gate.consent = at(-90000)
        s.outbox[0].createdAt = at(-86400)
        XCTAssertTrue(pending(s) == 0)
    }
    func testQuarantineFutureDeliveryTimes() {
        s.outbox[0].createdAt = at(1)
        XCTAssertTrue(pending(s) == 0)
    }
}
