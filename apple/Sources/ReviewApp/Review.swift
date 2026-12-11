import SwiftUI
import Charts
import BullionCore

@main struct ReviewApp: App {
    var body: some Scene {
        WindowGroup("Bullion Ledger") { Review() }
    }
}

struct Review: View {
    @State private var lots = [Sample.lot()]
    @State private var metal = Metal.gold
    @State private var selection: Date?
    @State private var draft = Draft()
    @State private var shock = 0.0
    private var value: Valuation { Valuation(holdings: lots, quote: Sample.quote) }
    private var candles: [Candle] { Candle.example(metal) }
    var body: some View {
        NavigationStack {
            Form {
                Section("Fictional • 15 Nov 2026 at 17:00 UTC") {
                    Text(Display.cad(value.totalCAD)).font(.largeTitle.monospacedDigit())
                    Text(QuoteCard.text(Sample.quote, at: Sample.time))
                    Text("Half-ounce pieces · resets on exit")
                    ForEach($lots) { $lot in
                        Stepper("\(lot.name) × \(lot.quantity)", value: $lot.quantity, in: 1...100)
                    }
                    Button("Add a silver piece") { lots.append(Sample.lot(.silver, count: 1)) }
                    Button("Reset example") { lots = [Sample.lot()] }
                }
                Section("Portfolio scenario") {
                    Slider(value: $shock, in: -0.5...0.5, step: 0.05)
                        .accessibilityLabel("Silver price change")
                    Text("Silver change \(shock.formatted(.percent))")
                    if let result = DecisionMonitor.scenario(holdings: lots, pricesCAD: [.gold: 3000, .silver: 32], moves: [.silver: shock]) {
                        Text("Projected \(Display.cad(result.projected))")
                    }
                }
                Section("Independent sync exercise · in memory") {
                    Button("Edit local · \(draft.local.holdings[0].quantity)") { draft.changeLocal() }
                    Button("Edit remote · \(draft.remoteCount)") { draft.changeRemote() }
                    Button("Preview pull") { draft.preview() }
                    Button("Confirm pull") { draft.confirm() }
                    Text(draft.message)
                }
                Section("Hourly range of synthetic samples") {
                    Picker("Metal", selection: $metal) {
                        Text("Gold").tag(Metal.gold)
                        Text("Silver").tag(Metal.silver)
                    }.pickerStyle(.segmented)
                    Chart(candles) { c in
                        RuleMark(x: .value("Hour", c.start), yStart: .value("Low", c.low), yEnd: .value("High", c.high))
                        BarMark(x: .value("Hour", c.start), yStart: .value("Open", c.open), yEnd: .value("Close", c.close), width: .fixed(14))
                            .foregroundStyle(c.close >= c.open ? Color.teal : Color.orange)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .chartXSelection(value: $selection).frame(height: 200)
                    if let c = candles.min(by: { abs($0.start.timeIntervalSince(selection ?? Sample.time)) < abs($1.start.timeIntervalSince(selection ?? Sample.time)) }) {
                        Text("\(c.start.ISO8601Format()) · close \(Display.cad(c.close))")
                    }
                }
            }.formStyle(.grouped).navigationTitle("Bullion Ledger")
        }
    }
}
