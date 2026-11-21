import AppIntents
import DaywellCore
import SwiftUI
import WidgetKit

struct DaywellWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: DaywellWidgetSnapshot
}

struct DaywellTimelineProvider: TimelineProvider {
    @MainActor
    private func fetchSnapshot(for date: Date) -> DaywellWidgetSnapshot {
        let loader = DaywellWidgetDataLoader()
        return loader.loadSnapshot(now: date)
    }

    func placeholder(in context: Context) -> DaywellWidgetEntry {
        DaywellWidgetEntry(
            date: Date(),
            snapshot: DaywellWidgetSnapshot(
                date: Date(),
                storeAvailable: true,
                energy: 3,
                energyLabel: "Some",
                priorities: [
                    WidgetTaskItem(id: UUID(), title: "Sample task", priority: .essential, isCompleted: false)
                ],
                widgetRedactionEnabled: true
            )
        )
    }

    func getSnapshot(
        in context: Context,
        completion: @escaping @Sendable (DaywellWidgetEntry) -> Void
    ) {
        Task { @MainActor in
            let date = Date()
            let snapshot = fetchSnapshot(for: date)
            completion(DaywellWidgetEntry(date: date, snapshot: snapshot))
        }
    }

    func getTimeline(
        in context: Context,
        completion: @escaping @Sendable (Timeline<DaywellWidgetEntry>) -> Void
    ) {
        Task { @MainActor in
            let date = Date()
            let snapshot = fetchSnapshot(for: date)
            let entry = DaywellWidgetEntry(date: date, snapshot: snapshot)

            let calendar = Calendar.current
            let nextMidnight = calendar.nextDate(
                after: date,
                matching: DateComponents(hour: 0, minute: 0),
                matchingPolicy: .nextTime
            ) ?? date.addingTimeInterval(3600)

            let timeline = Timeline(entries: [entry], policy: .after(nextMidnight))
            completion(timeline)
        }
    }
}

private extension TaskPriority {
    var style: DWPriorityStyle {
        switch self {
        case .essential: .essential
        case .optional: .optional
        case .canWait: .canWait
        }
    }
}

// MARK: - Views

struct WidgetStoreUnavailableView: View {
    let message: String

    var body: some View {
        VStack(spacing: DWSpacing.xs) {
            Image(systemName: "leaf")
                .font(.system(size: 24))
                .foregroundStyle(Color.dwSageDeep)
            Text("Daywell")
                .font(.dwHeadline)
                .foregroundStyle(Color.dwInk)
            Text(message)
                .font(.dwCaption)
                .foregroundStyle(Color.dwInkSoft)
                .multilineTextAlignment(.center)
        }
        .padding(DWSpacing.xs)
    }
}

struct SmallEnergyWidgetView: View {
    let snapshot: DaywellWidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: DWSpacing.xs) {
            HStack {
                Text("Daywell")
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwInkSoft)
                Spacer()
                Image(systemName: "bolt.heart")
                    .font(.caption)
                    .foregroundStyle(Color.dwSageDeep)
            }

            Spacer()

            if let energy = snapshot.energy {
                Text("\(energy)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.dwInk)

                if let label = snapshot.energyLabel {
                    Text(label)
                        .font(.dwHeadline)
                        .foregroundStyle(Color.dwSageDeep)
                }
                Text("Today's energy")
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwInkSoft)
            } else {
                Text("Check in")
                    .font(.dwTitle)
                    .foregroundStyle(Color.dwInk)
                Text("How much room do you have today?")
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwInkSoft)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(DWSpacing.xs)
        .privacySensitive(snapshot.widgetRedactionEnabled)
        .widgetURL(DaywellRoute.energy.url)
    }
}

struct MediumEnergyAndTasksWidgetView: View {
    let snapshot: DaywellWidgetSnapshot

    var body: some View {
        HStack(spacing: DWSpacing.md) {
            // Energy card on left
            VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                HStack(spacing: DWSpacing.xxs) {
                    Image(systemName: "bolt.heart")
                        .foregroundStyle(Color.dwSageDeep)
                        .font(.caption)
                    Text("Energy")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)
                }

                Spacer()

                if let energy = snapshot.energy {
                    Text("\(energy)")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.dwInk)
                    if let label = snapshot.energyLabel {
                        Text(label)
                            .font(.dwHeadline)
                            .foregroundStyle(Color.dwSageDeep)
                    }
                } else {
                    Text("Unset")
                        .font(.dwHeadline)
                        .foregroundStyle(Color.dwInk)
                    Text("Check in")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)
                }

                Spacer()
            }
            .frame(width: 80, alignment: .leading)
            .privacySensitive(snapshot.widgetRedactionEnabled)

            Divider()

            // Priorities on right
            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                Text("Today's Priorities")
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwInkSoft)

                if snapshot.priorities.isEmpty {
                    Spacer()
                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text("Nothing planned.")
                            .font(.dwHeadline)
                            .foregroundStyle(Color.dwInk)
                        Text("That's allowed.")
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                    }
                    Spacer()
                } else {
                    VStack(alignment: .leading, spacing: DWSpacing.xs) {
                        ForEach(snapshot.priorities) { item in
                            HStack(spacing: DWSpacing.xs) {
                                Button(intent: CompleteTaskIntent(taskId: item.id)) {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.isCompleted ? Color.dwSageDeep : Color.dwInkSoft)
                                        .font(.system(size: 16))
                                }
                                .buttonStyle(.plain)

                                Text(item.title)
                                    .font(.dwBody)
                                    .foregroundStyle(Color.dwInk)
                                    .lineLimit(1)
                                    .privacySensitive(snapshot.widgetRedactionEnabled)

                                Spacer()

                                PriorityBadge(priority: item.priority.style)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(DWSpacing.xs)
    }
}

struct CircularEnergyAccessoryView: View {
    let snapshot: DaywellWidgetSnapshot

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: "bolt.heart")
                    .font(.system(size: 11))
                if let energy = snapshot.energy {
                    Text("\(energy)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                } else {
                    Text("—")
                        .font(.system(size: 16, weight: .medium))
                }
            }
        }
        .privacySensitive(snapshot.widgetRedactionEnabled)
    }
}

struct RectangularPriorityAccessoryView: View {
    let snapshot: DaywellWidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: "leaf")
                    .font(.system(size: 10))
                Text(snapshot.energy.map { "Energy \($0)" } ?? "Daywell")
                    .font(.caption2)
                    .fontWeight(.semibold)
            }
            if let next = snapshot.nextPriorityTitle {
                Text(next)
                    .font(.caption)
                    .lineLimit(2)
            } else {
                Text("Nothing planned.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .privacySensitive(snapshot.widgetRedactionEnabled)
    }
}

struct InlineAccessoryView: View {
    let snapshot: DaywellWidgetSnapshot

    var body: some View {
        if let energy = snapshot.energy {
            Text("Energy: \(energy) · \(snapshot.nextPriorityTitle ?? "No tasks")")
                .privacySensitive(snapshot.widgetRedactionEnabled)
        } else {
            Text(snapshot.nextPriorityTitle ?? "Daywell")
                .privacySensitive(snapshot.widgetRedactionEnabled)
        }
    }
}

struct DaywellWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: DaywellWidgetEntry

    var body: some View {
        Group {
            if !entry.snapshot.storeAvailable {
                WidgetStoreUnavailableView(message: entry.snapshot.fallbackMessage ?? "Open Daywell to see your day.")
            } else {
                switch family {
                case .systemSmall:
                    SmallEnergyWidgetView(snapshot: entry.snapshot)
                case .systemMedium:
                    MediumEnergyAndTasksWidgetView(snapshot: entry.snapshot)
                case .accessoryCircular:
                    CircularEnergyAccessoryView(snapshot: entry.snapshot)
                case .accessoryRectangular:
                    RectangularPriorityAccessoryView(snapshot: entry.snapshot)
                case .accessoryInline:
                    InlineAccessoryView(snapshot: entry.snapshot)
                default:
                    SmallEnergyWidgetView(snapshot: entry.snapshot)
                }
            }
        }
        .containerBackground(Color.dwCanvas, for: .widget)
    }
}

// MARK: - Widgets

struct DaywellMainWidget: Widget {
    let kind: String = "app.daywell.DaywellWidgets.MainWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DaywellTimelineProvider()) { entry in
            DaywellWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Daywell")
        .description("Track today's energy and priority tasks.")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline
        ])
    }
}

// MARK: - Control Center Control (iOS 18+)

struct DaywellEnergyControl: ControlWidget {
    static let kind: String = "app.daywell.DaywellWidgets.EnergyControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind) {
            ControlWidgetButton(action: OpenEnergyCheckInIntent()) {
                Label("Daywell Energy", systemImage: "sun.max")
            }
        }
        .displayName("Daywell Energy")
        .description("Open Daywell to check in with today's energy.")
    }
}

// MARK: - Widget Bundle

@main
struct DaywellWidgetsBundle: WidgetBundle {
    var body: some Widget {
        DaywellMainWidget()
        DaywellEnergyControl()
    }
}
