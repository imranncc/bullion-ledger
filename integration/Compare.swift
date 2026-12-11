import Foundation

struct Scenario: Decodable {
    let asOf: Date
    let pieces: Int
    let gold, silver, fineOz, bid, ask, saleFee, entryFee: Double
    let skewSeconds: [Double]
}

@main enum Comparison {
    static func main() throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let files = try CommandLine.arguments.dropFirst().map { try Data(contentsOf: URL(fileURLWithPath: $0)) }
        let f = try decoder.decode(Scenario.self, from: files[0])
        let q = MarketQuote(goldCAD: f.gold, silverCAD: f.silver, goldAt: f.asOf, silverAt: f.asOf, fetchedAt: f.asOf)
        var h = Sample.lot(count: f.pieces)
        h.weight = f.fineOz
        h.acquiredAt = f.asOf
        try h.validate()
        var offer = SwapRequest(holdingID: h.id)
        offer.sellUnits = f.pieces
        offer.sellBidCAD = f.bid
        offer.buyAskCAD = f.ask
        offer.sellCostCAD = f.saleFee
        offer.buyCostCAD = f.entryFee
        offer.buyAvailableUnits = 200
        offer.quotedAt = f.asOf
        let trade = try SwapPlanner.calculate(offer, holdings: [h], quote: q, minimumCAD: 0, now: f.asOf)
        let flags = f.skewSeconds.map { seconds in
            var changed = q
            changed.silverAt = f.asOf.addingTimeInterval(-seconds)
            return changed.isFresh(at: f.asOf)
        }
        let research = try? decoder.decode(MarketQuote.self, from: files[1])
        let row: [Any] = [Valuation(holdings: [h], quote: q).totalCAD, trade.boughtUnits, trade.residualCAD,
                          flags, research?.isFresh(at: f.asOf) ?? false]
        FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: row))
    }
}
