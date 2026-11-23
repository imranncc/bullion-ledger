import Foundation

enum MarketMetric: String, CaseIterable {
    case gold = "Gold", silver = "Silver", platinum = "Platinum", copper = "Copper", ratio = "G/S ratio"
    var metal: Metal? { Metal(rawValue: rawValue.lowercased()) }
    var unit: String {
        switch self {
        case .copper: "CAD / lb"
        case .ratio: "oz silver / oz gold"
        default: "CAD / fine troy oz"
        }
    }
    func displayed(_ normalized: Double) -> Double {
        self == .copper ? normalized * WeightUnit.pounds.gramsPerUnit / WeightUnit.troyOunces.gramsPerUnit : normalized
    }
    func value(_ day: MarketDay) -> Double? {
        guard let metal else { return day.goldCAD / day.silverCAD }
        return day.price(metal).map(displayed)
    }
    func spot(_ quote: MarketQuote) -> PriceMark? {
        let date: Date?
        switch self {
        case .gold: date = quote.goldAt
        case .silver: date = quote.silverAt
        case .platinum: date = quote.platinumAt
        case .copper: date = quote.copperAt
        case .ratio: date = min(quote.goldAt, quote.silverAt)
        }
        guard let date else { return nil }
        let value: Double
        if let metal {
            guard let price = quote.priceIfAvailable(metal) else { return nil }
            value = displayed(price)
        } else { value = quote.ratio }
        return PriceMark(date: date, value: value, kind: .spot)
    }
    func format(_ value: Double) -> String {
        self == .ratio ? value.formatted(.number.precision(.fractionLength(2))) : Display.cad(value)
    }
}

enum MarketPeriod: String, CaseIterable {
    case day = "24H", week = "7D", month = "1M", quarter = "3M", year = "1Y", fiveYears = "5Y", all = "Max"
    var monthly: Bool { self == .year || self == .fiveYears || self == .all }
    func start(at end: Date, first: Date?) -> Date {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        switch self {
        case .day: return end.addingTimeInterval(-86_400)
        case .week: return utc.startOfDay(for: end.addingTimeInterval(-7 * 86_400))
        case .month: return utc.date(byAdding: .month, value: -1, to: utc.startOfDay(for: end))!
        case .quarter: return utc.date(byAdding: .month, value: -3, to: utc.startOfDay(for: end))!
        case .year, .fiveYears:
            return utc.date(byAdding: .month, value: self == .year ? -12 : -60, to: end)!
        case .all: return first ?? end.addingTimeInterval(-86_400)
        }
    }
}

struct PriceMark: Identifiable {
    enum Kind: String { case intraday = "10-minute close", spot = "Market quote", daily = "Daily reference", monthly = "Monthly average" }
    let date: Date
    let value: Double
    let kind: Kind
    var segment = 0
    var id: Date { date }
    var when: String {
        if kind == .spot || kind == .intraday { return date.formatted(date: .abbreviated, time: .shortened) }
        if kind == .daily { return MarketDay.key(date) }
        var style = Date.FormatStyle().month(.abbreviated).year()
        style.timeZone = .gmt
        return date.formatted(style)
    }
}

struct ChartPrices {
    var daily: [MarketDay] = []
    var monthly: [MarketDay] = []
    var tenMinute: [Metal: [Date: Double]] = [:]
    var intraday: [MarketQuote] = []

    func series(metric: MarketMetric, period: MarketPeriod, quote: MarketQuote?, now: Date) -> [PriceMark] {
        let archive = period.monthly ? monthly : daily
        let end = now
        let start = period.start(at: end, first: archive.first?.date)
        var marks: [Date: PriceMark] = [:]
        if period != .day {
            let initial = MarketDay.key(start), last = MarketDay.key(end)
            for row in archive where row.day >= initial && row.day <= last {
                if let value = metric.value(row), let date = row.date {
                    marks[date] = PriceMark(date: date, value: value, kind: period.monthly ? .monthly : .daily)
                }
            }
        }
        if period == .day {
            let closes: [Date: Double]
            if let metal = metric.metal {
                closes = tenMinute[metal] ?? [:]
            } else {
                var ratios: [Date: Double] = [:]
                for (date, gold) in tenMinute[.gold] ?? [:] {
                    if let silver = tenMinute[.silver]?[date], silver > 0 { ratios[date] = gold / silver }
                }
                closes = ratios
            }
            for (date, value) in closes where date >= start && date <= now {
                marks[date] = PriceMark(date: date, value: value, kind: .intraday)
            }
        }
        if !period.monthly && (period != .day || marks.isEmpty) {
            let current = [quote].compactMap { $0 }
            let samples = period == .day ? intraday + current : current
            for sample in samples {
                guard let spot = metric.spot(sample), spot.date >= start, spot.date <= now.addingTimeInterval(300),
                      (period == .day || MarketDay.key(spot.date) == MarketDay.key(now)) else { continue }
                marks[spot.date] = spot
            }
        }
        var ordered = marks.values.sorted { $0.date < $1.date }
        let gap: TimeInterval = period.monthly ? 45 * 86_400 : period == .day ? 3_600 : 5 * 86_400
        var segment = 0
        for index in ordered.indices.dropFirst() {
            if ordered[index].date.timeIntervalSince(ordered[index-1].date) > gap { segment += 1 }
            ordered[index].segment = segment
        }
        return ordered
    }
}
