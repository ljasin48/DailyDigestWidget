import WidgetKit
import SwiftUI

@main
struct DailyDigestWidgetBundle: WidgetBundle {
    var body: some Widget {
        DailyDigestHomeWidget()
    }
}

struct DailyDigestHomeWidget: Widget {
    let kind = "DailyDigestHomeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DigestTimelineProvider()) { entry in
            DigestWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    DigestTheme.widgetBackground
                }
        }
        .configurationDisplayName("Daily Digest")
        .description("Weather, calendar, news, markets, and crypto at a glance.")
        .supportedFamilies(supportedFamilies)
    }

    private var supportedFamilies: [WidgetFamily] {
        if #available(iOS 27.0, *) {
            return [.systemLarge, .systemExtraLargePortrait]
        }
        return [.systemLarge]
    }
}

struct DigestEntry: TimelineEntry {
    let date: Date
    let snapshot: DigestSnapshot
}

struct DigestTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> DigestEntry {
        DigestEntry(date: Date(), snapshot: SampleDigest.snapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (DigestEntry) -> Void) {
        if context.isPreview {
            completion(DigestEntry(date: Date(), snapshot: SampleDigest.snapshot()))
            return
        }
        completion(DigestEntry(date: Date(), snapshot: DigestStore.load() ?? SampleDigest.snapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DigestEntry>) -> Void) {
        Task {
            let snapshot = await DigestFetcher.shared.refresh()
            let entry = DigestEntry(date: Date(), snapshot: snapshot)
            let next = Calendar.current.date(byAdding: .minute, value: 20, to: Date()) ?? Date().addingTimeInterval(1200)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }
}

struct DigestWidgetEntryView: View {
    var entry: DigestEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        DigestDashboardView(snapshot: entry.snapshot, compact: isCompact)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var isCompact: Bool {
        if #available(iOS 27.0, *) {
            return family != .systemExtraLargePortrait
        }
        return true
    }
}
