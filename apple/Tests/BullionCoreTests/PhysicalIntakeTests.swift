import XCTest
@testable import BullionCore

final class PhysicalIntakeTests: ExampleTests {
    func testRejectNamesMadeEntirelyOfWhitespace() {
        h.name = "  "
        XCTAssertTrue(!valid(h))
    }
    func testEnforceTheLabelLimitOnComposedCharacters() {
        h.name = String(repeating:"é",count:201)
        XCTAssertTrue(!valid(h))
    }
}
