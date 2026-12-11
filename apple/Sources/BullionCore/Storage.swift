import Foundation
import Darwin

/// Atomic writes, previous valid snapshot backup, and cross-process advisory lock.
public struct LedgerStore: Sendable {
    public let url: URL
    public init(url: URL) { self.url = url }
    public static func decode(_ data: Data) throws -> Ledger {
        try require(data.count <= 20_000_000, "Import exceeds 20 MB.")
        let decoder = JSONDecoder(); decoder.dateDecodingStrategy = .iso8601
        let state = try decoder.decode(Ledger.self, from: data); try state.validate(); return state
    }
    public static func encode(_ state: Ledger) throws -> Data {
        try state.validate()
        let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601; encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(state)
    }
    private func locked<T>(_ body: () throws -> T) throws -> T {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let fd = open(url.path + ".lock", O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard fd >= 0 else { throw LedgerError.invalid("Cannot open ledger lock.") }
        defer { close(fd) }
        guard flock(fd, LOCK_EX) == 0 else { throw LedgerError.invalid("Cannot lock ledger.") }
        defer { flock(fd, LOCK_UN) }
        return try body()
    }
    private func readUnlocked() throws -> Ledger {
        if !FileManager.default.fileExists(atPath: url.path) { return Ledger() }
        return try Self.decode(Data(contentsOf: url))
    }
    public func load() throws -> Ledger { try locked { try readUnlocked() } }
    @discardableResult public func transaction(_ mutate: (inout Ledger) throws -> Void) throws -> Ledger {
        try locked {
            let old = try readUnlocked()
            var next = old; try mutate(&next)
            let encoded = try Self.encode(next)
            if FileManager.default.fileExists(atPath: url.path) {
                try Self.encode(old).write(to: URL(fileURLWithPath: url.path + ".backup"), options: [.atomic, .completeFileProtectionUnlessOpen])
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path + ".backup")
            }
            try encoded.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            return next
        }
    }
    public func importData(_ data: Data) throws -> Ledger {
        let imported = try Self.decode(data)
        return try transaction { $0 = imported }
    }
    /// Explicit recovery only. Keep the damaged file as a uniquely named archive.
    public func restoreBackup() throws -> Ledger {
        try locked {
            let backup = try Self.decode(Data(contentsOf: URL(fileURLWithPath: url.path + ".backup")))
            if FileManager.default.fileExists(atPath: url.path) {
                let archive = URL(fileURLWithPath: url.path + ".before-recovery-" + UUID().uuidString)
                try Data(contentsOf: url).write(to: archive, options: .atomic)
                try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: archive.path)
            }
            try Self.encode(backup).write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
            return backup
        }
    }
    public func export(to destination: URL) throws {
        let reserved = [url.path, url.path + ".lock", url.path + ".backup"]
        try require(!reserved.contains(destination.standardizedFileURL.path), "Export to a separate file, not the live ledger or its backup.")
        try Self.encode(load()).write(to: destination, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: destination.path)
    }
}
