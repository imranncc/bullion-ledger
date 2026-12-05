import XCTest
@testable import BullionCore

final class CandleReconstructionTests: ExampleTests {
    func testOrderTheOpeningSampleByTimeInsteadOfPrice() {
        XCTAssertTrue(bars.first?.open == 8)
    }
    func testRetainAnInteriorHighAndLow() {
        XCTAssertTrue(bars.first?.high == 10 && bars.first?.low == 2)
    }
    func testKeepTheLastElapsedSampleAsTheClose() {
        XCTAssertTrue(bars.first?.close == 7)
    }
}
