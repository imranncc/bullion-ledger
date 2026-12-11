import Foundation

/// Wire DTOs for a future authenticated transport. No listener or auth implementation
/// is started by these types. 
public struct SnapshotEnvelope: Codable, Sendable {
    public let version: Int
    public let revision: UUID
    public let updatedAt: Date
    public let ledger: Ledger
    public init(revision: UUID, updatedAt: Date, ledger: Ledger) {
        version = 1; self.revision = revision; self.updatedAt = updatedAt; self.ledger = ledger
    }
}
