import SwiftUI
import WidgetKit
import BullionCore

struct Reading: TimelineEntry {
    let date: Date
    let label: String
}
struct SampleProvider: TimelineProvider {
    func placeholder(in context: Context) -> Reading { Reading(date: .now, label: "Sample") }
    func getSnapshot(in context: Context, completion: @escaping (Reading) -> Void) {
        completion(Reading(date: .now, label: QuoteCard.text(Sample.quote, at: Sample.time)))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Reading>) -> Void) {
        getSnapshot(in: context) { item in
            completion(Timeline(entries: [item], policy: .after(item.date.addingTimeInterval(1800))))
        }
    }
}
@main struct ExampleWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ExampleRatio", provider: SampleProvider()) { entry in
            VStack(alignment: .leading) {
                Text("Fictional").font(.caption)
                Text(entry.label).bold()
                Text("15 Nov 2026 · 17:00 UTC").font(.caption2)
            }.containerBackground(.fill.tertiary, for: .widget)
        }.configurationDisplayName("Example ratio")
    }
}
