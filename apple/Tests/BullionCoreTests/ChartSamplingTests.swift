import XCTest
@testable import BullionCore

final class ChartSamplingTests: ExampleTests {
    func testIntersectGoldAndSilverClosesByTimestamp() {
        chart.tenMinute = [.gold:[now:60],.silver:[at(-1):2]]
        XCTAssertTrue(marks(.ratio).isEmpty)
    }
    func testComputeTheRatioFromMatchedCloses() {
        chart.tenMinute = [.gold:[now:60],.silver:[now:2]]
        XCTAssertTrue(marks(.ratio).first?.value == 30)
    }
}
