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




}
