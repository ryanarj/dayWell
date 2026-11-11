import Foundation
import SwiftData
#if canImport(WidgetKit)
import WidgetKit
#endif

@MainActor
public final class DaywellIntentService: Sendable {
    private let context: ModelContext
    private let taskService: TaskService
    private let energyService: EnergyService
    private let todayService: TodayService
    private let calendar: Calendar
    private let now: @Sendable () -> Date
    private let reloadWidgets: @Sendable () -> Void

    public init(
        context: ModelContext,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() },
        reloadWidgets: @escaping @Sendable () -> Void = {
            #if canImport(WidgetKit)
            WidgetCenter.shared.reloadAllTimelines()
            #endif
        }
    ) {
        self.context = context
        self.calendar = calendar
        self.now = now
        self.reloadWidgets = reloadWidgets

        let taskRepo = SwiftDataTaskRepository(context: context)
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)

        self.taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            calendar: calendar,
            now: now
        )
        self.energyService = EnergyService(
            repository: energyRepo,
            calendar: calendar,
            now: now
        )
        self.todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo,
            calendar: calendar,
            now: now
        )
    }

    public func addTask(title: String, scheduledDate: Date?) throws -> TaskItemSnapshot {
        let scheduledDay = scheduledDate.map { LocalDay.today(calendar: calendar, now: $0) }
        let task = try taskService.createTask(
            title: title,
            scheduledDay: scheduledDay
        )
        reloadWidgets()
        return task
    }

    public func setEnergy(level: Int) throws -> EnergyEntrySnapshot {
        let currentDate = now()
        let today = LocalDay.today(calendar: calendar, now: currentDate)
        let entry = try energyService.setEnergy(level: level, on: today)
        reloadWidgets()
        return entry
    }

    public func completeTask(id: UUID) throws -> TaskItemSnapshot {
        let completed = try taskService.setCompleted(id: id, isCompleted: true)
        reloadWidgets()
        return completed
    }

    public func todaySummary() throws -> String {
        let currentDate = now()
        let today = LocalDay.today(calendar: calendar, now: currentDate)
        let snapshot = try todayService.snapshot(on: today)

        var parts: [String] = []

        switch snapshot.energyCard {
        case .recorded(let level, _, _, _, _):
            parts.append("Today's energy is \(level).")
        case .checkInPrompt:
            parts.append("No energy recorded yet today.")
        }

        let tasks = snapshot.priorities.allTasks
        if tasks.isEmpty {
            parts.append("No tasks scheduled for today.")
        } else {
            let count = tasks.count
            let taskTitles = tasks.map { $0.task.title }.joined(separator: ", ")
            let countText = count == 1 ? "1 task scheduled for today" : "\(count) tasks scheduled for today"
            parts.append("You have \(countText): \(taskTitles).")
        }

        return parts.joined(separator: " ")
    }
}
