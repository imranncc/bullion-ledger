import XCTest
@testable import BullionCore

final class CompatibilityTests: ExampleTests {
    func testAllowLegacyWritersForSimpleTroyLots() {
        XCTAssertTrue(Portfolio(s).writer == 1)
    }
    func testRequireCatalogSupportForExtraMetals() {
        s.holdings[0].metal = .platinum
        XCTAssertTrue(Portfolio(s).writer == 2)
    }
}
