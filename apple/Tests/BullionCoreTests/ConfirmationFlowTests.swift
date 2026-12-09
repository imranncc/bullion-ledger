import XCTest
@testable import BullionCore

final class ConfirmationFlowTests: ExampleTests {
    func testStopConfirmationWithoutAPreview() {
        draft.changeRemote()
        draft.confirm()
        XCTAssertTrue(draft.local.holdings[0].quantity == 2)
    }
    func testApplyAnUnchangedPreview() {
        draft.changeRemote()
        draft.preview()
        draft.confirm()
        XCTAssertTrue(draft.local.holdings[0].quantity == 3)
    }
    func testRequireAnotherReviewAfterALateRemoteEdit() {
        draft.preview()
        draft.changeRemote()
        draft.confirm()
        XCTAssertTrue(draft.message.hasPrefix("Conflict"))
    }
    func testPreserveANewLocalEditDuringAPendingPull() {
        draft.preview()
        draft.changeLocal()
        draft.confirm()
        XCTAssertTrue(draft.local.holdings[0].quantity == 3)
    }
    func testConsumeAConfirmationAfterSuccess() {
        draft.preview()
        draft.confirm()
        draft.confirm()
        XCTAssertTrue(draft.message == "Preview first.")
    }
    func testRecoverFromConflictThroughAFreshComparison() {
        draft.preview()
        draft.changeRemote()
        draft.confirm()
        draft.preview()
        draft.confirm()
        XCTAssertTrue(draft.local.holdings[0].quantity == 3)
    }
}
