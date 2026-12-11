import XCTest
@testable import BullionCore

final class TimeAndPriceIntegrityTests: ExampleTests {
    func testAcceptAlignedObservationsAtTheInclusiveAgeLimit() {
        q.goldAt = at(-86400)
        q.silverAt = q.goldAt
        XCTAssertTrue(q.isFresh(at:now))
    }
    func testRejectAStaleFetchWithFreshMetalTimestamps() {
        q.fetchedAt = at(-86401)
        XCTAssertTrue(!q.isFresh(at:now))
    }
    func testPermitTheExactClockAllowance() {
        q.goldAt = at(300)
        XCTAssertTrue(q.isFresh(at:now))
    }
    func testRejectAClockAheadOfTheAllowedDrift() {
        q.silverAt = at(301)
        XCTAssertTrue(!q.isFresh(at:now))
    }
    func testKeepTheOneHourPairBoundaryInclusive() {
        q.goldAt = at(-3600)
        XCTAssertTrue(q.isFresh(at:now))
    }
    func testSuspendARatioAcrossIncompatibleMarketHours() {
        q.silverAt = at(-3601)
        XCTAssertTrue(!q.isFresh(at:now))
    }
    func testRejectAPlatinumPriceWithoutObservationTime() {
        q.platinumCAD = 45
        XCTAssertTrue(!q.isFresh(at:now))
    }
    func testRejectAnOrphanCopperTimestamp() {
        q.copperAt = now
        XCTAssertTrue(!q.isFresh(at:now))
    }
    func testBlockANonfiniteDenominator() {
        q.silverCAD = .nan
        XCTAssertTrue(!q.isFresh(at:now))
    }
}
