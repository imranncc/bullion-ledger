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
    func testPreventUnboundedPieceMultiplication() {
        h.quantity = 1000001
        XCTAssertTrue(!valid(h))
    }
    func testRejectAnInfiniteGrossMassBeforeValuation() {
        h.weight = .infinity
        XCTAssertTrue(!valid(h))
    }
    func testKeepUnknownPurityDistinctFromAZeroYield() {
        h.purity = 0
        XCTAssertTrue(!valid(h))
    }
    func testPreventAFineFractionAboveOne() {
        h.purity = 1.01
        XCTAssertTrue(!valid(h))
    }
    func testRequireATimestampForAPrivateAsk() {
        h.observedAskCAD = 20
        XCTAssertTrue(!valid(h))
    }
    func testValidateTheBidIndependentlyOfAUsableAsk() {
        h.observedAt = now
        h.observedAskCAD = 20
        h.observedBidCAD = -1
        XCTAssertTrue(!valid(h))
    }
    func testRejectAnInvalidAcquisitionClock() {
        h.acquiredAt = at(.infinity)
        XCTAssertTrue(!valid(h))
    }
    func testBoundPastedNotesBeforeSerialization() {
        h.notes = String(repeating:"x",count:10001)
        XCTAssertTrue(!valid(h))
    }
}
