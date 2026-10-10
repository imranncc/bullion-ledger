import Foundation

public enum ReviewAction: String, Sendable {
    case hold, contribution, swap, waiting
}

public struct ReviewReading: Sendable {
    public let action: ReviewAction
    public let title: String
    public let reason: String
    public var detail: String?
    public var silverFraction: Double?
    public var ratio: Double?
    public var offerRatio: Double?
    public var returnBreakEven: Double?
    public var returnBuysGold = false
    public var afterSilverFraction: Double?
    public var remainingCashCAD: Double?
}

public struct PurchaseAssumptions: Sendable {
    public var budgetCAD: Double
    public var premiumPercent: Double
    public var feeCAD: Double
    public var goldFineOz: Double
    public var silverFineOz: Double
    public var returnCostPercent: Double
    public var maximumSwapCostPercent: Double

    public init(budgetCAD: Double = 0, premiumPercent: Double = 0, feeCAD: Double = 0,
                goldFineOz: Double = 1, silverFineOz: Double = 1, maximumSwapCostPercent: Double = 3, returnCostPercent: Double = 0) {
        self.budgetCAD = budgetCAD
        self.premiumPercent = premiumPercent
        self.feeCAD = feeCAD
        self.goldFineOz = goldFineOz
        self.silverFineOz = silverFineOz
        self.maximumSwapCostPercent = maximumSwapCostPercent
        self.returnCostPercent = returnCostPercent
    }

    var valid: Bool {
        [budgetCAD, premiumPercent, feeCAD, maximumSwapCostPercent].allSatisfy(nonnegative)
            && (0..<100).contains(returnCostPercent) && maximumSwapCostPercent <= 100 && positive(goldFineOz) && positive(silverFineOz)
    }
}

public struct DecisionReviewStrategy: ReviewStrategy {
    public let id = "physical-monitor-v1"
    public let assumptions: PurchaseAssumptions
    public init(assumptions: PurchaseAssumptions) { self.assumptions = assumptions }

    public func evaluate(ledger: Ledger, now: Date) -> StrategyDecision {
        let reading = DecisionMonitor.evaluate(ledger, assumptions: assumptions, at: now)
        return .init(opportunity: reading.action == .swap || reading.action == .contribution,
                     reason: [reading.title, reading.reason, reading.detail].compactMap { $0 }.joined(separator: " · "))
    }
}

public enum DecisionMonitor {
    public static func evaluate(_ ledger: Ledger, assumptions: PurchaseAssumptions, at now: Date) -> ReviewReading {
        guard !ledger.holdings.isEmpty else {
            return .init(action: .waiting, title: "Add a holding", reason: "Save a physical lot to start measuring your allocation.")
        }
        guard let quote = ledger.quote, quote.isFresh(at: now), ledger.quoteError == nil else {
            return .init(action: .waiting, title: "Await fresh prices", reason: "Both gold and silver need a verified CAD price within 24 hours. Pull down to refresh.")
        }
        let pair = ledger.holdings.filter { $0.metal == .gold || $0.metal == .silver }
        let value = Valuation(holdings: pair, quote: quote)
        guard let share = value.silverFraction else {
            return .init(action: .waiting, title: "No gold or silver to review", reason: "The rotation rules use your gold and silver holdings. You can explore your other metals in the price scenario.")
        }
        var reading = evaluatePair(ledger, value: value, share: share, quote: quote, assumptions: assumptions, at: now)
        reading.silverFraction = share
        reading.ratio = quote.ratio
        return reading
    }

    private static func evaluatePair(_ ledger: Ledger, value: Valuation, share: Double, quote: MarketQuote,
                                     assumptions: PurchaseAssumptions, at now: Date) -> ReviewReading {
        let rules = ledger.rules
        guard assumptions.valid, (try? rules.validate()) != nil else {
            return .init(action: .waiting, title: "Check your assumptions", reason: "Use positive piece weights, nonnegative costs and a swap cost limit from 0% to 100%. Return costs must be below 100%. Check that the target lies inside its allocation band.")
        }
        if let candidate = contribution(value: value, share: share, target: rules.targetSilver, quote: quote, plan: assumptions) {
            return candidate
        }
        let driftBuy: Metal? = share < rules.lowerSilver ? .silver : share > rules.upperSilver ? .gold : nil
        var ratioBuy: Metal?
        if let upper = rules.ratioRule?.upper, quote.ratio >= upper { ratioBuy = .silver }
        if let lower = rules.ratioRule?.lower, quote.ratio <= lower { ratioBuy = .gold }
        if let driftBuy, let ratioBuy, driftBuy != ratioBuy {
            return .init(action: .hold, title: "Hold", reason: "Your ratio and allocation rules point to opposite metals. Wait for the rules to agree or review a planned cash contribution.")
        }
        guard let buy = driftBuy ?? ratioBuy else {
            let detail = assumptions.budgetCAD > 0 ? "At the entered costs, no whole piece within budget brings the mix closer to target." : nil
            return .init(action: .hold, title: "Hold", reason: "Silver is inside your allocation band. \(rules.ratioRule == nil ? "No ratio trigger is set." : "The ratio has not reached a configured limit.")", detail: detail)
        }
        let trigger = driftBuy != nil ? "Silver is outside your allocation band." : "The spot ratio has reached your configured level."
        guard let offer = ledger.swap, let holding = ledger.holdings.first(where: { $0.id == offer.holdingID }),
              (holding.metal == .silver && buy == .gold) || (holding.metal == .gold && buy == .silver) else {
            return .init(action: .hold, title: "Hold · check offers", reason: trigger, detail: "Enter a current bid for \(buy == .silver ? "gold" : "silver") and an ask for \(buy.rawValue) in the swap planner.")
        }
        do {
            let swap = try SwapPlanner.calculate(offer, holdings: ledger.holdings, quote: quote, minimumCAD: rules.minimumTradeCAD, now: now)
            let netPrice = offer.sellBidCAD - swap.feesCAD / swap.soldFineOunces
            let ratio = buy == .silver ? netPrice / offer.buyAskCAD : offer.buyAskCAD / netPrice
            let beforeSoldValue = swap.soldFineOunces * (holding.metal == .gold ? quote.goldCAD : quote.silverCAD)
            let costPercent = max(0, -swap.spotValueChangeIncludingCashCAD / beforeSoldValue * 100)
            var assessment = ReviewReading(action: .swap, title: "Review a swap into " + buy.rawValue,
                reason: trigger, detail: "The offer buys \(swap.boughtUnits) whole \(buy.rawValue) \(swap.boughtUnits == 1 ? "piece" : "pieces") with \(Display.cad(swap.feesCAD)) in fees. Immediate spot cost is \(percent(costPercent / 100)) of the metal sold.")
            if costPercent > assumptions.maximumSwapCostPercent {
                assessment = .init(action: .hold, title: "Hold · cost exceeds limit", reason: "The offer gives up \(percent(costPercent / 100)) of the sold metal’s spot value after fees and leftover cash. Your limit is \(percent(assumptions.maximumSwapCostPercent / 100)).")
            } else if ratioBuy != nil, (buy == .silver && ratio < (rules.ratioRule?.upper ?? 0)) || (buy == .gold && ratio > (rules.ratioRule?.lower ?? .infinity)) {
                assessment = .init(action: .hold, title: "Hold · spread absorbs the signal", reason: "The fee-adjusted offer falls short of the ratio level you set.")
            } else if !acceptableMix(current: share, after: swap.postSilverFraction, rules: rules) {
                assessment = .init(action: .hold, title: "Hold · adjust the lot size", reason: "This whole-piece swap overshoots the allocation rule. Try fewer pieces or another denomination.")
            }
            assessment.offerRatio = ratio
            let netReturnable = swap.boughtFineOunces * (1 - assumptions.returnCostPercent / 100)
            assessment.returnBuysGold = buy == .silver
            assessment.returnBreakEven = buy == .silver ? netReturnable / swap.soldFineOunces : swap.soldFineOunces / netReturnable
            assessment.afterSilverFraction = swap.postSilverFraction
            assessment.remainingCashCAD = swap.residualCAD
            return assessment
        } catch {
            return .init(action: .hold, title: "Hold · update the offer", reason: trigger, detail: error.localizedDescription)
        }
    }

    private static func acceptableMix(current: Double, after: Double, rules: Rules) -> Bool {
        if current < rules.lowerSilver { return after > current && after <= rules.upperSilver && abs(after - rules.targetSilver) < abs(current - rules.targetSilver) }
        if current > rules.upperSilver { return after < current && after >= rules.lowerSilver && abs(after - rules.targetSilver) < abs(current - rules.targetSilver) }
        return (rules.lowerSilver...rules.upperSilver).contains(after)
    }

    private static func contribution(value: Valuation, share: Double, target: Double, quote: MarketQuote, plan: PurchaseAssumptions) -> ReviewReading? {
        guard plan.budgetCAD > plan.feeCAD, share != target else { return nil }
        let silver = share < target
        let piece = (silver ? quote.silverCAD * plan.silverFineOz : quote.goldCAD * plan.goldFineOz)
        let ask = piece * (1 + plan.premiumPercent / 100)
        let capacity = floor((plan.budgetCAD - plan.feeCAD) / ask)
        guard capacity >= 1, positive(ask) else { return nil }
        let pairTotal = value.goldCAD + value.silverCAD
        let toTarget = silver ? (target * pairTotal - value.silverCAD) / (1 - target) : value.silverCAD / target - pairTotal
        let idealCount = toTarget / piece
        // Try both whole counts around the exact solution, capped by the available cash.
        let candidates = [floor(idealCount), ceil(idealCount)].map { min(capacity, max(1, $0)) }
        func newFraction(_ pieces: Double) -> Double {
            (value.silverCAD + (silver ? pieces * piece : 0)) / (pairTotal + pieces * piece)
        }
        guard let count = candidates.min(by: { abs(newFraction($0) - target) < abs(newFraction($1) - target) }),
              count.isFinite, abs(newFraction(count) - target) + 1e-10 < abs(share - target) else { return nil }
        let total = count * ask + plan.feeCAD
        return .init(action: .contribution, title: "Review a \(silver ? "silver" : "gold") purchase",
                     reason: "Your planned cash can bring the mix closer to target without selling a holding.",
                     detail: "\(Display.number(count)) whole \(count == 1 ? "piece" : "pieces") at an estimated \(Display.cad(ask)) each plus \(Display.cad(plan.feeCAD)) in costs. Estimated total \(Display.cad(total)). Confirm the available pieces and asking price.",
                     afterSilverFraction: newFraction(count), remainingCashCAD: max(0, plan.budgetCAD - total))
    }

    private static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0...2)))
    }

    public static func scenarioPrices(_ quote: MarketQuote, at now: Date) -> [Metal: Double] {
        guard quote.isFresh(at: now) else { return [:] }
        var prices: [Metal: Double] = [.gold: quote.goldCAD, .silver: quote.silverCAD]
        for (metal, date) in [(Metal.platinum, quote.platinumAt), (.copper, quote.copperAt)] {
            if let date, (-300...86_400).contains(now.timeIntervalSince(date)), let price = quote.priceIfAvailable(metal) {
                prices[metal] = price
            }
        }
        return prices
    }

    /// Returns nil if any held metal lacks a price. Cash, spreads, and taxes are excluded.
    public static func scenario(holdings: [Holding], pricesCAD: [Metal: Double], moves: [Metal: Double]) -> (baseline: Double, projected: Double)? {
        guard !holdings.isEmpty else { return nil }
        var base = 0.0
        var changed = 0.0
        for holding in holdings {
            guard let price = pricesCAD[holding.metal], positive(price) else { return nil }
            let move = moves[holding.metal, default: 0]
            guard move.isFinite, move >= -1 else { return nil }
            let value = holding.fineOunces * price
            base += value
            changed += value * (1 + move)
        }
        guard positive(base), nonnegative(changed) else { return nil }
        return (base, changed)
    }
}
