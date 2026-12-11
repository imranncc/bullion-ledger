import Foundation

public struct RatioRule: Codable, Equatable, Sendable {
    public var lower: Double?
    public var upper: Double?
    public var resetDistance: Double
    public init(lower: Double? = nil, upper: Double? = nil, resetDistance: Double = 1) {
        self.lower = lower
        self.upper = upper
        self.resetDistance = resetDistance
    }
    public func validate() throws {
        try require(lower != nil || upper != nil, "Enter at least one ratio threshold.")
        try require(lower.map(positive) ?? true, "Lower ratio must be positive.")
        try require(upper.map(positive) ?? true, "Upper ratio must be positive.")
        try require(positive(resetDistance), "Re-arm distance must be positive.")
        if let upper { try require(resetDistance < upper, "Re-arm distance must be less than the upper ratio.") }
        if let lower, let upper {
            try require(upper - lower > resetDistance, "Leave more than the re-arm distance between ratio thresholds.")
        }
    }
}

public struct RatioCursor: Codable, Sendable {
    let rule: RatioRule
    var goldAt: Date
    var silverAt: Date
    var lowerArmed: Bool
    var upperArmed: Bool
}

extension Monitor {
    static func reviewRatio(_ state: inout Ledger, quote: MarketQuote, now: Date) {
        guard let rule = state.rules.ratioRule else { state.ratioCursor = nil; return }
        let ratio = quote.ratio
        guard ratio.isFinite, ratio > 0, (try? rule.validate()) != nil else { return }
        guard var cursor = state.ratioCursor, cursor.rule == rule else {
            state.ratioCursor = RatioCursor(rule: rule, goldAt: quote.goldAt, silverAt: quote.silverAt,
                lowerArmed: rule.lower.map { ratio > $0 } ?? false,
                upperArmed: rule.upper.map { ratio < $0 } ?? false)
            return
        }
        guard quote.goldAt >= cursor.goldAt, quote.silverAt >= cursor.silverAt,
              quote.goldAt > cursor.goldAt || quote.silverAt > cursor.silverAt else { return }
        cursor.goldAt = quote.goldAt
        cursor.silverAt = quote.silverAt
        var crossing: (side: String, threshold: Double)?
        if let lower = rule.lower {
            if ratio <= lower && cursor.lowerArmed {
                crossing = ("lower", lower)
                cursor.lowerArmed = false
            } else if ratio >= lower + rule.resetDistance { cursor.lowerArmed = true }
        }
        if let upper = rule.upper {
            if ratio >= upper && cursor.upperArmed {
                crossing = ("upper", upper)
                cursor.upperArmed = false
            } else if ratio <= upper - rule.resetDistance { cursor.upperArmed = true }
        }
        state.ratioCursor = cursor
        guard let crossing else { return }
        let key = "gsr:\(crossing.side):\(quote.goldAt.timeIntervalSince1970):\(quote.silverAt.timeIntervalSince1970)"
        guard !state.events.contains(where: { $0.key == key }) else { return }
        let message = "The spot gold/silver ratio reached \(Display.number(ratio)), crossing your \(crossing.side) level of \(Display.number(crossing.threshold)). Compare private bid and ask quotes in the swap planner."
        record(&state, event: Activity(at: now, kind: "ratio crossing", message: message, key: key), notify: true)
    }
}
