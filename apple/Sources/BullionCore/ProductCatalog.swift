import Foundation

/// A reusable product specification. Purchase details and unique bar or certificate numbers belong to a holding.
public struct BullionProduct: Codable, Identifiable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var manufacturer: String?
    public var metal: Metal
    public var weight: Double
    public var unit: WeightUnit
    public var purity: Double
    public var usesFineWeight: Bool
    public var vendorItemNumber: String?

    public init(copying holding: Holding) {
        id = "custom-" + UUID().uuidString
        name = holding.name.trimmingCharacters(in: .whitespacesAndNewlines)
        manufacturer = holding.manufacturer
        metal = holding.metal
        weight = holding.weight
        unit = holding.unit
        purity = holding.purity
        usesFineWeight = holding.usesFineWeight == true
        vendorItemNumber = holding.vendorItemNumber
    }

    fileprivate init(_ id: String, _ name: String, _ manufacturer: String, _ metal: Metal, _ weight: Double,
                     _ unit: WeightUnit, _ purity: Double, fine: Bool) {
        self.id = id
        self.name = name
        self.manufacturer = manufacturer
        self.metal = metal
        self.weight = weight
        self.unit = unit
        self.purity = purity
        self.usesFineWeight = fine
    }

    public func apply(to holding: inout Holding) {
        holding.name = name
        holding.manufacturer = manufacturer
        holding.metal = metal
        holding.weight = weight
        holding.unit = unit
        holding.purity = purity
        holding.usesFineWeight = usesFineWeight
        holding.vendorItemNumber = vendorItemNumber
    }

    public var specifications: String {
        "\(Display.number(weight)) \(unit.abbreviation) · \(metal.rawValue.capitalized) · \(Display.number(purity * 100))%"
    }

    public func validate() throws {
        try require(id.hasPrefix("custom-") && id.count <= 100, "Invalid custom product identifier.")
        var holding = Holding()
        apply(to: &holding)
        try holding.validate()
    }
}

public enum ProductCatalog {
    private static let mint = "Royal Canadian Mint"
    private static let mintBase = "https://www.mint.ca/en/shop/coins/2026/"
    private static let catalog: [(BullionProduct, String)] = [
        (.init("rcm-10g", "Royal Canadian Mint 10 g gold bar", mint, .gold, 10, .grams, 0.9999, fine: false),
         mintBase + "2026-10g-9999-pure-gold-bar-bullion"),
        (.init("maple-gold", "Gold Maple Leaf 1 oz bullion coin", mint, .gold, 1, .troyOunces, 0.9999, fine: true),
         mintBase + "2026-gml-1-oz-9999-pure-gold-coin-bullion"),
        (.init("maple-silver", "Silver Maple Leaf 1 oz bullion coin", mint, .silver, 1, .troyOunces, 0.9999, fine: true),
         mintBase + "2026-sml-1-oz-9999-pure-silver-coin-bullion"),
        (.init("pamp-fortuna-5g", "PAMP Lady Fortuna 5 g gold bar", "PAMP Suisse", .gold, 5, .grams, 0.9999, fine: false),
         "https://www.pamp.com/product/minted-ingots/lady-fortunatm-gold-minted-bar-5g"),
        (.init("pamp-suisse-1oz", "PAMP Suisse 1 oz gold bar", "PAMP Suisse", .gold, 1, .troyOunces, 0.9999, fine: false),
         "https://www.pamp.com/product/minted-ingots/pamp-suisse-gold-minted-bar-1oz"),
        (.init("gsm-walking-liberty", "Walking Liberty 1 oz copper round", "Golden State Mint", .copper, 1, .ounces, 0.999, fine: false),
         "https://www.goldenstatemint.com/1-oz-walking-liberty-copper-bullion-round.html")
    ] + valcambiProducts()

    private static func valcambiProducts() -> [(BullionProduct, String)] {
        let weights: [(Metal, Double, WeightUnit, Double)] = [
            (.gold, 1, .grams, 0.9999), (.gold, 2.5, .grams, 0.9999), (.gold, 5, .grams, 0.9999),
            (.gold, 10, .grams, 0.9999), (.gold, 20, .grams, 0.9999), (.gold, 1, .troyOunces, 0.9999),
            (.silver, 100, .grams, 0.999), (.silver, 1, .kilograms, 0.999),
            (.platinum, 10, .grams, 0.9995), (.platinum, 1, .troyOunces, 0.9995)
        ]
        return weights.map { metal, weight, unit, purity in
            let size = "\(weight.formatted(.number.locale(Locale(identifier: "en_CA")))) \(unit == .troyOunces ? "oz" : unit.abbreviation)"
            let product = BullionProduct("valcambi-\(metal.rawValue)-\(weight)-\(unit.rawValue)",
                                        "Valcambi Suisse \(size) \(metal.rawValue) bar", "Valcambi Suisse",
                                        metal, weight, unit, purity, fine: true)
            return (product, "https://valcambi.com/product/minted-bars/")
        }
    }

    public static let products = catalog.map(\.0)

    public static func manufacturerReference(for product: BullionProduct) -> String? {
        switch product.id {
        case "rcm-10g": "252253"
        case "pamp-fortuna-5g": "ZAUFS00079"
        case "pamp-suisse-1oz": "ZAUFS00444"
        case "gsm-walking-liberty": "WK1.0CU"
        default: nil
        }
    }

    public static func serialHint(for product: BullionProduct) -> String? {
        if product.id.hasPrefix("valcambi-") {
            return "Valcambi lists two letters followed by six digits for this bar. Enter the serial stamped on your own piece."
        }
        switch product.id {
        case "rcm-10g": return "The Mint’s 2026 10 g series uses the year and an X prefix. Check the full number on your own bar."
        case "pamp-fortuna-5g", "pamp-suisse-1oz": return "Use the serial on your own bar or its CertiPAMP assay card."
        default: return nil
        }
    }

    public static func source(for product: BullionProduct) -> URL? {
        catalog.first(where: { $0.0.id == product.id }).flatMap { URL(string: $0.1) }
    }

    /// Matches independent words and common engraved weight formats, such as "10g" and "1oz".
    public static func matches(_ query: String, in text: String) -> Bool {
        func normalized(_ value: String) -> String {
            value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_CA"))
                .replacingOccurrences(of: #"(?<=\d)(?=[a-z])"#, with: " ", options: .regularExpression)
        }
        let fullText = normalized(text)
        return normalized(query).split(whereSeparator: { $0.isWhitespace }).allSatisfy { fullText.contains($0) }
    }

    public static func search(_ products: [BullionProduct], query: String) -> [BullionProduct] {
        products.filter { product in
            var terms = [product.name, product.metal.symbol, product.specifications, product.unit.label]
            terms += [product.manufacturer, product.vendorItemNumber, manufacturerReference(for: product)].compactMap { $0 }
            if product.manufacturer == mint { terms.append("RCM") }
            return matches(query, in: terms.joined(separator: " "))
        }
    }
}

extension Ledger {
    /// The same item can be referenced on many receipts. Saving it twice retains one reusable template.
    public mutating func rememberProduct(from holding: Holding) {
        let new = BullionProduct(copying: holding)
        var library = customProducts ?? []
        let alreadySaved = library.contains { existing in
            existing.name.localizedCaseInsensitiveCompare(new.name) == .orderedSame &&
            existing.manufacturer == new.manufacturer && existing.metal == new.metal && existing.weight == new.weight &&
            existing.unit == new.unit && existing.purity == new.purity && existing.usesFineWeight == new.usesFineWeight &&
            existing.vendorItemNumber == new.vendorItemNumber
        }
        guard !alreadySaved else { return }
        library.append(new)
        customProducts = library
    }
}
