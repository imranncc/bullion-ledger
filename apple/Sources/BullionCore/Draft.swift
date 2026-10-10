import Foundation

public struct Draft {
    public private(set) var local = Ledger()
    private var remote = Ledger()
    private var review: Preview?
    public private(set) var message = "Preview an edit, then change either side before confirming."
    public init() {
        local.holdings = [Sample.lot()]
        remote = local
    }
    public var remoteCount: Int { remote.holdings[0].quantity }
    public mutating func changeRemote() { remote.holdings[0].quantity += 1 }
    public mutating func changeLocal() { local.holdings[0].quantity += 1 }
    public mutating func preview() {
        review = Preview(local: Portfolio(local), remote: Portfolio(remote))
        message = "Reviewed remote quantity \(remoteCount)."
    }
    public mutating func confirm() {
        guard let review else { message = "Preview first."; return }
        defer { self.review = nil }
        do {
            try review.pull(into: &local, current: remote)
            message = "Applied the reviewed quantity."
        } catch {
            message = "Conflict. Review again."
        }
    }
}
