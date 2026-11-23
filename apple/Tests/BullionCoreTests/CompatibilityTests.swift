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
    func testPreserveExplicitGrossWeightMetadata() {
        s.holdings[0].usesFineWeight = false
        XCTAssertTrue(Portfolio(s).writer == 2)
    }
    func testProtectNonlegacyMassUnits() {
        s.holdings[0].unit = .pounds
        XCTAssertTrue(Portfolio(s).writer == 2)
    }
    func testRecognizeManufacturerMetadataWithoutAProductList() {
        s.holdings[0].manufacturer = "Example"
        XCTAssertTrue(Portfolio(s).writer == 2)
    }
    func testGiveRewardFieldsPrecedenceOverCatalogMetadata() {
        s.holdings[0].metal = .platinum
        s.holdings[0].rewardPolicy = .noReward
        XCTAssertTrue(Portfolio(s).writer == 3)
    }
    func testStopADowngradeThatStripsRewardMetadata() {
        remote.holdings[0].rewardPolicy = .noReward
        XCTAssertTrue(!accept(s,remote,2))
    }
    func testRefuseAnUnsupportedFutureWriter() {
        XCTAssertTrue(!accept(s,remote,4))
    }
}
