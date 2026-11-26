import Foundation

extension TaskPriority {
    public var sortRank: Int {
        switch self {
        case .essential: 0
        case .optional: 1
        case .canWait: 2
        }
    }
}

public struct TaskDisplayItem: Equatable, Sendable, Identifiable {
    public var id: UUID { task.id }
    public let task: TaskItemSnapshot
    public let isStillOnYourList: Bool

    public var statusBadgeText: String? {
        isStillOnYourList ? "Still on your list" : nil
    }

    public init(task: TaskItemSnapshot, isStillOnYourList: Bool) {
        self.task = task
        self.isStillOnYourList = isStillOnYourList
    }
}

public struct PriorityGroupedTasks: Equatable, Sendable {
    public let essential: [TaskDisplayItem]
    public let optional: [TaskDisplayItem]
    public let canWait: [TaskDisplayItem]

    public var allTasks: [TaskDisplayItem] {
        essential + optional + canWait
    }

    public var isEmpty: Bool {
        essential.isEmpty && optional.isEmpty && canWait.isEmpty
    }

    public init(
        essential: [TaskDisplayItem] = [],
        optional: [TaskDisplayItem] = [],
        canWait: [TaskDisplayItem] = []
    ) {
        self.essential = essential
        self.optional = optional
        self.canWait = canWait
    }

    public static func group(_ items: [TaskDisplayItem]) -> PriorityGroupedTasks {
        let sorted = items.sorted { lhs, rhs in
            if lhs.task.priority.sortRank != rhs.task.priority.sortRank {
                return lhs.task.priority.sortRank < rhs.task.priority.sortRank
            }
            return lhs.task.createdAt < rhs.task.createdAt
        }
        return PriorityGroupedTasks(
            essential: sorted.filter { $0.task.priority == .essential },
            optional: sorted.filter { $0.task.priority == .optional },
            canWait: sorted.filter { $0.task.priority == .canWait }
        )
    }
}

public struct TaskScreenSections: Equatable, Sendable {
    public let today: PriorityGroupedTasks
    public let upcoming: PriorityGroupedTasks
    public let someday: PriorityGroupedTasks
    public let done: [TaskItemSnapshot]

    public init(
        today: PriorityGroupedTasks,
        upcoming: PriorityGroupedTasks,
        someday: PriorityGroupedTasks,
        done: [TaskItemSnapshot]
    ) {
        self.today = today
        self.upcoming = upcoming
        self.someday = someday
        self.done = done
    }
}

public struct EffortBudgetHint: Equatable, Sendable {
    public let plannedEffort: Int
    public let availableRoom: Int
    public let isOverBudget: Bool
    public let message: String
    public let actionTitle: String?

    public init(
        plannedEffort: Int,
        availableRoom: Int,
        isOverBudget: Bool,
        message: String,
        actionTitle: String? = nil
    ) {
        self.plannedEffort = plannedEffort
        self.availableRoom = availableRoom
        self.isOverBudget = isOverBudget
        self.message = message
        self.actionTitle = actionTitle
    }

    public static func compute(plannedEffort: Int, energyLevel: Int) -> EffortBudgetHint? {
        guard plannedEffort > 0 else { return nil }
        let availableRoom = energyLevel * 3
        let isOver = plannedEffort > availableRoom
        let message = isOver
            ? "This looks like a full day — it's okay to move something."
            : "Your plans fit comfortably within today's room."
        let actionTitle = isOver ? "Turn on Gentle Day" : nil
        return EffortBudgetHint(
            plannedEffort: plannedEffort,
            availableRoom: availableRoom,
            isOverBudget: isOver,
            message: message,
            actionTitle: actionTitle
        )
    }
}

@MainActor
public final class TaskService {
    public static let deleteConfirmationMessage = "Remove this task? You can't undo this."

    private let taskRepository: any TaskRepositoryProtocol
    private let energyRepository: any EnergyRepositoryProtocol
    private let settingsRepository: any SettingsRepositoryProtocol
    private let reminderService: ReminderService?
    private let spotlightService: SpotlightIndexingService?
    private let calendar: Calendar
    private let now: () -> Date

    public init(
        taskRepository: any TaskRepositoryProtocol,
        energyRepository: any EnergyRepositoryProtocol,
        settingsRepository: any SettingsRepositoryProtocol,
        reminderService: ReminderService? = nil,
        spotlightService: SpotlightIndexingService? = nil,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.taskRepository = taskRepository
        self.energyRepository = energyRepository
        self.settingsRepository = settingsRepository
        self.reminderService = reminderService
        self.spotlightService = spotlightService
        self.calendar = calendar
        self.now = now
    }

    public func createTask(
        title: String,
        notes: String? = nil,
        priority: TaskPriority = .optional,
        effort: Int = 2,
        scheduledDay: LocalDay?,
        reminderAt: Date? = nil
    ) throws -> TaskItemSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateTaskTitle(title)
        let normalizedNotes = DaywellValidator.normalizeTaskNotes(notes)
        try DaywellValidator.validateTaskEffort(effort)
        let created = try taskRepository.create(
            title: normalizedTitle,
            notes: normalizedNotes,
            priority: priority,
            effort: effort,
            scheduledDay: scheduledDay,
            reminderAt: reminderAt,
            routineID: nil,
            now: now()
        )
        try reminderService?.syncTaskReminder(for: created)
        return created
    }

    public func updateTask(
        id: UUID,
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        reminderAt: Date? = nil
    ) throws -> TaskItemSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateTaskTitle(title)
        let normalizedNotes = DaywellValidator.normalizeTaskNotes(notes)
        try DaywellValidator.validateTaskEffort(effort)
        let updated = try taskRepository.update(
            id: id,
            title: normalizedTitle,
            notes: normalizedNotes,
            priority: priority,
            effort: effort,
            scheduledDay: scheduledDay,
            reminderAt: reminderAt,
            updatedAt: now()
        )
        try reminderService?.syncTaskReminder(for: updated)
        return updated
    }

    public func reschedule(
        id: UUID,
        to day: LocalDay?
    ) throws -> TaskItemSnapshot {
        try taskRepository.reschedule(id: id, to: day, updatedAt: now())
    }

    public func moveToTomorrow(
        id: UUID,
        today: LocalDay? = nil
    ) throws -> TaskItemSnapshot {
        let anchor = today ?? LocalDay.today(calendar: calendar, now: now())
        let tomorrow = anchor.adding(days: 1, calendar: calendar)
        return try taskRepository.reschedule(id: id, to: tomorrow, updatedAt: now())
    }

    public func setCompleted(
        id: UUID,
        isCompleted: Bool
    ) throws -> TaskItemSnapshot {
        let currentInstant = now()
        let updated = try taskRepository.setCompleted(
            id: id,
            isCompleted: isCompleted,
            completedAt: isCompleted ? currentInstant : nil,
            updatedAt: currentInstant
        )
        try reminderService?.syncTaskReminder(for: updated)
        return updated
    }

    public func deleteTask(id: UUID) throws {
        reminderService?.cancelTaskReminder(taskID: id)
        try? spotlightService?.removeTask(id: id)
        try taskRepository.delete(id: id)
    }

    public func taskScreenSections(today: LocalDay? = nil) throws -> TaskScreenSections {
        let anchor = today ?? LocalDay.today(calendar: calendar, now: now())
        let all = try taskRepository.fetchAll()

        var todayItems: [TaskDisplayItem] = []
        var upcomingItems: [TaskDisplayItem] = []
        var somedayItems: [TaskDisplayItem] = []
        var doneItems: [TaskItemSnapshot] = []

        for task in all {
            if task.isCompleted {
                doneItems.append(task)
                continue
            }
            guard let scheduledDay = task.scheduledDay else {
                somedayItems.append(TaskDisplayItem(task: task, isStillOnYourList: false))
                continue
            }
            if scheduledDay < anchor {
                todayItems.append(TaskDisplayItem(task: task, isStillOnYourList: true))
            } else if scheduledDay == anchor {
                todayItems.append(TaskDisplayItem(task: task, isStillOnYourList: false))
            } else {
                upcomingItems.append(TaskDisplayItem(task: task, isStillOnYourList: false))
            }
        }

        doneItems.sort { ($0.completedAt ?? $0.updatedAt) > ($1.completedAt ?? $1.updatedAt) }

        return TaskScreenSections(
            today: .group(todayItems),
            upcoming: .group(upcomingItems),
            someday: .group(somedayItems),
            done: doneItems
        )
    }

    public func effortBudgetHint(today: LocalDay? = nil) throws -> EffortBudgetHint? {
        let settings = try settingsRepository.settings()
        guard settings.effortBudgetHintEnabled else { return nil }

        let anchor = today ?? LocalDay.today(calendar: calendar, now: now())
        guard let energyEntry = try energyRepository.entry(for: anchor) else {
            return nil
        }

        let scheduledToday = try taskRepository.fetch(scheduledOn: anchor)
        let todayIncompleteEffort = scheduledToday
            .filter { !$0.isCompleted }
            .reduce(0) { $0 + $1.effort }

        return EffortBudgetHint.compute(
            plannedEffort: todayIncompleteEffort,
            energyLevel: energyEntry.level
        )
    }

    public func isEffortBudgetHintEnabled() throws -> Bool {
        try settingsRepository.settings().effortBudgetHintEnabled
    }

    public func setEffortBudgetHintEnabled(_ enabled: Bool) throws {
        _ = try settingsRepository.update { settings in
            settings.effortBudgetHintEnabled = enabled
        }
    }
}
