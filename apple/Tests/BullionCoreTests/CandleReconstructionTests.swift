import XCTest
@testable import BullionCore

final class CandleReconstructionTests: ExampleTests {
    func testOrderTheOpeningSampleByTimeInsteadOfPrice() {
        XCTAssertTrue(bars.first?.open == 8)
    }
}
