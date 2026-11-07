import DaywellCore
import SwiftUI
import WidgetKit

struct DaywellPlaceholderEntry: TimelineEntry {
    let date: Date
}

struct DaywellPlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> DaywellPlaceholderEntry {
        DaywellPlaceholderEntry(date: Date())
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping @Sendable (DaywellPlaceholderEntry) -> Void
    ) {
        completion(DaywellPlaceholderEntry(date: Date()))
    }

    func getTimeline(
        in context: Context,
        completion: @escaping @Sendable (Timeline<DaywellPlaceholderEntry>) -> Void
    ) {
        let entry = DaywellPlaceholderEntry(date: Date())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct DaywellPlaceholderWidgetView: View {
    var entry: DaywellPlaceholderEntry

    var body: some View {
        VStack(alignment: .leading, spacing: DWSpacing.xs) {
            Text("Daywell")
                .font(.dwTitle)
                .foregroundStyle(Color.dwInk)
            Text("Make today a little easier.")
                .font(.dwCaption)
                .foregroundStyle(Color.dwInkSoft)
        }
        .containerBackground(Color.dwCanvas, for: .widget)
    }
}

struct DaywellPlaceholderWidget: Widget {
    let kind: String = "DaywellPlaceholderWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DaywellPlaceholderProvider()) { entry in
            DaywellPlaceholderWidgetView(entry: entry)
        }
        .configurationDisplayName("Daywell")
        .description("Make today a little easier.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct DaywellWidgetsBundle: WidgetBundle {
    var body: some Widget {
        DaywellPlaceholderWidget()
    }
}
