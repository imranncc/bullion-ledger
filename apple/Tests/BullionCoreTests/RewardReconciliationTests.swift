import XCTest
@testable import BullionCore

final class RewardReconciliationTests: ExampleTests {
    func testKeepAMissingReceiptOutOfRewardEstimates() {
        h.rewardPolicy = .costcoExecutive
        XCTAssertTrue(h.rewardCAD == nil)
    }
}
