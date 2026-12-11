import XCTest
@testable import BullionCore

final class MarketExplorerTests: XCTestCase {
    func testIntradayCSVUsesOunceCloseAndOnlyElapsedDay() throws {
        let now = try Date("2026-11-23T15:14:00Z", strategy: .iso8601)
        let csv = """
        "Date",High (kg),Low (kg),Close (kg),,High (troy oz),Low (troy oz),Close (troy oz),
        "15:10:00 23-Nov-2026",97000,96000,96500,,3010,2990,3000.12,
        "15:10:00 22-Nov-2026",1,1,1,,1,1,1,
        "15:20:00 23-Nov-2026",1,1,1,,1,1,1,
        "15:00:00 23-Nov-2026",1,1,1,,1,1,n/a,
        """
        let close = try Date("2026-11-23T15:10:00Z", strategy: .iso8601)
        XCTAssertEqual(IntradayMarketProvider.closes(Data(csv.utf8), now: now), [close: 3000.12])
    }

    func testCADCopperHGUsesPoundsAndPlatinumRemainsPerTroyOunce() throws {
        let now = try Date("2026-11-17T10:10:01Z", strategy: .iso8601)
        func quote(_ symbol: String, _ price: Double) -> Data {
            Data(#"{"symbol":"\#(symbol)","currency":"CAD","price":\#(price),"updatedAt":"2026-11-17T10:10:00Z"}"#.utf8)
        }
        let copper = try GoldAPIProvider.decode(quote("HG", 8.5), metal: .copper, now: now).0
        XCTAssertEqual(copper * 453.59237 / 31.1034768, 8.5, accuracy: 0.000001)
        XCTAssertEqual(try GoldAPIProvider.decode(quote("XPT", 2_000), metal: .platinum, now: now).0, 2_000)
        XCTAssertThrowsError(try GoldAPIProvider.decode(quote("HG", 8.5), metal: .platinum, now: now))
    }

    func testDailyCopperRequiresADatedCurrencyMatch() throws {
        let copper = Data(#"{"periods":[{"name":"22.Set.26","values":["500"]},{"name":"23.Set.26","values":["n.d."]},{"name":"24.Set.26","values":["600"]}]}"#.utf8)
        let rates = Data(#"{"observations":[{"d":"2026-09-22","FXUSDCAD":{"v":"1.4"}},{"d":"2026-09-23","FXUSDCAD":{"v":"1.5"}}]}"#.utf8)
        let result = try DailyCopperProvider.decode(copper: copper, fx: rates)
        XCTAssertEqual(Set(result.keys), Set(["2026-09-22"]))
        XCTAssertEqual(try XCTUnwrap(result["2026-09-22"]) * 453.59237 / 31.1034768, 7, accuracy: 0.000001)
    }

    func testDailyPlatinumIsOptionalAndIndependentOfGoldAndSilver() throws {
        let legacy = Data(#"{"day":"2026-09-22","goldCAD":4800,"silverCAD":75}"#.utf8)
        let row = try JSONDecoder().decode(MarketDay.self, from: legacy)
        XCTAssertNil(row.price(.platinum))
        XCTAssertNil(row.price(.copper))
        let synthetic = Data(#"{"date":"2026-09-22","cad":{"xau":0.0002,"xag":0.01,"xpt":0.0005}}"#.utf8)
        XCTAssertEqual(try DailyMarketProvider.decode(synthetic, for: "2026-09-22").price(.platinum), 2000)
    }

    func testMonthlyProviderRejectsMalformedWorkbook() {
        XCTAssertThrowsError(try MonthlyMarketProvider.decode(workbook: Data(repeating: 0, count: 30), exchange: Data()))
    }
}
