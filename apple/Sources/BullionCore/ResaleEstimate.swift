import Foundation

/// Values only the pieces covered by dated private bids, in CAD per fine troy ounce.
public struct ResaleEstimate: Sendable {
    public private(set) var bidValueCAD = 0.0
    public private(set) var coveredLots = 0
    public private(set) var expiredLots = 0
    public private(set) var comparableLots = 0
    public private(set) var bidMinusSpotCAD = 0.0

    public init(holdings: [Holding], quote: MarketQuote?, now: Date) {
        for lot in holdings {
            guard let bid = lot.observedBidCAD, let at = lot.observedAt else { continue }
            let age = now.timeIntervalSince(at)
            guard age >= -300, age <= 86_400 else {
                expiredLots += 1
                continue
            }
            let proceeds = bid * lot.fineOunces
            bidValueCAD += proceeds
            coveredLots += 1
            guard let quote, let price = quote.priceIfAvailable(lot.metal) else { continue }
            let priceDate: Date?
            switch lot.metal {
            case .gold: priceDate = quote.goldAt
            case .silver: priceDate = quote.silverAt
            case .platinum: priceDate = quote.platinumAt
            case .copper: priceDate = quote.copperAt
            }
            if let priceDate, (-300...86_400).contains(now.timeIntervalSince(priceDate)) {
                comparableLots += 1
                bidMinusSpotCAD += proceeds - price * lot.fineOunces
            }
        }
    }
}
