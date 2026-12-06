import XCTest
@testable import BullionCore

final class StressScenariosTests: ExampleTests {
    func testDistinguishACompleteLossFromMissingPrices() {
        XCTAssertTrue(scenario(-1)?.projected == 0)
    }
}
