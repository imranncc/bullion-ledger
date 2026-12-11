import Foundation

/// One published UTC daily reference rate expressed in CAD per fine troy ounce.
public struct MarketDay: Codable, Equatable, Sendable {
    public let day: String
    public let goldCAD: Double
    public let silverCAD: Double

    public var platinumCAD: Double? = nil
    public var copperCAD: Double? = nil

    public func price(_ metal: Metal) -> Double? {
        switch metal {
        case .gold: return goldCAD
        case .silver: return silverCAD
        case .platinum: return platinumCAD.flatMap { positive($0) ? $0 : nil }
        case .copper: return copperCAD.flatMap { positive($0) ? $0 : nil }
        }
    }

    public static func key(_ date: Date) -> String {
        String(date.ISO8601Format().prefix(10))
    }

    /// Daily editions are published in UTC. Today's live spot is a separate observation.
    public static func missingDates(before today: Date, knownDays: Set<String>) -> [Date] {
        (1...30).map { today.addingTimeInterval(-86_400 * Double($0)) }
            .filter { !knownDays.contains(key($0)) }
    }

    public var date: Date? {
        try? Date(day + "T00:00:00Z", strategy: .iso8601)
    }

    public var isValid: Bool {
        guard let date, day == Self.key(date) else { return false }
        return positive(goldCAD) && positive(silverCAD) && positive(goldCAD / silverCAD)
    }
}

/// The Exchange API publishes CAD-base rates as metal ounces per CAD.
public struct DailyMarketProvider: Sendable {
    public init() {}

    private struct Rates: Decodable {
        struct Metals: Decodable {
            let xau: Double?
            let xag: Double?
            let xpt: Double?
        }
        let date: String
        let cad: Metals
    }

    public static func decode(_ bytes: Data, for expectedDay: String) throws -> MarketDay {
        let payload = try JSONDecoder().decode(Rates.self, from: bytes)
        guard payload.date == expectedDay, let gold = payload.cad.xau, let silver = payload.cad.xag,
              positive(gold), positive(silver) else {
            throw LedgerError.invalid("Daily metal rates are unavailable for the requested date.")
        }
        var result = MarketDay(day: expectedDay, goldCAD: 1 / gold, silverCAD: 1 / silver)
        if let platinum = payload.cad.xpt, positive(platinum), positive(1 / platinum) {
            result.platinumCAD = 1 / platinum
        }
        try require(result.isValid, "Invalid daily metal prices.")
        return result
    }

}

/// BCRP publishes London copper in US cents per pound. Match FX observations by day;
/// Canadian holidays and missing benchmark observations remain gaps.
public struct DailyCopperProvider: Sendable {
    private struct CopperResponse: Decodable {
        struct Period: Decodable { let name: String; let values: [String] }
        let periods: [Period]
    }
    private struct FXResponse: Decodable {
        struct Rate: Decodable { let v: String }
        struct Observation: Decodable { let d: String; let FXUSDCAD: Rate? }
        let observations: [Observation]
    }
    private static let months = [
        "jan": 1, "ene": 1, "feb": 2, "mar": 3, "apr": 4, "abr": 4, "may": 5,
        "jun": 6, "jul": 7, "aug": 8, "ago": 8, "sep": 9, "set": 9, "oct": 10,
        "nov": 11, "dec": 12, "dic": 12
    ]
    public init() {}

    public static func decode(copper: Data, fx: Data) throws -> [String: Double] {
        let metal = try JSONDecoder().decode(CopperResponse.self, from: copper)
        let exchange = try JSONDecoder().decode(FXResponse.self, from: fx)
        var rates = [String: Double]()
        for entry in exchange.observations {
            if let string = entry.FXUSDCAD?.v, let value = Double(string), positive(value) { rates[entry.d] = value }
        }
        var result = [String: Double]()
        for item in metal.periods {
            let parts = item.name.lowercased().split(separator: ".")
            guard parts.count == 3, let day = Int(parts[0]), let month = months[String(parts[1])],
                  parts[2].count == 2, let year = Int(parts[2]), (1...31).contains(day),
                  let string = item.values.first, let centsPerPound = Double(string), positive(centsPerPound)
            else { continue }
            let key = String(format: "%04d-%02d-%02d", 2000 + year, month, day)
            guard let cadPerUSD = rates[key] else { continue }
            let perOunce = centsPerPound / 100 * cadPerUSD * WeightUnit.troyOunces.gramsPerUnit / WeightUnit.pounds.gramsPerUnit
            if positive(perOunce) { result[key] = perOunce }
        }
        return result
    }

}

/// BullionVault publishes ten-minute CAD closes in both kilograms and troy ounces.
public enum IntradayMarketProvider {
    public static func closes(_ data: Data, now: Date) -> [Date: Double] {
        guard data.count < 100_000, let csv = String(data: data, encoding: .utf8) else { return [:] }
        let lines = csv.split(whereSeparator: \.isNewline)
        guard lines.first?.split(separator: ",", omittingEmptySubsequences: false).dropFirst(7).first == "Close (troy oz)" else { return [:] }
        let utc = DateFormatter()
        utc.locale = Locale(identifier: "en_US_POSIX")
        utc.timeZone = .gmt
        utc.dateFormat = "HH:mm:ss dd-MMM-yyyy"
        var values: [Date: Double] = [:]
        for line in lines.dropFirst() {
            let fields = line.split(separator: ",", omittingEmptySubsequences: false)
            guard fields.count >= 8, let price = Double(fields[7]), positive(price),
                  let date = utc.date(from: fields[0].trimmingCharacters(in: CharacterSet(charactersIn: "\""))),
                  (0...86_400).contains(now.timeIntervalSince(date)) else { continue }
            values[date] = price
        }
        return values
    }

}
