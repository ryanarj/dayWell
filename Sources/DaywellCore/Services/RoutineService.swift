import Foundation

@MainActor
public final class RoutineService {
    nonisolated public static let skipConfirmationCopy = "Skipped for today. It'll return on its next scheduled day."
    nonisolated public static let deleteConfirmationMessage = "Remove this routine? You can't undo this."

    private let routineRepository: any RoutineRepositoryProtocol
    private let taskRepository: any TaskRepositoryProtocol
    private let reminderService: ReminderService?
    private let spotlightService: SpotlightIndexingService?
    private let calendar: Calendar
    private let now: () -> Date

    public init(
        routineRepository: any RoutineRepositoryProtocol,
        taskRepository: any TaskRepositoryProtocol,
        reminderService: ReminderService? = nil,
        spotlightService: SpotlightIndexingService? = nil,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.routineRepository = routineRepository
        self.taskRepository = taskRepository
        self.reminderService = reminderService
        self.spotlightService = spotlightService
        self.calendar = calendar
        self.now = now
    }

    public func allRoutines() throws -> [RoutineSnapshot] {
        try routineRepository.fetchAll()
    }

    public func createRoutine(
        title: String,
        priority: TaskPriority = .optional,
        effort: Int = 2,
        weekdays: Set<RoutineWeekday>
    ) throws -> RoutineSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateRoutineTitle(title)
        try DaywellValidator.validateTaskEffort(effort)
        try DaywellValidator.validateRoutineWeekdays(weekdays)
        return try routineRepository.create(
            title: normalizedTitle,
            priority: priority,
            effort: effort,
            weekdays: weekdays,
            now: now()
        )
    }

    public func updateRoutine(
        id: UUID,
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>,
        isActive: Bool = true
    ) throws -> RoutineSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateRoutineTitle(title)
        try DaywellValidator.validateTaskEffort(effort)
        try DaywellValidator.validateRoutineWeekdays(weekdays)
        return try routineRepository.update(
            id: id,
            title: normalizedTitle,
            priority: priority,
            effort: effort,
            weekdays: weekdays,
            isActive: isActive,
            updatedAt: now()
        )
    }

    public func deleteRoutine(id: UUID) throws {
        try routineRepository.delete(id: id)
    }

    @discardableResult
    public func ensureInstances(for explicitDay: LocalDay? = nil) throws -> [TaskItemSnapshot] {
        let currentInstant = now()
        let targetDay = explicitDay ?? LocalDay.today(calendar: calendar, now: currentInstant)
        let weekday = RoutineWeekday.from(day: targetDay, calendar: calendar)

        let activeRoutines = try routineRepository.fetchAll().filter { routine in
            routine.isActive
                && routine.weekdays.contains(weekday)
                && !routine.skippedDays.contains(targetDay)
        }
        guard !activeRoutines.isEmpty else { return [] }

        let existingOnDay = try taskRepository.fetch(scheduledOn: targetDay)
        let existingRoutineIDs = Set(existingOnDay.compactMap(\.routineID))

        var createdInstances: [TaskItemSnapshot] = []
        for routine in activeRoutines where !existingRoutineIDs.contains(routine.id) {
            let instance = try taskRepository.create(
                title: routine.title,
                notes: nil,
                priority: routine.priority,
                effort: routine.effort,
                scheduledDay: targetDay,
                reminderAt: nil,
                routineID: routine.id,
                now: currentInstant
            )
            createdInstances.append(instance)
        }
        return createdInstances
    }

    public func skipInstance(
        taskID: UUID,
        on explicitDay: LocalDay? = nil
    ) throws {
        guard let task = try taskRepository.fetch(id: taskID) else {
            throw DaywellValidationError.taskNotFound(taskID)
        }
        let targetDay = explicitDay ?? task.scheduledDay ?? LocalDay.today(calendar: calendar, now: now())
        if let routineID = task.routineID {
            _ = try routineRepository.recordSkippedDay(
                targetDay,
                for: routineID,
                updatedAt: now()
            )
        }
        reminderService?.cancelTaskReminder(taskID: taskID)
        try? spotlightService?.removeTask(id: taskID)
        try taskRepository.delete(id: taskID)
    }

    /// Undoes a skipped routine instance on a given day (DW-EASE-003).
    /// Removes the skipped day record from the routine and re-creates the task instance.
    @discardableResult
    public func undoSkip(
        routineID: UUID,
        on day: LocalDay
    ) throws -> TaskItemSnapshot {
        guard let routine = try routineRepository.fetch(id: routineID) else {
            throw DaywellValidationError.routineNotFound(routineID)
        }
        _ = try routineRepository.removeSkippedDay(day, for: routineID, updatedAt: now())
        let instance = try taskRepository.create(
            title: routine.title,
            notes: nil,
            priority: routine.priority,
            effort: routine.effort,
            scheduledDay: day,
            reminderAt: nil,
            routineID: routine.id,
            now: now()
        )
        return instance
    }
}
