import XCTest
@testable import BullionCore

final class WidgetSnapshotTests: ExampleTests {
    func testAvoidARefreshInsideTheCacheInterval() {
        q.fetchedAt = at(-899)
        XCTAssertTrue(QuoteCard.reuse(q,at:now))
    }
}
