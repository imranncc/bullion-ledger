import XCTest
@testable import BullionCore

final class PhysicalIntakeTests: ExampleTests {
    func testRejectNamesMadeEntirelyOfWhitespace() {
        h.name = "  "
        XCTAssertTrue(!valid(h))
    }
}
