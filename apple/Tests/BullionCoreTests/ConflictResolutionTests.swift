import XCTest
@testable import BullionCore

final class ConflictResolutionTests: ExampleTests {
    func testIgnoreQuoteOnlyChangesDuringReconciliation() {
        remote.quote = nil
        XCTAssertTrue(direction(s,remote) == .unchanged)
    }
    func testPullASoleRemoteEdit() {
        remote.holdings[0].quantity = 3
        XCTAssertTrue(direction(s,remote) == .pull)
    }
    func testPushASoleLocalRuleEdit() {
        s.rules.reviewDay = 3
        XCTAssertTrue(direction(s,remote) == .push)
    }
    func testSurfaceDivergentEditsOnBothSides() {
        s.holdings = []
        remote.rules.reviewDay = 3
        XCTAssertTrue(direction(s,remote) == .review)
    }
    func testRequireFirstUseReviewWithNoCommonAncestor() {
        s.holdings = []
        XCTAssertTrue(SyncChoice.compare(base:nil,local:Portfolio(s),remote:Portfolio(remote)) == .review)
    }
    func testConvergeIndependentlyIdenticalChanges() {
        s.rules.reviewDay = 3
        remote.rules.reviewDay = 3
        XCTAssertTrue(direction(s,remote) == .unchanged)
    }
    func testRejectAStalePreviewAfterARemoteEdit() {
        remote.rules.targetSilver = 0.11
        XCTAssertTrue(!pull(&s,remote))
    }
    func testProtectLocalDraftsDuringConfirmation() {
        s.holdings = []
        XCTAssertTrue(!pull(&s,remote) && s.holdings.isEmpty)
    }
    func testKeepFreshMonitorValuesThroughAConfirmedPull() {
        s.quote = nil
        XCTAssertTrue(pull(&s,remote) && s.quote == nil)
    }
    func testRollBackAMalformedIncomingSnapshot() {
        remote.holdings[0].quantity = -1
        XCTAssertTrue(!replace(&s,remote) && s.holdings[0].quantity == 2)
    }
    func testPreserveTheReceivingOutboxDuringReplacement() {
        remote.outbox = []
        remote.holdings = []
        XCTAssertTrue(replace(&s,remote) && s.outbox.count == 1 && s.holdings.isEmpty)
    }
}
