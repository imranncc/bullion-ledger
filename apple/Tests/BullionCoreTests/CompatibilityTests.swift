import XCTest
@testable import BullionCore

final class CompatibilityTests: ExampleTests {
    func testAllowLegacyWritersForSimpleTroyLots() {
        XCTAssertTrue(Portfolio(s).writer == 1)
    }
}
