import Foundation
import XCTest
@testable import BullionCore

final class ProductCatalogTests: XCTestCase {
    func testBuildTwoLedgerRetainsNotesIdentityAndWeights() throws {
        let id = UUID()
        let json = """
        {"schemaVersion":1,"holdings":[{
        "id":"\(id.uuidString)","name":"Existing bar","metal":"gold","quantity":2,"weight":5,
        "unit":"grams","purity":0.9999,"costCAD":100,"acquiredAt":"2026-10-01T12:00:00Z","notes":"Unmatched pair, retained"
        }],"rules":{"enabled":false,"targetSilver":0.1,"lowerSilver":0.075,"upperSilver":0.125,
        "minimumTradeCAD":250,"reviewDay":1,"cooldownDays":28},"quoteHistory":[],"events":[],"outbox":[]}
        """
        let state = try LedgerStore.decode(Data(json.utf8))
        let lot = try XCTUnwrap(state.holdings.first)
        XCTAssertEqual(lot.id, id)
        XCTAssertEqual(lot.notes, "Unmatched pair, retained")
        XCTAssertEqual(lot.fineOunces, 10 * 0.9999 / 31.1034768, accuracy: 1e-12)
        XCTAssertNil(lot.serialNumber)
        XCTAssertEqual(try LedgerStore.decode(LedgerStore.encode(state)).holdings, [lot])
    }

    func testTemplatesKeepPersonalIdentifiersOutOfSubsequentPurchases() throws {
        var lot = Holding()
        lot.name = "Private custom bar"
        lot.manufacturer = "Test Mint"
        lot.vendorItemNumber = "SKU-1"
        lot.serialNumber = "PERSONAL-SERIAL"
        lot.notes = "Private note"
        lot.costCAD = 123
        var state = Ledger()
        state.rememberProduct(from: lot)
        state.rememberProduct(from: lot)
        state = try LedgerStore.decode(LedgerStore.encode(state))
        let template = try XCTUnwrap(state.customProducts?.first)
        XCTAssertEqual(state.customProducts?.count, 1)
        var next = Holding()
        template.apply(to: &next)
        XCTAssertEqual(next.vendorItemNumber, lot.vendorItemNumber)
        XCTAssertEqual(next.manufacturer, lot.manufacturer)
        XCTAssertNil(next.serialNumber)
        XCTAssertNil(next.costCAD)
        XCTAssertEqual(next.notes, "")
        XCTAssertNotEqual(next.id, lot.id)
        XCTAssertFalse(String(decoding: try LedgerStore.encode(state), as: UTF8.self).contains("PERSONAL-SERIAL"))
    }

    func testFindsPublicProductsForAllMetalsAndUsesFineContentOnce() throws {
        let products = ProductCatalog.products
        XCTAssertEqual(Set(products.map(\.metal)), Set(Metal.allCases))
        XCTAssertEqual(Set(products.map(\.id)).count, products.count)
        XCTAssertTrue(products.allSatisfy { ProductCatalog.source(for: $0)?.scheme == "https" })
        let bar = try XCTUnwrap(ProductCatalog.search(products, query: "10g RCM").first)
        XCTAssertEqual(bar.metal, .gold)
        let coin = try XCTUnwrap(ProductCatalog.search(products, query: "maple silver 1oz").first)
        var lot = Holding()
        coin.apply(to: &lot)
        lot.quantity = 10
        XCTAssertEqual(lot.fineOunces, 10)
        XCTAssertEqual(lot.purity, 0.9999)
        let copper = try XCTUnwrap(ProductCatalog.search(products, query: "walking copper").first)
        copper.apply(to: &lot)
        lot.quantity = 1
        XCTAssertEqual(lot.fineOunces, 28.349523125 * 0.999 / 31.1034768, accuracy: 1e-12)
        lot.unit = .pounds
        XCTAssertEqual(lot.fineOunces, 453.59237 * 0.999 / 31.1034768, accuracy: 1e-12)
        lot.unit = .kilograms
        XCTAssertEqual(lot.fineOunces, 1000 * 0.999 / 31.1034768, accuracy: 1e-12)
    }

    func testUnpricedMetalsNeverBecomeSilverOrReportedLosses() throws {
        let date = Date()
        var quote = MarketQuote(goldCAD: 4500, silverCAD: 50, goldAt: date, silverAt: date, fetchedAt: date)
        var silver = Holding()
        silver.name = "Silver"
        silver.metal = .silver
        silver.purity = 1
        silver.costCAD = 30
        var copper = silver
        copper.id = UUID()
        copper.metal = .copper
        copper.costCAD = 60
        var platinum = silver
        platinum.id = UUID()
        platinum.metal = .platinum
        platinum.costCAD = 1900
        quote.platinumCAD = 2000
        quote.platinumAt = date
        try quote.validate()
        let value = Valuation(holdings: [silver, copper, platinum], quote: quote)
        XCTAssertEqual(value.unpricedLotCount, 1)
        XCTAssertEqual(value.totalCAD, 2050)
        XCTAssertEqual(value.knownCostGainCAD, 120)
        XCTAssertEqual(value.silverFraction, 1)
        XCTAssertEqual(value.costCoverageCount, 2)
        XCTAssertEqual(value.pricedCAD(for: .platinum), 2000)
        XCTAssertNil(value.pricedCAD(for: .copper))
        quote.copperCAD = 5
        XCTAssertThrowsError(try quote.validate())
    }
}
