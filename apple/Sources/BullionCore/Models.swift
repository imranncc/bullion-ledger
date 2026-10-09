import Foundation

public enum LedgerError: Error, LocalizedError, Sendable {
    case invalid(String)
    public var errorDescription: String? { switch self { case .invalid(let message): message } }
}
func require(_ condition: Bool, _ message: String) throws { if !condition { throw LedgerError.invalid(message) } }
func positive(_ value: Double) -> Bool { value.isFinite && value > 0 }
func nonnegative(_ value: Double) -> Bool { value.isFinite && value >= 0 }
public enum Metal: String, Codable, CaseIterable, Identifiable, Sendable {
    case gold, silver, platinum, copper
    public static let rotationMetals: [Metal] = [.gold, .silver]
    public var id: String { rawValue }
    public var symbol: String {
        switch self {
        case .gold: "XAU"
        case .silver: "XAG"
        case .platinum: "XPT"
        case .copper: "HG"
        }
    }
    /// Only used for gold/silver rotations after checking the holding's eligibility.
    public var other: Metal { self == .gold ? .silver : .gold }
}

public enum WeightUnit: String, Codable, CaseIterable, Sendable {
    case troyOunces, grams, kilograms, ounces, pounds

    public var label: String {
        switch self {
        case .troyOunces: "Troy ounces (ozt)"
        case .grams: "Grams (g)"
        case .kilograms: "Kilograms (kg)"
        case .ounces: "Ounces (avoirdupois)"
        case .pounds: "Pounds (avoirdupois)"
        }
    }
    public var abbreviation: String {
        switch self {
        case .troyOunces: "ozt"
        case .grams: "g"
        case .kilograms: "kg"
        case .ounces: "oz av"
        case .pounds: "lb"
        }
    }
    public var gramsPerUnit: Double {
        switch self {
        case .troyOunces: 31.1034768
        case .grams: 1
        case .kilograms: 1000
        case .ounces: 28.349523125
        case .pounds: 453.59237
        }
    }
}
public enum AcquisitionRewardPolicy: String, Codable, CaseIterable, Sendable {
    case noReward, costcoExecutive, confirmedAmount
}

public struct Holding: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var name = ""
    public var metal: Metal = .gold
    public var quantity = 1
    public var weight = 1.0
    public var unit: WeightUnit = .troyOunces
    public var purity = 0.9999
    /// Nil on older entries, whose weight is always gross.
    public var usesFineWeight: Bool?
    public var manufacturer: String?
    public var serialNumber: String?
    public var vendorItemNumber: String?
    /// Original receipt amount in CAD for the entire lot, before rewards.
    public var costCAD: Double?
    public var rewardPolicy: AcquisitionRewardPolicy?
    /// Eligible pre-tax portion of the receipt. Nil uses the full receipt for a Costco estimate.
    public var eligibleSubtotalCAD: Double?
    /// Amount attributed to this entire lot when reconciling an actual reward.
    public var confirmedRewardCAD: Double?
    public var acquiredAt = Date()
    public var notes = ""
    public var observedBidCAD: Double?
    public var observedAskCAD: Double?
    public var observedAt: Date?
    public init() {}
    public var fineOuncesPerUnit: Double {
        let troyWeight = weight * (unit.gramsPerUnit / WeightUnit.troyOunces.gramsPerUnit)
        return usesFineWeight == true ? troyWeight : troyWeight * purity
    }
    public var fineOunces: Double { fineOuncesPerUnit * Double(quantity) }

    public var effectiveRewardPolicy: AcquisitionRewardPolicy {
        if let rewardPolicy { return rewardPolicy }
        // Older versions recorded Executive purchases as gross and explicitly marked them in notes.
        if notes.localizedCaseInsensitiveContains("Costco item") &&
            notes.localizedCaseInsensitiveContains("gross cost before executive reward") {
            return .costcoExecutive
        }
        return .noReward
    }

    /// The Costco estimate assumes the member has sufficient room left under their membership-year limit.
    public var rewardCAD: Double? {
        guard let costCAD, nonnegative(costCAD) else { return nil }
        switch effectiveRewardPolicy {
        case .noReward:
            return 0
        case .confirmedAmount:
            return confirmedRewardCAD
        case .costcoExecutive:
            let eligible = eligibleSubtotalCAD ?? costCAD
            guard nonnegative(eligible), eligible <= costCAD else { return nil }
            let annualLimit = 1_250.0
            if eligible >= annualLimit * 50 { return annualLimit }
            guard let amount = Decimal(string: String(eligible), locale: Locale(identifier: "en_US_POSIX")) else { return 0 }
            var estimate = amount / 50
            var rounded = Decimal()
            NSDecimalRound(&rounded, &estimate, 2, .plain)
            return NSDecimalNumber(decimal: rounded).doubleValue
        }
    }

    public var netCostCAD: Double? {
        guard let costCAD, let rewardCAD else { return nil }
        return costCAD - rewardCAD
    }

    public func validate() throws {
        try require(!name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.count <= 200, "Enter a holding name (up to 200 characters).")
        try require(quantity > 0 && quantity <= 1_000_000, "Quantity must be 1–1,000,000 whole pieces.")
        try require(positive(weight) && weight <= 1_000_000 && positive(purity) && purity <= 1, "Weight must be positive and purity must be greater than 0 and at most 1.")
        try require(costCAD.map(nonnegative) ?? true, "Acquisition cost must be nonnegative CAD.")
        if let eligibleSubtotalCAD {
            try require(effectiveRewardPolicy == .costcoExecutive && nonnegative(eligibleSubtotalCAD) &&
                        costCAD.map { eligibleSubtotalCAD <= $0 } == true,
                        "The eligible Costco subtotal must be between zero and the receipt amount.")
        }
        if effectiveRewardPolicy == .confirmedAmount {
            guard let confirmedRewardCAD, nonnegative(confirmedRewardCAD),
                  costCAD.map({ confirmedRewardCAD <= $0 }) == true else {
                throw LedgerError.invalid("The confirmed reward must be between zero and the receipt amount.")
            }
            try require((confirmedRewardCAD * 100).rounded() / 100 == confirmedRewardCAD,
                        "Enter the confirmed reward in dollars and cents.")
        } else {
            try require(confirmedRewardCAD == nil, "Choose a confirmed reward to enter an actual amount.")
        }
        try require(observedBidCAD.map(positive) ?? true, "Observed bid must be positive CAD per fine oz.")
        try require(observedAskCAD.map(positive) ?? true, "Observed ask must be positive CAD per fine oz.")
        try require((observedBidCAD == nil && observedAskCAD == nil) || observedAt != nil, "Observed prices need a timestamp.")
        try require((manufacturer?.count ?? 0) <= 200 && (vendorItemNumber?.count ?? 0) <= 200 && (serialNumber?.count ?? 0) <= 10_000, "Product references are too long.")
        try require(notes.count <= 10_000 && acquiredAt.timeIntervalSince1970.isFinite, "Invalid notes or date.")
    }
}
public struct MarketQuote: Codable, Equatable, Sendable {
    public var goldCAD: Double
    public var silverCAD: Double
    public var goldAt: Date
    public var silverAt: Date
    public var platinumCAD: Double?
    public var platinumAt: Date?
    public var copperCAD: Double?
    public var copperAt: Date?
    public var fetchedAt: Date
    public var source: String
    public init(goldCAD: Double, silverCAD: Double, goldAt: Date, silverAt: Date, fetchedAt: Date, source: String = "Synthetic CAD per fine troy oz") {
        self.goldCAD = goldCAD; self.silverCAD = silverCAD; self.goldAt = goldAt; self.silverAt = silverAt; self.fetchedAt = fetchedAt; self.source = source
    }
    public var ratio: Double { goldCAD / silverCAD }
    public func priceIfAvailable(_ metal: Metal) -> Double? {
        switch metal {
        case .gold: return goldCAD
        case .silver: return silverCAD
        case .platinum: return platinumCAD
        case .copper: return copperCAD
        }
    }
    public func validate() throws {
        try require(positive(goldCAD) && positive(silverCAD), "Invalid market prices.")
        for (price, date) in [(platinumCAD, platinumAt), (copperCAD, copperAt)] {
            try require((price == nil) == (date == nil), "A metal price and its timestamp must be recorded together.")
            try require(price.map(positive) ?? true, "Invalid additional metal price.")
            try require(date?.timeIntervalSince1970.isFinite ?? true, "Invalid additional metal timestamp.")
        }
        try require([goldAt, silverAt, fetchedAt].allSatisfy { $0.timeIntervalSince1970.isFinite }, "Invalid quote timestamps.")
    }
    public func isFresh(at now: Date) -> Bool {
        (try? validate()) != nil && [goldAt, silverAt, fetchedAt].allSatisfy { now.timeIntervalSince($0) >= -300 && now.timeIntervalSince($0) <= 86_400 } && abs(goldAt.timeIntervalSince(silverAt)) <= 3_600
    }
}
public struct Valuation: Sendable {
    private var amounts: [Metal: Double] = [:]
    public private(set) var knownCostCAD = 0.0
    public private(set) var knownCostSpotCAD = 0.0
    public private(set) var costCoverageCount = 0
    public private(set) var unpricedLotCount = 0
    public var goldCAD: Double { amounts[.gold] ?? 0 }
    public var silverCAD: Double { amounts[.silver] ?? 0 }
    public var totalCAD: Double { amounts.values.reduce(0, +) }
    /// Allocation inside the gold/silver strategy sleeve.
    public var silverFraction: Double? {
        let sleeve = goldCAD + silverCAD
        return sleeve > 0 ? silverCAD / sleeve : nil
    }
    public var knownCostGainCAD: Double { knownCostSpotCAD - knownCostCAD }
    public func pricedCAD(for metal: Metal) -> Double? { amounts[metal] }
    public init(holdings: [Holding], quote: MarketQuote) {
        for metal in Metal.allCases where quote.priceIfAvailable(metal) != nil {
            amounts[metal] = 0
        }
        for lot in holdings {
            guard let price = quote.priceIfAvailable(lot.metal) else {
                unpricedLotCount += 1
                continue
            }
            let value = lot.fineOunces * price
            amounts[lot.metal, default: 0] += value
            if let cost = lot.netCostCAD {
                knownCostCAD += cost
                knownCostSpotCAD += value
                costCoverageCount += 1
            }
        }
    }
}
public struct Rules: Codable, Equatable, Sendable {
    public var enabled = false
    public var targetSilver = 0.10
    public var lowerSilver = 0.075
    public var upperSilver = 0.125
    public var minimumTradeCAD = 250.0
    public var notifyDrift: Bool?
    public var ratioRule: RatioRule?
    public var reviewDay = 1
    public var cooldownDays = 28
    public init() {}
    public func validate() throws {
        try ratioRule?.validate()
        try require(lowerSilver.isFinite && upperSilver.isFinite && targetSilver.isFinite && lowerSilver >= 0 && lowerSilver < targetSilver && targetSilver < upperSilver && upperSilver <= 1, "Bands must satisfy 0 ≤ lower < target < upper ≤ 100%.")
        try require(nonnegative(minimumTradeCAD) && (1...28).contains(reviewDay) && (1...365).contains(cooldownDays), "Invalid minimum trade, review day (1–28), or cooldown (1–365 days).")
    }
}
public struct Activity: Codable, Identifiable, Sendable {
    public var id = UUID()
    public var at: Date
    public var kind: String
    public var message: String
    public var key: String
    public init(at: Date, kind: String, message: String, key: String) { self.at = at; self.kind = kind; self.message = message; self.key = key }
}
public enum DeliveryStatus: String, Codable, Sendable { case queued, disabled, simulated, acceptedByProvider, failed }
public struct NotificationItem: Codable, Identifiable, Sendable {
    public var id = UUID()
    public var eventID: UUID
    public var createdAt: Date
    public var status: DeliveryStatus = .queued
    public var attempts = 0
    public var detail = "Queued only; not delivered."
    public init(eventID: UUID, createdAt: Date) { self.eventID = eventID; self.createdAt = createdAt }
}
public struct Ledger: Codable, Sendable {
    public var schemaVersion = 1
    public var holdings: [Holding] = []
    public var customProducts: [BullionProduct]?
    public var rules = Rules() {
        didSet {
            if rules.enabled != oldValue.enabled || rules.ratioRule != oldValue.ratioRule { ratioCursor = nil }
        }
    }
    public var ratioCursor: RatioCursor?
    public var quote: MarketQuote?
    public var quoteHistory: [MarketQuote] = []
    public var quoteError: String?
    public var lastFetchAttempt: Date?
    public var lastMonitorCheck: Date?
    public var lastReviewMonth: String?
    public var events: [Activity] = []
    public var outbox: [NotificationItem] = []
    public var swap: SwapRequest?
    public init() {}
    public mutating func recordPortfolioActivity(_ kind: String, message: String) {
        let event = Activity(at: Date(), kind: kind, message: message, key: UUID().uuidString)
        Monitor.record(&self, event: event, notify: false)
    }

    public func validate() throws {
        try ratioCursor?.rule.validate()
        try require(schemaVersion == 1, "Unsupported ledger version.")
        try require(holdings.count <= 10_000 && Set(holdings.map(\.id)).count == holdings.count, "Too many holdings or duplicate holding IDs.")
        if let customProducts {
            try require(customProducts.count <= 10_000 && Set(customProducts.map(\.id)).count == customProducts.count, "Too many custom products or duplicate product IDs.")
            for product in customProducts { try product.validate() }
        }
        for h in holdings { try h.validate() }; try rules.validate(); try quote?.validate()
        try require(quoteHistory.count <= 400 && events.count <= 2_000 && outbox.count <= 2_000, "History exceeds supported limits.")
        for q in quoteHistory { try q.validate() }; try swap?.validate()
        try require([lastFetchAttempt, lastMonitorCheck].compactMap { $0 }.allSatisfy { $0.timeIntervalSince1970.isFinite }, "Invalid monitor timestamps.")
        if let month = lastReviewMonth { try require(month.range(of: #"^[0-9]{4}-(0[1-9]|1[0-2])$"#, options: .regularExpression) != nil, "Invalid review month.") }
        try require(events.allSatisfy { $0.at.timeIntervalSince1970.isFinite && !$0.kind.isEmpty && $0.kind.count <= 100 && !$0.key.isEmpty && $0.key.count <= 300 && $0.message.count <= 20_000 }, "Invalid activity record.")
        try require(outbox.allSatisfy { $0.createdAt.timeIntervalSince1970.isFinite && (0...100_000).contains($0.attempts) && $0.detail.count <= 20_000 }, "Invalid outbox record.")
        try require(Set(outbox.map(\.eventID)).count == outbox.count, "Duplicate notification for an event.")
        try require(Set(events.map(\.id)).count == events.count && Set(events.map(\.key)).count == events.count && Set(outbox.map(\.id)).count == outbox.count, "Duplicate history records.")
        try require(outbox.allSatisfy { item in events.contains { $0.id == item.eventID } }, "Outbox event missing.")
    }
}
public enum Display {
    public static func cad(_ value: Double) -> String { value.formatted(.currency(code: "CAD")) }
    public static func number(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...4))) }
}
