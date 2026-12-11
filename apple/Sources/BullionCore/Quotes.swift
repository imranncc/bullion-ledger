import Foundation

public protocol QuoteProvider: Sendable { func fetch(now: Date) async throws -> MarketQuote }
public struct GoldAPIProvider: QuoteProvider {
    public init() {}
    public struct Payload: Decodable { let symbol: String; let currency: String; let price: Double; let updatedAt: String }
    public static func decode(_ data: Data, metal: Metal, now: Date) throws -> (Double, Date) {
        let p = try JSONDecoder().decode(Payload.self, from: data)
        try require(p.symbol == metal.symbol && p.currency == "CAD" && positive(p.price), "Feed symbol, currency or price is invalid.")
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let fractional = formatter.date(from: p.updatedAt)
        formatter.formatOptions = [.withInternetDateTime]
        guard let date = fractional ?? formatter.date(from: p.updatedAt) else { throw LedgerError.invalid("Invalid feed timestamp.") }
        try require(now.timeIntervalSince(date) >= -300 && now.timeIntervalSince(date) <= 86_400, "Provider quote is stale or future-dated.")
        // HG is quoted per avoirdupois pound. All ledger valuations use fine troy ounces.
        let normalized = metal == .copper ? p.price * WeightUnit.troyOunces.gramsPerUnit / WeightUnit.pounds.gramsPerUnit : p.price
        return (normalized, date)
    }
    public func fetch(now: Date) async throws -> MarketQuote {
        throw LedgerError.invalid("Offline review requires an explicit fictional quote.")
    }
}
