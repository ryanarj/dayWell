import Foundation
import SwiftData

public struct WidgetTaskItem: Equatable, Sendable, Identifiable {
    public let id: UUID
    public let title: String
    public let priority: TaskPriority
    public let isCompleted: Bool

    public init(id: UUID, title: String, priority: TaskPriority, isCompleted: Bool) {
        self.id = id
        self.title = title
        self.priority = priority
        self.isCompleted = isCompleted
    }
}

public struct DaywellWidgetSnapshot: Equatable, Sendable {
    public let date: Date
    public let storeAvailable: Bool
    public let fallbackMessage: String?
    public let energy: Int?
    public let energyLabel: String?
    public let priorities: [WidgetTaskItem]
    public let widgetRedactionEnabled: Bool

    public var nextPriorityTitle: String? {
        priorities.first?.title
    }

    public init(
        date: Date,
        storeAvailable: Bool,
        fallbackMessage: String? = nil,
        energy: Int? = nil,
        energyLabel: String? = nil,
        priorities: [WidgetTaskItem] = [],
        widgetRedactionEnabled: Bool = true
    ) {
        self.date = date
        self.storeAvailable = storeAvailable
        self.fallbackMessage = fallbackMessage
        self.energy = energy
        self.energyLabel = energyLabel
        self.priorities = priorities
        self.widgetRedactionEnabled = widgetRedactionEnabled
    }

    public static let fallback = DaywellWidgetSnapshot(
        date: Date(),
        storeAvailable: false,
        fallbackMessage: "Open Daywell to see your day.",
        energy: nil,
        energyLabel: nil,
        priorities: [],
        widgetRedactionEnabled: true
    )
}

@MainActor
public final class DaywellWidgetDataLoader: Sendable {
    private let environment: DaywellStoreEnvironment
    private let contextProvider: (@MainActor () throws -> ModelContext)?
    private let isAppGroupAvailable: (@Sendable () -> Bool)?
    private let calendar: Calendar

    public init(
        environment: DaywellStoreEnvironment = .live,
        contextProvider: (@MainActor () throws -> ModelContext)? = nil,
        isAppGroupAvailable: (@Sendable () -> Bool)? = nil,
        calendar: Calendar = .current
    ) {
        self.environment = environment
        self.contextProvider = contextProvider
        self.isAppGroupAvailable = isAppGroupAvailable
        self.calendar = calendar
    }

    public func loadSnapshot(now: Date = Date()) -> DaywellWidgetSnapshot {
        let appGroupOK = isAppGroupAvailable?() ?? (environment.appGroupURL() != nil)
        guard appGroupOK else {
            return DaywellWidgetSnapshot(
                date: now,
                storeAvailable: false,
                fallbackMessage: "Open Daywell to see your day.",
                energy: nil,
                energyLabel: nil,
                priorities: [],
                widgetRedactionEnabled: true
            )
        }

        do {
            let context: ModelContext
            if let customContext = try contextProvider?() {
                context = customContext
            } else {
                let state = DaywellStore.openWithRecovery(inMemory: false, environment: environment)
                guard case .ready(let container) = state else {
                    return DaywellWidgetSnapshot(
                        date: now,
                        storeAvailable: false,
                        fallbackMessage: "Open Daywell to see your day."
                    )
                }
                context = container.mainContext
            }

            let today = LocalDay.today(calendar: calendar, now: now)
            let energyRepo = SwiftDataEnergyRepository(context: context)
            let taskRepo = SwiftDataTaskRepository(context: context)
            let settingsRepo = SwiftDataSettingsRepository(context: context)

            let energyEntry = try energyRepo.entry(for: today)
            let energyLevel = energyEntry?.level
            let energyLabel = energyLevel.flatMap { EnergyLevelCopy.descriptor(for: $0)?.label }

            let tasks = try taskRepo.fetchAll()
            let todayTasks = tasks.filter { $0.scheduledDay == today && !$0.isCompleted }
            let sortedTasks = todayTasks.sorted { lhs, rhs in
                if lhs.priority.sortRank != rhs.priority.sortRank {
                    return lhs.priority.sortRank < rhs.priority.sortRank
                }
                return lhs.createdAt < rhs.createdAt
            }
            let top3 = sortedTasks.prefix(3).map {
                WidgetTaskItem(
                    id: $0.id,
                    title: $0.title,
                    priority: $0.priority,
                    isCompleted: $0.isCompleted
                )
            }

            let settings = try settingsRepo.settings()

            return DaywellWidgetSnapshot(
                date: now,
                storeAvailable: true,
                fallbackMessage: nil,
                energy: energyLevel,
                energyLabel: energyLabel,
                priorities: Array(top3),
                widgetRedactionEnabled: settings.widgetRedaction
            )
        } catch {
            return DaywellWidgetSnapshot(
                date: now,
                storeAvailable: false,
                fallbackMessage: "Open Daywell to see your day."
            )
        }
    }
}
