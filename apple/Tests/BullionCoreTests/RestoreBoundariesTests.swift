import XCTest
@testable import BullionCore

final class RestoreBoundariesTests: ExampleTests {
    func testGuardTheMonthlyKeyAgainstAnImpossibleMonth() {
        s.lastReviewMonth = "2026-13"
        XCTAssertTrue(!saveable(s))
    }
}
