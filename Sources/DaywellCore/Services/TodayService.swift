import Foundation

public struct TodayGreeting: Equatable, Sendable {
    public let title: String
    public let subtext: String

    public init(title: String, subtext: String = "Let's make today manageable.") {
        self.title = title
        self.subtext = subtext
    }

    public static func resolve(
        for date: Date,
        calendar: Calendar = .current
    ) -> TodayGreeting {
        let hour = calendar.component(.hour, from: date)
        let title: String
        switch hour {
        case 5..<12:
            title = "Good morning."
        case 12..<17:
            title = "Good afternoon."
        default:
            title = "Good evening."
        }
        return TodayGreeting(title: title, subtext: "Let's make today manageable.")
    }
}

public enum TodayEnergyCardState: Equatable, Sendable {
    case checkInPrompt(title: String)
    case recorded(
        level: Int,
        numeralText: String,
        label: String,
        supportiveLine: String,
        note: String?
    )
}

public struct TodayProgressSummary: Equatable, Sendable {
    public let completedCount: Int
    public let totalCount: Int

    public var summaryText: String {
        "\(completedCount) of \(totalCount) done"
    }

    public var fraction: Double {
        guard totalCount > 0 else { return 0 }
        return min(1.0, max(0.0, Double(completedCount) / Double(totalCount)))
    }

    public var isAllDone: Bool {
        totalCount > 0 && completedCount == totalCount
    }

    public var completionCalmLine: String? {
        isAllDone ? "That's enough for today." : nil
    }

    public init(completedCount: Int, totalCount: Int) {
        self.completedCount = completedCount
        self.totalCount = totalCount
    }
}

public struct BringForwardBannerState: Equatable, Sendable {
    public let count: Int
    public let title: String

    public init(count: Int) {
        self.count = count
        if count == 1 {
            self.title = "Bring 1 unfinished task to today?"
        } else {
            self.title = "Bring \(count) unfinished tasks to today?"
        }
    }
}

public struct TodaySnapshot: Equatable, Sendable {
    public let day: LocalDay
    public let greeting: TodayGreeting
    public let energyCard: TodayEnergyCardState
    public let priorities: PriorityGroupedTasks
    public let completedToday: [TaskItemSnapshot]
    public let progress: TodayProgressSummary
    public let bringForwardBanner: BringForwardBannerState?
    public let isGentleDayActive: Bool
    public let hiddenByGentleDayCount: Int
    public let effortBudgetHint: EffortBudgetHint?
    public let emptyStateTitle: String
    public let emptyStateMessage: String

    public init(
        day: LocalDay,
        greeting: TodayGreeting,
        energyCard: TodayEnergyCardState,
        priorities: PriorityGroupedTasks,
        completedToday: [TaskItemSnapshot],
        progress: TodayProgressSummary,
        bringForwardBanner: BringForwardBannerState?,
        isGentleDayActive: Bool,
        hiddenByGentleDayCount: Int,
        effortBudgetHint: EffortBudgetHint?,
        emptyStateTitle: String = "Nothing planned.",
        emptyStateMessage: String = "That's allowed."
    ) {
        self.day = day
        self.greeting = greeting
        self.energyCard = energyCard
        self.priorities = priorities
        self.completedToday = completedToday
        self.progress = progress
        self.bringForwardBanner = bringForwardBanner
        self.isGentleDayActive = isGentleDayActive
        self.hiddenByGentleDayCount = hiddenByGentleDayCount
        self.effortBudgetHint = effortBudgetHint
        self.emptyStateTitle = emptyStateTitle
        self.emptyStateMessage = emptyStateMessage
    }
}

@MainActor
public final class TodayService {
    private let energyRepository: any EnergyRepositoryProtocol
    private let taskRepository: any TaskRepositoryProtocol
    private let settingsRepository: any SettingsRepositoryProtocol
    private let calendar: Calendar
    private let now: () -> Date

    public init(
        energyRepository: any EnergyRepositoryProtocol,
        taskRepository: any TaskRepositoryProtocol,
        settingsRepository: any SettingsRepositoryProtocol,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.energyRepository = energyRepository
        self.taskRepository = taskRepository
        self.settingsRepository = settingsRepository
        self.calendar = calendar
        self.now = now
    }

    public func snapshot(on explicitDay: LocalDay? = nil) throws -> TodaySnapshot {
        let currentInstant = now()
        let today = explicitDay ?? LocalDay.today(calendar: calendar, now: currentInstant)
        let greeting = TodayGreeting.resolve(for: currentInstant, calendar: calendar)
        let settings = try settingsRepository.settings()

        // Energy card state
        let energyEntry = try energyRepository.entry(for: today)
        let energyCard: TodayEnergyCardState
        if let energyEntry, let descriptor = EnergyLevelCopy.descriptor(for: energyEntry.level) {
            energyCard = .recorded(
                level: energyEntry.level,
                numeralText: "\(energyEntry.level) / 5",
                label: descriptor.label,
                supportiveLine: descriptor.supportiveLine,
                note: energyEntry.note
            )
        } else {
            energyCard = .checkInPrompt(title: "How much room do you have today?")
        }

        // Tasks for today & earlier
        let allTasks = try taskRepository.fetchAll()
        let scheduledToday = allTasks.filter { $0.scheduledDay == today }
        let completedToday = scheduledToday
            .filter(\.isCompleted)
            .sorted { ($0.completedAt ?? $0.updatedAt) > ($1.completedAt ?? $1.updatedAt) }
        let incompleteToday = scheduledToday.filter { !$0.isCompleted }

        // Gentle Day mode is active only when gentleDayFor == today
        let isGentleDayActive = settings.gentleDayFor == today
        let visibleIncomplete: [TaskItemSnapshot]
        let hiddenCount: Int
        if isGentleDayActive {
            visibleIncomplete = incompleteToday.filter { $0.priority == .essential }
            hiddenCount = incompleteToday.count - visibleIncomplete.count
        } else {
            visibleIncomplete = incompleteToday
            hiddenCount = 0
        }

        let displayItems = visibleIncomplete.map {
            TaskDisplayItem(task: $0, isStillOnYourList: false)
        }
        let groupedPriorities = PriorityGroupedTasks.group(displayItems)

        // Progress ring counts visible today tasks + completed today tasks
        let totalTodayCount = completedToday.count + visibleIncomplete.count
        let progress = TodayProgressSummary(
            completedCount: completedToday.count,
            totalCount: totalTodayCount
        )

        // Bring forward banner
        let earlierUnfinished = allTasks.filter { task in
            guard !task.isCompleted, let day = task.scheduledDay else { return false }
            return day < today
        }
        let isDismissedToday = settings.bringForwardDismissedFor == today
        let bringForwardBanner: BringForwardBannerState? =
            (!earlierUnfinished.isEmpty && !isDismissedToday)
            ? BringForwardBannerState(count: earlierUnfinished.count)
            : nil

        // Effort budget hint
        let effortBudgetHint: EffortBudgetHint?
        if settings.effortBudgetHintEnabled, let energyEntry {
            let plannedEffort = visibleIncomplete.reduce(0) { $0 + $1.effort }
            if plannedEffort > 0 {
                let availableRoom = energyEntry.level * 3
                let isOver = plannedEffort > availableRoom
                let message = isOver
                    ? "This looks like a full day — it's okay to move something."
                    : "Your plans fit comfortably within today's room."
                effortBudgetHint = EffortBudgetHint(
                    plannedEffort: plannedEffort,
                    availableRoom: availableRoom,
                    isOverBudget: isOver,
                    message: message
                )
            } else {
                effortBudgetHint = nil
            }
        } else {
            effortBudgetHint = nil
        }

        return TodaySnapshot(
            day: today,
            greeting: greeting,
            energyCard: energyCard,
            priorities: groupedPriorities,
            completedToday: completedToday,
            progress: progress,
            bringForwardBanner: bringForwardBanner,
            isGentleDayActive: isGentleDayActive,
            hiddenByGentleDayCount: hiddenCount,
            effortBudgetHint: effortBudgetHint
        )
    }

    @discardableResult
    public func quickAddTask(
        title: String,
        priority: TaskPriority = .optional,
        on explicitDay: LocalDay? = nil
    ) throws -> TaskItemSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateTaskTitle(title)
        let currentInstant = now()
        let today = explicitDay ?? LocalDay.today(calendar: calendar, now: currentInstant)
        return try taskRepository.create(
            title: normalizedTitle,
            notes: nil,
            priority: priority,
            effort: 2,
            scheduledDay: today,
            now: currentInstant
        )
    }

    @discardableResult
    public func bringUnfinishedTasksForward(to explicitDay: LocalDay? = nil) throws -> Int {
        let currentInstant = now()
        let today = explicitDay ?? LocalDay.today(calendar: calendar, now: currentInstant)
        let allTasks = try taskRepository.fetchAll()
        let earlierUnfinishedIDs = allTasks.compactMap { task -> UUID? in
            guard !task.isCompleted, let day = task.scheduledDay, day < today else {
                return nil
            }
            return task.id
        }
        return try taskRepository.rescheduleMany(
            ids: earlierUnfinishedIDs,
            to: today,
            updatedAt: currentInstant
        )
    }

    public func dismissBringForward(on explicitDay: LocalDay? = nil) throws {
        let today = explicitDay ?? LocalDay.today(calendar: calendar, now: now())
        _ = try settingsRepository.update { settings in
            settings.bringForwardDismissedFor = today
        }
    }

    public func setGentleDay(_ enabled: Bool, on explicitDay: LocalDay? = nil) throws {
        let today = explicitDay ?? LocalDay.today(calendar: calendar, now: now())
        _ = try settingsRepository.update { settings in
            settings.gentleDayFor = enabled ? today : nil
        }
    }
}
