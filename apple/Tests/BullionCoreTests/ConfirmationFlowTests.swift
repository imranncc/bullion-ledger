import XCTest
@testable import BullionCore

final class ConfirmationFlowTests: ExampleTests {
    func testStopConfirmationWithoutAPreview() {
        draft.changeRemote()
        draft.confirm()
        XCTAssertTrue(draft.local.holdings[0].quantity == 2)
    }
}
