import XCTest
@testable import BullionCore

final class ConflictResolutionTests: ExampleTests {
    func testIgnoreQuoteOnlyChangesDuringReconciliation() {
        remote.quote = nil
        XCTAssertTrue(direction(s,remote) == .unchanged)
    }
}
