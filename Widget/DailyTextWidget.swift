import AppIntents
import SwiftUI
import WidgetKit

struct RefreshDailyText: AppIntent {
    static var title: LocalizedStringResource = "Refresh Daily Text"
    static var isDiscoverable: Bool = false

    func perform() async throws -> some IntentResult {
        _ = try? await ReadingStore.shared.reading(for: ReadingDay(), refresh: true)
        WidgetCenter.shared.reloadTimelines(ofKind: DailyTextWidget.kind)
        return .result()
    }
}

struct DailyEntry: TimelineEntry {
    var date: Date
    var reading: DailyReading?
    var isSample = false
}

struct DailyProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyEntry { DailyEntry(date: .now, isSample: true) }

    func getSnapshot(in context: Context, completion: @escaping (DailyEntry) -> Void) {
        Task {
            let cached = await ReadingStore.shared.cached()
            completion(DailyEntry(date: .now, reading: cached, isSample: cached == nil))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyEntry>) -> Void) {
        Task {
            let now = Date()
            let day = ReadingDay(now)
            let reading: DailyReading?
            do { reading = try await ReadingStore.shared.reading(for: day) }
            catch { reading = await ReadingStore.shared.cached() }
            let midnight = Calendar.current.dateInterval(of: .day, for: now)!.end
            let next = reading?.day == day ? midnight : min(midnight, now.addingTimeInterval(900))
            completion(Timeline(entries: [DailyEntry(date: now, reading: reading)], policy: .after(next)))
        }
    }
}

struct DailyWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DailyEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label("Daily text", systemImage: "book.fill")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button(intent: RefreshDailyText()) {
                    Image(systemName: "arrow.clockwise")
                        .font(.body.weight(.medium))
                        .frame(width: 25, height: 25)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Refresh daily text")
            }
            .foregroundStyle(.purple)
            Text(entry.reading?.day.heading ?? ReadingDay(entry.date).heading)
                .font(.headline).lineLimit(1).minimumScaleFactor(0.72)
            if let reading = entry.reading {
                Text(reading.scripture)
                    .font(.system(family == .systemSmall ? .caption : .body, design: .serif))
                    .minimumScaleFactor(0.82)
                if family == .systemLarge {
                    Divider()
                    Text(reading.commentary).font(.subheadline)
                }
            } else if entry.isSample {
                Text("Today’s scripture and reference").font(.system(.body, design: .serif))
            } else {
                Text("Connect to the internet and refresh.").font(.caption)
            }
            Spacer(minLength: 0)
            if family != .systemSmall {
                Text("wol.jw.org").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) {
            LinearGradient(colors: [Color.purple.opacity(0.09), Color.orange.opacity(0.06)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }
}

@main
struct DailyTextWidget: Widget {
    nonisolated static let kind = "DailyText"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: DailyProvider()) { entry in
            DailyWidgetView(entry: entry)
        }
        .configurationDisplayName("Daily Text")
        .description("Keep the day’s scripture and reference on your desktop.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
