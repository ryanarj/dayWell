import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-TASK-001..008 Task service and repository")
struct TaskServiceTests {
    @Test("DW-TASK-001 Creates task with defaults and custom fields, rejects empty or whitespace-only title")
    @MainActor
    func createTaskAndValidateTitleAndEffort() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            calendar: .current,
            now: { Date(timeIntervalSince1970: 1_794_050_000) }
        )

        // Default priority = .optional, effort = 2, scheduledDay = today
        let defaultTask = try service.createTask(
            title: "  Call pharmacy  ",
            scheduledDay: today
        )
        #expect(defaultTask.title == "Call pharmacy")
        #expect(defaultTask.priority == .optional)
        #expect(defaultTask.effort == 2)
        #expect(defaultTask.scheduledDay == today)
        #expect(defaultTask.isCompleted == false)

        // Someday task (scheduledDay == nil)
        let somedayTask = try service.createTask(
            title: "Sort bookshelf",
            notes: "  Top shelf only ",
            priority: .canWait,
            effort: 1,
            scheduledDay: nil
        )
        #expect(somedayTask.notes == "Top shelf only")
        #expect(somedayTask.priority == .canWait)
        #expect(somedayTask.effort == 1)
        #expect(somedayTask.scheduledDay == nil)

        // Empty or whitespace-only title rejected
        #expect(throws: DaywellValidationError.emptyTaskTitle) {
            _ = try service.createTask(title: "   \n\t ", scheduledDay: today)
        }
        #expect(DaywellValidationError.emptyTaskTitle.gentleMessage == "Let's add a short title first.")

        // Effort outside 1...5 rejected
        #expect(throws: DaywellValidationError.taskEffortOutOfRange(0)) {
            _ = try service.createTask(title: "Invalid effort", effort: 0, scheduledDay: today)
        }
        #expect(throws: DaywellValidationError.taskEffortOutOfRange(6)) {
            _ = try service.createTask(title: "Invalid effort", effort: 6, scheduledDay: today)
        }
    }

    @Test("DW-TASK-002 Reschedule moves unfinished task to a new date without duplicating or changing id or completion state")
    @MainActor
    func rescheduleKeepsIdAndDoesNotDuplicate() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let tomorrow = today.adding(days: 1)

        var currentClock = Date(timeIntervalSince1970: 1_794_050_000)
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            now: { currentClock }
        )

        let created = try service.createTask(
            title: "Water plants",
            priority: .essential,
            effort: 2,
            scheduledDay: today
        )

        currentClock = currentClock.addingTimeInterval(60)
        let rescheduled = try service.reschedule(id: created.id, to: tomorrow)

        #expect(rescheduled.id == created.id)
        #expect(rescheduled.scheduledDay == tomorrow)
        #expect(rescheduled.isCompleted == false)
        #expect(rescheduled.updatedAt > created.updatedAt)

        let allTasks = try taskRepo.fetchAll()
        #expect(allTasks.count == 1)
        #expect(allTasks.first?.id == created.id)
    }

    @Test("DW-TASK-003 Editing a task persists changes across container re-creation and advances updatedAt")
    @MainActor
    func editTaskPersistsAcrossRestartAndAdvancesUpdatedAt() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellTaskEditTest-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempDir }
        )
        let today = try LocalDay(isoString: "2026-11-07")
        let nextDay = today.adding(days: 2)

        let taskID: UUID
        let initialUpdatedAt: Date
        do {
            let container = try DaywellStore.make(inMemory: false, environment: env)
            let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
            let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
            let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
            var currentClock = Date(timeIntervalSince1970: 1_794_050_000)
            let service = TaskService(
                taskRepository: taskRepo,
                energyRepository: energyRepo,
                settingsRepository: settingsRepo,
                now: { currentClock }
            )

            let created = try service.createTask(
                title: "Initial title",
                notes: "Initial notes",
                priority: .optional,
                effort: 2,
                scheduledDay: today
            )
            taskID = created.id
            initialUpdatedAt = created.updatedAt

            currentClock = currentClock.addingTimeInterval(120)
            let edited = try service.updateTask(
                id: taskID,
                title: "Updated title",
                notes: "Updated notes",
                priority: .essential,
                effort: 4,
                scheduledDay: nextDay
            )
            #expect(edited.updatedAt > initialUpdatedAt)
        }

        // Reopen store ("app restart")
        let reopened = try DaywellStore.make(inMemory: false, environment: env)
        let reopenedRepo = SwiftDataTaskRepository(context: reopened.mainContext)
        let fetched = try #require(try reopenedRepo.fetch(id: taskID))
        #expect(fetched.title == "Updated title")
        #expect(fetched.notes == "Updated notes")
        #expect(fetched.priority == .essential)
        #expect(fetched.effort == 4)
        #expect(fetched.scheduledDay == nextDay)
        #expect(fetched.updatedAt > initialUpdatedAt)
    }

    @Test("DW-TASK-004 Completing a task sets isCompleted and completedAt; uncompleting clears both")
    @MainActor
    func completeAndUncompleteTask() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let completedTime = Date(timeIntervalSince1970: 1_794_060_000)
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            now: { completedTime }
        )

        let task = try service.createTask(title: "Short walk", scheduledDay: today)
        #expect(task.isCompleted == false)
        #expect(task.completedAt == nil)

        let completed = try service.setCompleted(id: task.id, isCompleted: true)
        #expect(completed.isCompleted == true)
        #expect(completed.completedAt == completedTime)

        let uncompleted = try service.setCompleted(id: task.id, isCompleted: false)
        #expect(uncompleted.isCompleted == false)
        #expect(uncompleted.completedAt == nil)
    }

    @Test("DW-TASK-005 Deleting a task removes it from the store")
    @MainActor
    func deleteTaskRemovesFromStore() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )

        let task = try service.createTask(title: "Remove me", scheduledDay: nil)
        #expect(try taskRepo.fetchAll().count == 1)

        try service.deleteTask(id: task.id)
        #expect(try taskRepo.fetchAll().isEmpty)
        #expect(try taskRepo.fetch(id: task.id) == nil)
    }

    @Test("DW-TASK-006 Tasks screen groups into Today (including Still on your list), Upcoming, Someday by priority, and Done")
    @MainActor
    func tasksScreenGroupingAndPriorityOrder() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let yesterday = today.adding(days: -1)
        let tomorrow = today.adding(days: 1)
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )

        let todayCanWait = try service.createTask(title: "Read a chapter", priority: .canWait, scheduledDay: today)
        let todayEssential = try service.createTask(title: "Take morning meds", priority: .essential, scheduledDay: today)
        let earlierOptional = try service.createTask(title: "Reply to sister", priority: .optional, scheduledDay: yesterday)
        let upcomingEssential = try service.createTask(title: "Clinic check-in", priority: .essential, scheduledDay: tomorrow)
        let somedayOptional = try service.createTask(title: "Organize photos", priority: .optional, scheduledDay: nil)
        let doneTask = try service.createTask(title: "Make tea", priority: .essential, scheduledDay: today)
        _ = try service.setCompleted(id: doneTask.id, isCompleted: true)

        let sections = try service.taskScreenSections(today: today)

        // Today section has todayEssential (.essential), earlierOptional (.optional, Still on your list), todayCanWait (.canWait)
        let todayIDs = sections.today.allTasks.map(\.task.id)
        #expect(todayIDs == [todayEssential.id, earlierOptional.id, todayCanWait.id])

        let earlierItem = try #require(sections.today.allTasks.first { $0.task.id == earlierOptional.id })
        #expect(earlierItem.isStillOnYourList == true)
        #expect(earlierItem.statusBadgeText == "Still on your list")

        let todayItem = try #require(sections.today.allTasks.first { $0.task.id == todayEssential.id })
        #expect(todayItem.isStillOnYourList == false)
        #expect(todayItem.statusBadgeText == nil)

        // Upcoming
        #expect(sections.upcoming.allTasks.map(\.task.id) == [upcomingEssential.id])

        // Someday
        #expect(sections.someday.allTasks.map(\.task.id) == [somedayOptional.id])

        // Done
        #expect(sections.done.map(\.id) == [doneTask.id])
    }

    @Test("DW-TASK-007 Move to tomorrow action reschedules task to today + 1 day")
    @MainActor
    func moveToTomorrowReschedulesToNextLocalDay() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let tomorrow = today.adding(days: 1)
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )

        let task = try service.createTask(title: "Fold laundry", scheduledDay: today)
        let moved = try service.moveToTomorrow(id: task.id, today: today)
        #expect(moved.id == task.id)
        #expect(moved.scheduledDay == tomorrow)
    }

    @Test("DW-TASK-008 Effort budget hint compares planned effort with energy * 3 and respects Settings toggle")
    @MainActor
    func effortBudgetHintComparesEffortAndRespectsSettings() throws {
        let container = try DaywellStore.make(inMemory: true)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let service = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )

        // Energy = 2 -> budget = 6
        _ = try energyRepo.upsert(day: today, level: 2, note: nil, updatedAt: Date())

        // Incomplete task effort = 4 (within budget 6)
        _ = try service.createTask(title: "Task 1", effort: 4, scheduledDay: today)
        let withinHint = try service.effortBudgetHint(today: today)
        #expect(withinHint != nil)
        #expect(withinHint?.isOverBudget == false)

        // Add another task effort = 4 -> total = 8 > 6
        _ = try service.createTask(title: "Task 2", effort: 4, scheduledDay: today)
        let overHint = try #require(try service.effortBudgetHint(today: today))
        #expect(overHint.isOverBudget == true)
        #expect(overHint.message == "This looks like a full day — it's okay to move something.")

        // DW-EASE-004 Over budget hints provide action copy
        #expect(overHint.actionTitle == "Turn on Gentle Day")
        #expect(withinHint?.actionTitle == nil)

        // Turn off effort budget hint in Settings
        try service.setEffortBudgetHintEnabled(false)
        #expect(try service.effortBudgetHint(today: today) == nil)
    }

    @Test("DW-PERF-001 TaskRepository targeted queries return tasks for day, earlier incomplete tasks, and matching IDs")
    @MainActor
    func taskRepositoryTargetedQueries() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataTaskRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-10")
        let yesterday = today.adding(days: -1)
        let twoDaysAgo = today.adding(days: -2)
        let tomorrow = today.adding(days: 1)
        let now = Date()

        let earlierIncomplete = try repo.create(
            title: "Earlier incomplete",
            notes: nil,
            priority: .essential,
            effort: 2,
            scheduledDay: yesterday,
            now: now
        )
        let earlierDone = try repo.create(
            title: "Earlier done",
            notes: nil,
            priority: .optional,
            effort: 1,
            scheduledDay: twoDaysAgo,
            now: now.addingTimeInterval(1)
        )
        _ = try repo.setCompleted(id: earlierDone.id, isCompleted: true, completedAt: now, updatedAt: now)

        let todayTask1 = try repo.create(
            title: "Today 1",
            notes: nil,
            priority: .essential,
            effort: 2,
            scheduledDay: today,
            now: now.addingTimeInterval(2)
        )
        let todayTask2 = try repo.create(
            title: "Today 2",
            notes: nil,
            priority: .canWait,
            effort: 1,
            scheduledDay: today,
            now: now.addingTimeInterval(3)
        )
        let tomorrowTask = try repo.create(
            title: "Tomorrow",
            notes: nil,
            priority: .optional,
            effort: 2,
            scheduledDay: tomorrow,
            now: now.addingTimeInterval(4)
        )
        let somedayTask = try repo.create(
            title: "Someday",
            notes: nil,
            priority: .optional,
            effort: 2,
            scheduledDay: nil,
            now: now.addingTimeInterval(5)
        )

        let scheduledToday = try repo.fetch(scheduledOn: today)
        #expect(scheduledToday.map(\.id) == [todayTask1.id, todayTask2.id])

        let earlierUnfinished = try repo.fetchIncomplete(scheduledBefore: today)
        #expect(earlierUnfinished.map(\.id) == [earlierIncomplete.id])

        let byIDs = try repo.fetch(ids: [todayTask1.id, somedayTask.id, tomorrowTask.id])
        #expect(Set(byIDs.map(\.id)) == Set([todayTask1.id, somedayTask.id, tomorrowTask.id]))
        #expect(try repo.fetch(ids: []).isEmpty)
    }
}
