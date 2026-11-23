import Foundation
import Compression

/// Monthly World Bank commodity averages combined with matching Bank of Canada FX.
/// The bundle supplies earlier history. This refresh only needs dates covered by Valet.
public struct MonthlyMarketProvider: Sendable {
    private struct FX: Decodable {
        struct Rate: Decodable { let v: String }
        struct Month: Decodable { let d: String; let FXMUSDCAD: Rate? }
        let observations: [Month]
    }
    public init() {}

    public static func decode(workbook: Data, exchange: Data) throws -> [MarketDay] {
        let archive = try WorkbookArchive(workbook)
        let strings = WorkbookCells()
        try strings.parse(archive.member("xl/sharedStrings.xml", maxSize: 1_500_000))
        let sheet = WorkbookCells(strings: strings.shared)
        try sheet.parse(archive.member("xl/worksheets/sheet2.xml", maxSize: 8_000_000))
        let observations = try JSONDecoder().decode(FX.self, from: exchange)
        var fx = [String: Double]()
        for item in observations.observations {
            if let text = item.FXMUSDCAD?.v, let value = Double(text), positive(value) {
                fx[String(item.d.prefix(7))] = value
            }
        }
        guard let headerIndex = sheet.rows.firstIndex(where: { $0.values.contains("Platinum") && $0.values.contains("Copper") }),
              headerIndex + 1 < sheet.rows.count else { throw LedgerError.invalid("Unknown monthly price table.") }
        let names = sheet.rows[headerIndex], units = sheet.rows[headerIndex + 1]
        func column(_ name: String, unit: String) throws -> String {
            guard let key = names.first(where: { $0.value == name })?.key, units[key] == unit else {
                throw LedgerError.invalid("Unrecognized monthly quote unit.")
            }
            return key
        }
        let gold = try column("Gold", unit: "($/troy oz)"), silver = try column("Silver", unit: "($/troy oz)")
        let platinum = try column("Platinum", unit: "($/troy oz)"), copper = try column("Copper", unit: "($/mt)")
        return sheet.rows.compactMap { row in
            guard let raw = row["A"], raw.count == 7 else { return nil }
            let month = raw.replacingOccurrences(of: "M", with: "-")
            guard let rate = fx[month],
                  let g = row[gold].flatMap(Double.init), let s = row[silver].flatMap(Double.init),
                  let pt = row[platinum].flatMap(Double.init), let cu = row[copper].flatMap(Double.init),
                  [g, s, pt, cu].allSatisfy(positive) else { return nil }
            var result = MarketDay(day: month + "-01", goldCAD: rate * g, silverCAD: rate * s)
            result.platinumCAD = pt * rate
            result.copperCAD = cu * rate * WeightUnit.troyOunces.gramsPerUnit / 1_000_000
            return result.isValid ? result : nil
        }
    }
}

/// Bounded, read-only access to two named Office Open XML members. Never extracts paths to disk.
private struct WorkbookArchive {
    let data: Data
    let directory: Int
    let entries: Int

    init(_ data: Data) throws {
        guard data.count >= 22, data.count <= 3_000_000 else { throw LedgerError.invalid("Invalid workbook.") }
        self.data = data
        var end = data.count - 22
        // The current publisher emits no ZIP comment; accept standard comments up to 65,535 bytes.
        let floor = max(0, end - 65_535)
        while end > floor && data.ooxmlInteger(end, count: 4) != 0x06054b50 { end -= 1 }
        guard data.ooxmlInteger(end, count: 4) == 0x06054b50,
              let offset = data.ooxmlInteger(end + 16, count: 4),
              let count = data.ooxmlInteger(end + 10, count: 2), count <= 1_000 else { throw LedgerError.invalid("Invalid workbook directory.") }
        directory = offset
        entries = count
    }

    func member(_ name: String, maxSize: Int) throws -> Data {
        let invalid = LedgerError.invalid("Unsupported workbook member.")
        var pos = directory
        for _ in 0..<entries {
            guard data.ooxmlInteger(pos, count: 4) == 0x02014b50,
                  let size = data.ooxmlInteger(pos + 20, count: 4), let expanded = data.ooxmlInteger(pos + 24, count: 4),
                  let names = data.ooxmlInteger(pos + 28, count: 2), let extra = data.ooxmlInteger(pos + 30, count: 2),
                  let notes = data.ooxmlInteger(pos + 32, count: 2), let local = data.ooxmlInteger(pos + 42, count: 4),
                  pos + 46 + names + extra + notes <= data.count else { throw invalid }
            let path = String(decoding: data[(pos + 46)..<(pos + 46 + names)], as: UTF8.self)
            if path == name {
                guard data.ooxmlInteger(pos + 10, count: 2) == 8, expanded > 0, expanded <= maxSize, size > 0,
                      data.ooxmlInteger(local, count: 4) == 0x04034b50,
                      let localName = data.ooxmlInteger(local + 26, count: 2), let localExtra = data.ooxmlInteger(local + 28, count: 2)
                else { throw invalid }
                let begin = local + 30 + localName + localExtra
                guard begin + size <= data.count else { throw invalid }
                var output = Data(count: expanded)
                let actual = output.withUnsafeMutableBytes { dest in
                    data.withUnsafeBytes { src in
                        compression_decode_buffer(dest.bindMemory(to: UInt8.self).baseAddress!, expanded,
                            src.bindMemory(to: UInt8.self).baseAddress! + begin, size, nil, COMPRESSION_ZLIB)
                    }
                }
                guard actual == expanded else { throw invalid }
                return output
            }
            pos += 46 + names + extra + notes
        }
        throw invalid
    }
}

private extension Data {
    func ooxmlInteger(_ at: Int, count: Int) -> Int? {
        guard at >= 0, at + count <= self.count else { return nil }
        var result = 0
        for n in 0..<count { result |= Int(self[at + n]) << (8 * n) }
        return result
    }
}

private final class WorkbookCells: NSObject, XMLParserDelegate {
    var shared: [String]
    var rows = [[String: String]]()
    private var row = [String: String]()
    private var cellKey = "", cellValue = "", stringValue = ""
    private var sharedCell = false, readingValue = false, readingText = false
    init(strings: [String] = []) { shared = strings }

    func parse(_ bytes: Data) throws {
        let parser = XMLParser(data: bytes)
        parser.shouldResolveExternalEntities = false
        parser.delegate = self
        try require(parser.parse(), "Invalid workbook XML.")
    }
    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String] = [:]) {
        switch name {
        case "si": stringValue = ""
        case "t": readingText = true
        case "row": row.removeAll(keepingCapacity: true)
        case "c":
            cellKey = String((attributes["r"] ?? "").prefix { $0.isLetter })
            cellValue = ""
            sharedCell = attributes["t"] == "s"
        case "v": readingValue = true
        default: break
        }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if readingValue { cellValue += string }
        if readingText { stringValue += string }
    }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "t": readingText = false
        case "si": shared.append(stringValue)
        case "v": readingValue = false
        case "c":
            if sharedCell {
                if let ref = Int(cellValue), shared.indices.contains(ref) { row[cellKey] = shared[ref] }
            } else if !cellValue.isEmpty { row[cellKey] = cellValue }
        case "row": rows.append(row)
        default: break
        }
    }
}
