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
    func testHonorAnExplicitOptOutOverLegacyNotes() {
        h.notes = "Costco item gross cost before executive reward"
        h.rewardPolicy = .noReward
        h.costCAD = 100
        XCTAssertTrue(h.netCostCAD == 100)
    }
    func testRoundHalfACentInDecimalArithmetic() {
        h.rewardPolicy = .costcoExecutive
        h.costCAD = 0.25
        XCTAssertTrue(h.rewardCAD == 0.01)
    }
    func testAllowAFullyExcludedSubtotal() {
        h.rewardPolicy = .costcoExecutive
        h.costCAD = 200
        h.eligibleSubtotalCAD = 0
        XCTAssertTrue(valid(h) && h.netCostCAD == 200)
    }
    func testStopARewardEstimateAboveTheModeledCap() {
        h.rewardPolicy = .costcoExecutive
        h.costCAD = 80000
        XCTAssertTrue(h.rewardCAD == 1250)
    }
    func testDisallowASubtotalGreaterThanTheLotCost() {
        h.rewardPolicy = .costcoExecutive
        h.costCAD = 100
        h.eligibleSubtotalCAD = 101
        XCTAssertTrue(!valid(h))
    }
    func testRequireCentsForReconciledCredits() {
        h.rewardPolicy = .confirmedAmount
        h.costCAD = 100
        h.confirmedRewardCAD = 1.234
        XCTAssertTrue(!valid(h))
    }
    func testKeepAConfirmedCreditFromMakingCostNegative() {
        h.rewardPolicy = .confirmedAmount
        h.costCAD = 10
        h.confirmedRewardCAD = 11
        XCTAssertTrue(!valid(h))
    }
    func testRejectCreditsLeftOverAfterAPolicyChange() {
        h.costCAD = 100
        h.confirmedRewardCAD = 1
        XCTAssertTrue(!valid(h))
    }
}
