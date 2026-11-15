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
    func testRefuseAZeroCloseInTheRatioDenominator() {
        chart.tenMinute = [.gold:[now:60],.silver:[now:0]]
        XCTAssertTrue(marks(.ratio).isEmpty)
    }
    func testPreferSampledClosesOverTheSpotFallback() {
        chart.tenMinute = [.gold:[now:10]]
        chart.intraday = [q]
        XCTAssertTrue(marks(.gold).first?.value == 10)
    }
    func testRetainSparseSpotDataWhenClosesAreAbsent() {
        chart.intraday = [q]
        XCTAssertTrue(marks(.silver).first?.kind == .spot)
    }
    func testSplitAnIntradayOutageLongerThanOneHour() {
        chart.tenMinute = [.gold:[at(-3601):1,now:2]]
        XCTAssertTrue(marks(.gold).last?.segment == 1)
    }
    func testKeepAnExactOneHourGapConnected() {
        chart.tenMinute = [.gold:[at(-3600):1,now:2]]
        XCTAssertTrue(marks(.gold).last?.segment == 0)
    }
    func testClipClosesBeyondTheRequestedDay() {
        chart.tenMinute = [.gold:[at(-86401):1,now:2]]
        XCTAssertTrue(marks(.gold).count == 1)
    }
    func testPreventFutureClosesFromEnteringAHistoricalWindow() {
        chart.tenMinute = [.gold:[at(1):2]]
        XCTAssertTrue(marks(.gold).isEmpty)
    }
    func testKeepMonthlyWindowsFreeOfDailySamples() {
        chart.daily = [day]
        XCTAssertTrue(marks(.gold,.year).isEmpty)
    }
    func testPreserveTheSourceKindOfMonthlyAverages() {
        chart.monthly = [day]
        XCTAssertTrue(marks(.gold,.year).first?.kind == .monthly)
    }
    func testOmitAMissingSupplementalSeries() {
        chart.daily = [day]
        XCTAssertTrue(marks(.copper,.week).isEmpty)
    }
    func testDateARatioByItsOlderLeg() {
        q.goldAt = at(-60)
        XCTAssertTrue(MarketMetric.ratio.spot(q)?.date == at(-60))
    }
    func testConvertNormalizedCopperBackToPoundsOnDisplay() {
        XCTAssertTrue(abs(MarketMetric.copper.displayed(1) - 14.5833333) < 0.00001)
    }
}
