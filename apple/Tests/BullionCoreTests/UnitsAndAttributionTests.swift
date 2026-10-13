import XCTest
@testable import BullionCore

final class UnitsAndAttributionTests: ExampleTests {
    func testReconcileOneKilogramAgainstItsGramEquivalent() {
        h.unit = .kilograms
        h.weight = 1
        XCTAssertTrue(abs(h.fineOunces - 2000 / 31.1034768) < 0.00001)
    }
}
