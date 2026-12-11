import Foundation

public struct SwapRequest: Codable, Equatable, Sendable {
    public var holdingID: UUID
    public var sellUnits: Int = 1
    public var sellBidCAD = 0.0
    public var buyAskCAD = 0.0
    public var sellCostCAD = 0.0
    public var buyCostCAD = 0.0
    public var buyFineOuncesPerUnit = 1.0
    public var buyAvailableUnits = 1
    public var quotedAt = Date()
    public init(holdingID: UUID) { self.holdingID = holdingID }
    public func validate() throws {
        try require((1...1_000_000).contains(sellUnits) && (1...1_000_000).contains(buyAvailableUnits), "Enter positive whole sell and available purchase pieces.")
        try require(positive(sellBidCAD) && positive(buyAskCAD) && positive(buyFineOuncesPerUnit), "Enter actual bid, ask, and fine oz per purchase piece.")
        try require(nonnegative(sellCostCAD) && nonnegative(buyCostCAD), "Per-leg costs cannot be negative.")
        try require(quotedAt.timeIntervalSince1970.isFinite, "Invalid executable quote time.")
    }
}
public struct SwapResult: Sendable {
    public var sellMetal: Metal
    public var soldFineOunces: Double
    public var boughtUnits: Int
    public var boughtFineOunces: Double
    public var grossProceedsCAD: Double
    public var feesCAD: Double
    public var purchaseCAD: Double
    public var residualCAD: Double
    public var remainingSellUnits: Int
    public var postGoldOunces: Double
    public var postSilverOunces: Double
    public var postSilverFraction: Double
    public var spotValueChangeIncludingCashCAD: Double
}
public enum SwapPlanner {
    public static func calculate(_ request: SwapRequest, holdings: [Holding], quote: MarketQuote, minimumCAD: Double, now: Date) throws -> SwapResult {
        try request.validate(); try quote.validate()
        try require(quote.isFresh(at: now), "Market quote is stale; refresh before planning.")
        try require(now.timeIntervalSince(request.quotedAt) >= -300 && now.timeIntervalSince(request.quotedAt) <= 86_400, "Executable private-market quote is stale or in the future (24-hour limit).")
        try require(nonnegative(minimumCAD), "Invalid minimum trade.")
        guard let holding = holdings.first(where: { $0.id == request.holdingID }) else { throw LedgerError.invalid("Select a current holding to sell.") }
        try require(Metal.rotationMetals.contains(holding.metal), "Choose a gold or silver lot for a gold/silver rotation.")
        for h in holdings { try h.validate() }
        try require(request.sellUnits <= holding.quantity, "Cannot sell more pieces than held.")
        let sold = Double(request.sellUnits) * holding.fineOuncesPerUnit
        let proceeds = sold * request.sellBidCAD
        let fees = request.sellCostCAD + request.buyCostCAD
        let budget = proceeds - fees
        let piecePrice = request.buyFineOuncesPerUnit * request.buyAskCAD
        try require(positive(piecePrice) && proceeds.isFinite && budget.isFinite, "Trade arithmetic overflow.")
        try require(proceeds >= minimumCAD, "Sale is below the minimum feasible trade.")
        try require(budget >= piecePrice, "Proceeds after both costs cannot buy one whole piece.")
        let units = Int(min(Double(request.buyAvailableUnits), floor(budget / piecePrice)))
        let bought = Double(units) * request.buyFineOuncesPerUnit
        let purchase = Double(units) * piecePrice
        try require(purchase >= minimumCAD, "Actual purchase is below the minimum feasible trade.")
        let residual = budget - purchase
        var gold = holdings.filter { $0.metal == .gold }.reduce(0) { $0 + $1.fineOunces }
        var silver = holdings.filter { $0.metal == .silver }.reduce(0) { $0 + $1.fineOunces }
        let before = gold * quote.goldCAD + silver * quote.silverCAD
        if holding.metal == .gold { gold -= sold; silver += bought } else { silver -= sold; gold += bought }
        let after = gold * quote.goldCAD + silver * quote.silverCAD
        try require(after.isFinite && after > 0 && residual >= 0, "Invalid resulting trade value.")
        return SwapResult(sellMetal: holding.metal, soldFineOunces: sold, boughtUnits: units, boughtFineOunces: bought, grossProceedsCAD: proceeds, feesCAD: fees, purchaseCAD: purchase, residualCAD: residual, remainingSellUnits: holding.quantity - request.sellUnits, postGoldOunces: gold, postSilverOunces: silver, postSilverFraction: silver * quote.silverCAD / after, spotValueChangeIncludingCashCAD: after + residual - before)
    }
}
