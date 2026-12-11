import XCTest
@testable import BullionCore

final class WidgetSnapshotTests: ExampleTests {
    func testAvoidARefreshInsideTheCacheInterval() {
        q.fetchedAt = at(-899)
        XCTAssertTrue(QuoteCard.reuse(q,at:now))
    }
    func testExpireTheCacheAtFifteenMinutes() {
        q.fetchedAt = at(-900)
        XCTAssertTrue(!QuoteCard.reuse(q,at:now))
    }
    func testBypassCacheReuseOnClockRollback() {
        q.fetchedAt = at(1)
        XCTAssertTrue(!QuoteCard.reuse(q,at:now))
    }
    func testKeepAStaleMetalOutOfTheRatioFace() {
        q.silverAt = at(-90000)
        XCTAssertTrue(QuoteCard.text(q,at:now) == "Stale")
    }
    func testDistinguishAnEmptyCacheFromAStalePair() {
        XCTAssertTrue(QuoteCard.text(nil,at:now) == "Unavailable")
    }
}
