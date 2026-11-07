import XCTest
@testable import BullionCore

final class LocalAlertConsentTests: ExampleTests {
    func testAdmitAnEventCreatedAtOptIn() {
        XCTAssertTrue(pending(s) == 1)
    }
}
