import DaywellCore
import Foundation
import Observation
import SwiftData

extension TaskPriority {
    var designStyle: DWPriorityStyle {
        switch self {
        case .essential: .essential
        case .optional: .optional
        case .canWait: .canWait
        }
    }
}

@Observable
@MainActor
final class DaywellAppViewModel {
    private let energyService: EnergyService
    private let taskService: TaskService
    private let todayService: TodayService
    private let calendar: Calendar
    private let now: () -> Date

    private(set) var todaySnapshot: TodaySnapshot
    private(set) var taskSections: TaskScreenSections
    private(set) var energyHistory: [EnergyHistoryDay] = []
    private(set) var isEffortBudgetHintEnabled: Bool = true
    var errorMessage: String?

    init(
        energyService: EnergyService,
        taskService: TaskService,
        todayService: TodayService,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.energyService = energyService
        self.taskService = taskService
        self.todayService = todayService
        self.calendar = calendar
        self.now = now

        let initialDay = LocalDay.today(calendar: calendar, now: now())
        self.todaySnapshot = TodaySnapshot(
            day: initialDay,
            greeting: TodayGreeting.resolve(for: now(), calendar: calendar),
            energyCard: .checkInPrompt(title: "How much room do you have today?"),
            priorities: PriorityGroupedTasks(),
            completedToday: [],
            progress: TodayProgressSummary(completedCount: 0, totalCount: 0),
            bringForwardBanner: nil,
            isGentleDayActive: false,
            hiddenByGentleDayCount: 0,
            effortBudgetHint: nil
        )
        self.taskSections = TaskScreenSections(
            today: PriorityGroupedTasks(),
            upcoming: PriorityGroupedTasks(),
            someday: PriorityGroupedTasks(),
            done: []
        )
        refresh()
    }

    convenience init(
        container: ModelContainer,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        let context = container.mainContext
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)

        let energyService = EnergyService(repository: energyRepo, calendar: calendar, now: now)
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            calendar: calendar,
            now: now
        )
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo,
            calendar: calendar,
            now: now
        )
        self.init(
            energyService: energyService,
            taskService: taskService,
            todayService: todayService,
            calendar: calendar,
            now: now
        )
    }

    var currentDay: LocalDay {
        LocalDay.today(calendar: calendar, now: now())
    }

    func refresh() {
        do {
            let today = currentDay
            todaySnapshot = try todayService.snapshot(on: today)
            taskSections = try taskService.taskScreenSections(today: today)
            let startDay = today.adding(days: -13, calendar: calendar)
            energyHistory = try energyService.history(from: startDay, to: today)
            isEffortBudgetHintEnabled = try taskService.isEffortBudgetHintEnabled()
            errorMessage = nil
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "Something didn't save just now. Please try again."
        }
    }

    func setEnergy(level: Int, note: String?) {
        do {
            _ = try energyService.setEnergy(level: level, note: note, on: currentDay)
            refresh()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't save your energy entry right now."
        }
    }

    func quickAddTask(title: String, priority: TaskPriority) -> Bool {
        do {
            _ = try todayService.quickAddTask(title: title, priority: priority, on: currentDay)
            refresh()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that task right now."
            return false
        }
    }

    func saveTask(
        editingID: UUID?,
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?
    ) -> Bool {
        do {
            if let editingID {
                _ = try taskService.updateTask(
                    id: editingID,
                    title: title,
                    notes: notes,
                    priority: priority,
                    effort: effort,
                    scheduledDay: scheduledDay
                )
            } else {
                _ = try taskService.createTask(
                    title: title,
                    notes: notes,
                    priority: priority,
                    effort: effort,
                    scheduledDay: scheduledDay
                )
            }
            refresh()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that task right now."
            return false
        }
    }

    func toggleTaskCompleted(id: UUID, isCompleted: Bool) {
        do {
            _ = try taskService.setCompleted(id: id, isCompleted: !isCompleted)
            refresh()
        } catch {
            errorMessage = "We couldn't update that task right now."
        }
    }

    func moveTaskToTomorrow(id: UUID) {
        do {
            _ = try taskService.moveToTomorrow(id: id, today: currentDay)
            refresh()
        } catch {
            errorMessage = "We couldn't move that task right now."
        }
    }

    func rescheduleTask(id: UUID, to day: LocalDay?) {
        do {
            _ = try taskService.reschedule(id: id, to: day)
            refresh()
        } catch {
            errorMessage = "We couldn't reschedule that task right now."
        }
    }

    func deleteTask(id: UUID) {
        do {
            try taskService.deleteTask(id: id)
            refresh()
        } catch {
            errorMessage = "We couldn't remove that task right now."
        }
    }

    func bringUnfinishedTasksForward() {
        do {
            _ = try todayService.bringUnfinishedTasksForward(to: currentDay)
            refresh()
        } catch {
            errorMessage = "We couldn't move those tasks right now."
        }
    }

    func dismissBringForward() {
        do {
            try todayService.dismissBringForward(on: currentDay)
            refresh()
        } catch {
            errorMessage = "We couldn't dismiss that suggestion right now."
        }
    }

    func setGentleDay(_ enabled: Bool) {
        do {
            try todayService.setGentleDay(enabled, on: currentDay)
            refresh()
        } catch {
            errorMessage = "We couldn't update Gentle Day right now."
        }
    }

    func setEffortBudgetHintEnabled(_ enabled: Bool) {
        do {
            try taskService.setEffortBudgetHintEnabled(enabled)
            refresh()
        } catch {
            errorMessage = "We couldn't update your setting right now."
        }
    }

    func seedEarlierUnfinishedTaskForUITesting() {
        let yesterday = currentDay.adding(days: -1, calendar: calendar)
        _ = try? taskService.createTask(
            title: "Call pharmacy",
            notes: "Ask about refill pickup",
            priority: .essential,
            effort: 2,
            scheduledDay: yesterday
        )
        refresh()
    }
}
