import XCTest
@testable import BullionCore

final class UnitsAndAttributionTests: ExampleTests {
    func testReconcileOneKilogramAgainstItsGramEquivalent() {
        h.unit = .kilograms
        h.weight = 1
        XCTAssertTrue(abs(h.fineOunces - 2000 / 31.1034768) < 0.00001)
    }
    func testDistinguishOrdinaryOuncesFromTroyOunces() {
        h.unit = .ounces
        XCTAssertTrue(abs(h.fineOunces - 0.91145833) < 0.00001)
    }
    func testConvertAPoundBeforeValuingCopper() {
        h.unit = .pounds
        h.metal = .copper
        XCTAssertTrue(abs(h.fineOunces - 14.58333333) < 0.00001)
    }
    func testAvoidASecondPurityHaircutOnFineWeights() {
        h.purity = 0.75
        h.usesFineWeight = true
        XCTAssertTrue(h.fineOunces == 1)
    }
    func testTreatAnAbsentFineFlagAsGrossWeight() {
        h.purity = 0.75
        XCTAssertTrue(h.fineOunces == 0.75)
    }
    func testKeepPlatinumOutsideTheStrategyDenominator() {
        q.platinumCAD = 3000
        q.platinumAt = now
        h.metal = .platinum
        XCTAssertTrue(value([h,Sample.lot(.silver)],q).silverFraction == 1)
    }
    func testKeepAllCopperAllocationUndefined() {
        q.copperCAD = 1
        q.copperAt = now
        h.metal = .copper
        XCTAssertTrue(value([h],q).silverFraction == nil)
    }
    func testDistinguishAnEmptyPositionFromAMissingQuote() {
        XCTAssertTrue(value([],q).pricedCAD(for:.silver) == 0 && value([],q).pricedCAD(for:.copper) == nil)
    }
    func testExcludeUnknownBasisFromComparableGains() {
        h.costCAD = 500
        XCTAssertTrue(value([h,Sample.lot(.silver)],q).knownCostGainCAD == 2500)
    }
    func testTreatAnExplicitZeroCostAsCovered() {
        h.costCAD = 0
        XCTAssertTrue(value([h],q).costCoverageCount == 1)
    }
}
