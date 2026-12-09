import XCTest
@testable import BullionCore

final class StressScenariosTests: ExampleTests {
    func testDistinguishACompleteLossFromMissingPrices() {
        XCTAssertTrue(scenario(-1)?.projected == 0)
    }
    func testRejectShocksThatImplyANegativeSpotPrice() {
        XCTAssertTrue(scenario(-1.01) == nil)
    }
    func testPreserveTheUnshockedBaselineBesideTheProjection() {
        XCTAssertTrue(scenario(0.5)?.baseline == 3000 && scenario(0.5)?.projected == 4500)
    }
    func testRejectNonfinitePortfolioProjections() {
        XCTAssertTrue(scenario(.greatestFiniteMagnitude) == nil)
    }
    func testKeepTheAvailableBudgetSeparateFromEntryFees() {
        XCTAssertTrue(!PurchaseAssumptions(feeCAD:-1).valid)
    }
    func testRejectAnImpossibleFullReturnSpread() {
        XCTAssertTrue(!PurchaseAssumptions(returnCostPercent:100).valid)
    }
    func testGuardTheContributionDenominator() {
        XCTAssertTrue(!PurchaseAssumptions(silverFineOz:0).valid)
    }
}
