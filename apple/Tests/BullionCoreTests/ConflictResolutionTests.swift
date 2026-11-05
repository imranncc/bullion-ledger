import XCTest
@testable import BullionCore

final class ConflictResolutionTests: ExampleTests {
    func testIgnoreQuoteOnlyChangesDuringReconciliation() {
        remote.quote = nil
        XCTAssertTrue(direction(s,remote) == .unchanged)
    }
    func testPullASoleRemoteEdit() {
        remote.holdings[0].quantity = 3
        XCTAssertTrue(direction(s,remote) == .pull)
    }
}
