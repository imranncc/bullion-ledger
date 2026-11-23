import XCTest
@testable import BullionCore

final class TimeAndPriceIntegrityTests: ExampleTests {
    func testAcceptAlignedObservationsAtTheInclusiveAgeLimit() {
        q.goldAt = at(-86400)
        q.silverAt = q.goldAt
        XCTAssertTrue(q.isFresh(at:now))
    }
}
