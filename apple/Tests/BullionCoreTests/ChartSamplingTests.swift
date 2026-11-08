import XCTest
@testable import BullionCore

final class ChartSamplingTests: ExampleTests {
    func testIntersectGoldAndSilverClosesByTimestamp() {
        chart.tenMinute = [.gold:[now:60],.silver:[at(-1):2]]
        XCTAssertTrue(marks(.ratio).isEmpty)
    }
}
