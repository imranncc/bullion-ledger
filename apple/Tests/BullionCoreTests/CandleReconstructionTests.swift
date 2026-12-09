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
    func testSkipEmptyHoursBetweenObservedBuckets() {
        XCTAssertTrue(Candle.hours([at(-7200):4,now:5],through:now).count == 2)
    }
    func testSeparateTheExactUtcHourFromThePriorBucket() {
        XCTAssertTrue(Candle.hours([at(-1):4,now:5],through:now).count == 2)
    }
    func testFilterNonfiniteSamplesBeforeFindingExtrema() {
        XCTAssertTrue(Candle.hours([at(-1):.infinity,at(-2):2],through:now).first?.high == 2)
    }
    func testExcludeAnUnfinishedFutureObservation() {
        XCTAssertTrue(Candle.hours([at(1):4],through:now).isEmpty)
    }
    func testLeaveUnsupportedDemoInstrumentsEmpty() {
        XCTAssertTrue(Candle.example(.copper).isEmpty)
    }
    func testKeepTheSilverChartOnItsOwnPriceScale() {
        XCTAssertTrue(Candle.example(.silver).last?.close == 32)
    }
}
