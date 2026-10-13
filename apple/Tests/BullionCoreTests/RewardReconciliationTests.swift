import XCTest
@testable import BullionCore

final class RewardReconciliationTests: ExampleTests {
    func testKeepAMissingReceiptOutOfRewardEstimates() {
        h.rewardPolicy = .costcoExecutive
        XCTAssertTrue(h.rewardCAD == nil)
    }
    func testRequireBothLegacyMarkersBeforeInferringAReward() {
        h.notes = "Costco item"
        h.costCAD = 100
        XCTAssertTrue(h.rewardCAD == 0)
    }
}
