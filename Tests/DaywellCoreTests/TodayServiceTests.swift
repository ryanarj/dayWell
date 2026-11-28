import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-TODAY-001..007 Today service")
struct TodayServiceTests {
    @MainActor
    private final class SpyTaskRepository: TaskRepositoryProtocol {
        private let wrapped: SwiftDataTaskRepository
        var fetchAllCount = 0
        var fetchScheduledOnCount = 0
        var fetchIncompleteBeforeCount = 0

        init(wrapped: SwiftDataTaskRepository) {
            self.wrapped = wrapped
        }

        func fetchAll() throws -> [TaskItemSnapshot] {
            fetchAllCount += 1
            return try wrapped.fetchAll()
        }

        func fetch(id: UUID) throws -> TaskItemSnapshot? {
            try wrapped.fetch(id: id)
        }

        func fetch(scheduledOn day: LocalDay) throws -> [TaskItemSnapshot] {
            fetchScheduledOnCount += 1
            return try wrapped.fetch(scheduledOn: day)
        }

        func fetchIncomplete(scheduledBefore day: LocalDay) throws -> [TaskItemSnapshot] {
            fetchIncompleteBeforeCount += 1
            return try wrapped.fetchIncomplete(scheduledBefore: day)
        }

        func fetch(ids: Set<UUID>) throws -> [TaskItemSnapshot] {
            try wrapped.fetch(ids: ids)
        }

        func create(
            title: String,
            notes: String?,
            priority: TaskPriority,
            effort: Int,
            scheduledDay: LocalDay?,
            reminderAt: Date?,
            routineID: UUID?,
            now: Date
        ) throws -> TaskItemSnapshot {
            try wrapped.create(
                title: title,
                notes: notes,
                priority: priority,
                effort: effort,
                scheduledDay: scheduledDay,
                reminderAt: reminderAt,
                routineID: routineID,
                now: now
            )
        }

        func update(
            id: UUID,
            title: String,
            notes: String?,
            priority: TaskPriority,
            effort: Int,
            scheduledDay: LocalDay?,
            reminderAt: Date?,
            updatedAt: Date
        ) throws -> TaskItemSnapshot {
            try wrapped.update(
                id: id,
                title: title,
                notes: notes,
                priority: priority,
                effort: effort,
                scheduledDay: scheduledDay,
                reminderAt: reminderAt,
                updatedAt: updatedAt
            )
        }

        func reschedule(id: UUID, to day: LocalDay?, updatedAt: Date) throws -> TaskItemSnapshot {
            try wrapped.reschedule(id: id, to: day, updatedAt: updatedAt)
        }

        func rescheduleMany(ids: [UUID], to day: LocalDay, updatedAt: Date) throws -> Int {
            try wrapped.rescheduleMany(ids: ids, to: day, updatedAt: updatedAt)
        }

        func setCompleted(
            id: UUID,
            isCompleted: Bool,
            completedAt: Date?,
            updatedAt: Date
        ) throws -> TaskItemSnapshot {
            try wrapped.setCompleted(
                id: id,
                isCompleted: isCompleted,
                completedAt: completedAt,
                updatedAt: updatedAt
            )
        }

        func delete(id: UUID) throws {
            try wrapped.delete(id: id)
        }
    }

    @Test("DW-TODAY-001 Greeting matches local time boundaries (05:00, 11:59, 12:00, 16:59, 17:00, 04:59) and subtext")
    func greetingBoundaries() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))

        func makeDate(hour: Int, minute: Int) throws -> Date {
            try #require(
                calendar.date(
                    from: DateComponents(year: 2026, month: 11, day: 7, hour: hour, minute: minute)
                )
            )
        }

        let at0459 = TodayGreeting.resolve(for: try makeDate(hour: 4, minute: 59), calendar: calendar)
        #expect(at0459.title == "Good evening.")
        #expect(at0459.subtext == "Let's make today manageable.")

        let at0500 = TodayGreeting.resolve(for: try makeDate(hour: 5, minute: 0), calendar: calendar)
        #expect(at0500.title == "Good morning.")

        let at1159 = TodayGreeting.resolve(for: try makeDate(hour: 11, minute: 59), calendar: calendar)
        #expect(at1159.title == "Good morning.")

        let at1200 = TodayGreeting.resolve(for: try makeDate(hour: 12, minute: 0), calendar: calendar)
        #expect(at1200.title == "Good afternoon.")

        let at1659 = TodayGreeting.resolve(for: try makeDate(hour: 16, minute: 59), calendar: calendar)
        #expect(at1659.title == "Good afternoon.")

        let at1700 = TodayGreeting.resolve(for: try makeDate(hour: 17, minute: 0), calendar: calendar)
        #expect(at1700.title == "Good evening.")
    }

    @Test("DW-TODAY-002 Energy card shows invite prompt when unset and numeral, label, and supportive copy when set")
    @MainActor
    func energyCardStateUnsetAndSet() throws {
        let container = try DaywellStore.make(inMemory: true)
        let today = try LocalDay(isoString: "2026-11-07")
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let service = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo
        )

        let unsetSnapshot = try service.snapshot(on: today)
        #expect(unsetSnapshot.energyCard == .checkInPrompt(title: "How much room do you have today?"))

        _ = try energyRepo.upsert(day: today, level: 3, note: "Quiet morning", updatedAt: Date())
        let setSnapshot = try service.snapshot(on: today)
        #expect(
            setSnapshot.energyCard == .recorded(
                level: 3,
                numeralText: "3 / 5",
                label: "Some",
                supportiveLine: "A little room for a few things.",
                note: "Quiet morning"
            )
        )
    }

    @Test("DW-TODAY-003 & DW-TODAY-004 Today's priorities group by priority with empty state and gentle progress ring")
    @MainActor
    func prioritiesAndGentleProgressRing() throws {
        let container = try DaywellStore.make(inMemory: true)
        let today = try LocalDay(isoString: "2026-11-07")
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo
        )

        let emptySnapshot = try todayService.snapshot(on: today)
        #expect(emptySnapshot.priorities.isEmpty)
        #expect(emptySnapshot.emptyStateTitle == "Nothing planned.")
        #expect(emptySnapshot.emptyStateMessage == "That's allowed.")
        #expect(emptySnapshot.progress.summaryText == "0 of 0 done")

        let t1 = try taskService.createTask(title: "Rest after lunch", priority: .optional, scheduledDay: today)
        let t2 = try taskService.createTask(title: "Take morning meds", priority: .essential, scheduledDay: today)
        let t3 = try taskService.createTask(title: "Water fern", priority: .canWait, scheduledDay: today)
        _ = try taskService.setCompleted(id: t1.id, isCompleted: true)

        let populated = try todayService.snapshot(on: today)
        #expect(populated.priorities.allTasks.map(\.task.id) == [t2.id, t3.id])
        #expect(populated.progress.completedCount == 1)
        #expect(populated.progress.totalCount == 3)
        #expect(populated.progress.summaryText == "1 of 3 done")
        #expect(!populated.progress.summaryText.contains("%"))
        #expect(!populated.progress.summaryText.lowercased().contains("streak"))
    }

    @Test("DW-TODAY-005 Quick add creates a task scheduled for today with default effort")
    @MainActor
    func quickAddSchedulesTaskForToday() throws {
        let container = try DaywellStore.make(inMemory: true)
        let today = try LocalDay(isoString: "2026-11-07")
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo
        )

        let created = try todayService.quickAddTask(
            title: "Drink a glass of water",
            priority: .essential,
            on: today
        )
        #expect(created.title == "Drink a glass of water")
        #expect(created.priority == .essential)
        #expect(created.scheduledDay == today)
        #expect(created.effort == 2)
    }

    @Test("DW-TODAY-006 Bring forward moves earlier incomplete tasks in one transaction without duplicates and dismissal hides banner for today")
    @MainActor
    func bringForwardAndDismissal() throws {
        let container = try DaywellStore.make(inMemory: true)
        let today = try LocalDay(isoString: "2026-11-07")
        let yesterday = today.adding(days: -1)
        let twoDaysAgo = today.adding(days: -2)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo
        )

        let old1 = try taskService.createTask(title: "Refill prescription", scheduledDay: twoDaysAgo)
        let old2 = try taskService.createTask(title: "Call clinic", scheduledDay: yesterday)
        let oldCompleted = try taskService.createTask(title: "Done yesterday", scheduledDay: yesterday)
        _ = try taskService.setCompleted(id: oldCompleted.id, isCompleted: true)

        let beforeAccept = try todayService.snapshot(on: today)
        #expect(beforeAccept.bringForwardBanner?.count == 2)
        #expect(beforeAccept.bringForwardBanner?.title == "Bring 2 unfinished tasks to today?")

        // Test dismissal hides banner for the rest of today, but shows again tomorrow
        try todayService.dismissBringForward(on: today)
        let afterDismiss = try todayService.snapshot(on: today)
        #expect(afterDismiss.bringForwardBanner == nil)

        let tomorrow = today.adding(days: 1)
        let nextDaySnapshot = try todayService.snapshot(on: tomorrow)
        #expect(nextDaySnapshot.bringForwardBanner?.count == 2)

        // Accepting moves all incomplete earlier tasks in one transaction with no duplicates
        let movedCount = try todayService.bringUnfinishedTasksForward(to: tomorrow)
        #expect(movedCount == 2)

        let allTasks = try taskRepo.fetchAll()
        #expect(allTasks.count == 3)
        let moved1 = try #require(allTasks.first { $0.id == old1.id })
        let moved2 = try #require(allTasks.first { $0.id == old2.id })
        #expect(moved1.scheduledDay == tomorrow)
        #expect(moved2.scheduledDay == tomorrow)

        let afterAccept = try todayService.snapshot(on: tomorrow)
        #expect(afterAccept.bringForwardBanner == nil)
    }

    @Test("DW-TODAY-007 Gentle Day hides Optional and Can-wait tasks for today only, resets at midnight, and never mutates tasks")
    @MainActor
    func gentleDayModeHidesNonEssentialAndResetsAtMidnight() throws {
        let container = try DaywellStore.make(inMemory: true)
        let today = try LocalDay(isoString: "2026-11-07")
        let tomorrow = today.adding(days: 1)
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo
        )
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo
        )

        let essentialTask = try taskService.createTask(title: "Morning meds", priority: .essential, scheduledDay: today)
        let optionalTask = try taskService.createTask(title: "Stretch", priority: .optional, scheduledDay: today)
        let canWaitTask = try taskService.createTask(title: "Read mail", priority: .canWait, scheduledDay: today)

        let tomorrowOptional = try taskService.createTask(title: "Tomorrow optional", priority: .optional, scheduledDay: tomorrow)

        try todayService.setGentleDay(true, on: today)

        let gentleSnapshot = try todayService.snapshot(on: today)
        #expect(gentleSnapshot.isGentleDayActive == true)
        #expect(gentleSnapshot.priorities.allTasks.map(\.task.id) == [essentialTask.id])
        #expect(gentleSnapshot.hiddenByGentleDayCount == 2)

        // Underlying tasks in the store are completely unmodified
        let storedOptional = try #require(try taskRepo.fetch(id: optionalTask.id))
        let storedCanWait = try #require(try taskRepo.fetch(id: canWaitTask.id))
        #expect(storedOptional.scheduledDay == today)
        #expect(storedOptional.priority == .optional)
        #expect(storedCanWait.scheduledDay == today)
        #expect(storedCanWait.priority == .canWait)

        // At next local midnight (tomorrow), Gentle Day resets automatically
        let tomorrowSnapshot = try todayService.snapshot(on: tomorrow)
        #expect(tomorrowSnapshot.isGentleDayActive == false)
        #expect(tomorrowSnapshot.priorities.allTasks.map(\.task.id) == [tomorrowOptional.id])
    }

    @Test("DW-FIX-010 Foreground refresh updates time-of-day greeting and reflects widget-completed tasks")
    @MainActor
    func foregroundRefreshUpdatesGreetingAndWidgetCompletions() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let morning = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 10, hour: 9, minute: 0))
        )
        let afternoon = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 10, hour: 14, minute: 0))
        )

        var currentNow = morning
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)

        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo,
            calendar: calendar,
            now: { currentNow }
        )
        let intentService = DaywellIntentService(
            context: context,
            calendar: calendar,
            now: { afternoon },
            reloadWidgets: {}
        )

        let created = try todayService.quickAddTask(title: "Drink water", priority: .essential)
        let morningSnap = try todayService.snapshot()
        #expect(morningSnap.greeting.title == "Good morning.")
        #expect(morningSnap.progress.completedCount == 0)

        // Simulate interactive widget completing the task while app was backgrounded, then returning in the afternoon
        currentNow = afternoon
        _ = try intentService.completeTask(id: created.id)

        let foregroundSnap = try todayService.snapshot()
        #expect(foregroundSnap.greeting.title == "Good afternoon.")
        #expect(foregroundSnap.progress.completedCount == 1)
        #expect(foregroundSnap.completedToday.first?.id == created.id)
    }

    @Test("DW-PERF-002 TodayService, RoutineService, and TaskService effortBudgetHint make zero fetchAll calls")
    @MainActor
    func hotPathsAvoidFullTableFetchAll() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let monday = try LocalDay(isoString: "2026-11-09")
        let sunday = monday.adding(days: -1)

        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let spyTaskRepo = SpyTaskRepository(wrapped: SwiftDataTaskRepository(context: context))
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let routineRepo = SwiftDataRoutineRepository(context: context)

        let taskService = TaskService(
            taskRepository: spyTaskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            calendar: calendar
        )
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: spyTaskRepo,
            settingsRepository: settingsRepo,
            calendar: calendar
        )
        let routineService = RoutineService(
            routineRepository: routineRepo,
            taskRepository: spyTaskRepo,
            calendar: calendar
        )

        _ = try energyRepo.upsert(day: monday, level: 3, note: nil, updatedAt: Date())
        _ = try taskService.createTask(title: "Earlier task", effort: 2, scheduledDay: sunday)
        _ = try taskService.createTask(title: "Today task", effort: 3, scheduledDay: monday)
        _ = try routineService.createRoutine(title: "Daily walk", weekdays: [.monday])

        spyTaskRepo.fetchAllCount = 0

        _ = try routineService.ensureInstances(for: monday)
        let snapshot = try todayService.snapshot(on: monday)
        #expect(snapshot.bringForwardBanner?.count == 1)
        let moved = try todayService.bringUnfinishedTasksForward(to: monday)
        #expect(moved == 1)
        let hint = try taskService.effortBudgetHint(today: monday)
        #expect(hint?.plannedEffort == 7)

        #expect(spyTaskRepo.fetchAllCount == 0)
        #expect(spyTaskRepo.fetchScheduledOnCount > 0)
        #expect(spyTaskRepo.fetchIncompleteBeforeCount > 0)
    }

    @Test("DW-EASE-005 QuickAddWhen calculates target days for Today, Tomorrow, and Someday")
    func quickAddWhenCalculatesTargetDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let baseDay = try LocalDay(isoString: "2026-11-28")
        let tomorrowDay = baseDay.adding(days: 1, calendar: calendar)

        #expect(QuickAddWhen.today.targetDay(relativeTo: baseDay, calendar: calendar) == baseDay)
        #expect(QuickAddWhen.tomorrow.targetDay(relativeTo: baseDay, calendar: calendar) == tomorrowDay)
        #expect(QuickAddWhen.someday.targetDay(relativeTo: baseDay, calendar: calendar) == nil)
    }

    @Test("DW-EASE-005 TodayService quickAddTask respects custom effort and rejects invalid effort")
    @MainActor
    func quickAddRespectsEffortAndValidation() throws {
        let container = try DaywellStore.make(inMemory: true)
        let today = try LocalDay(isoString: "2026-11-28")
        let energyRepo = SwiftDataEnergyRepository(context: container.mainContext)
        let taskRepo = SwiftDataTaskRepository(context: container.mainContext)
        let settingsRepo = SwiftDataSettingsRepository(context: container.mainContext)
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo
        )

        let task = try todayService.quickAddTask(
            title: "Rest for 10 minutes",
            priority: .canWait,
            on: today,
            effort: 4
        )
        #expect(task.title == "Rest for 10 minutes")
        #expect(task.priority == .canWait)
        #expect(task.effort == 4)
        #expect(task.scheduledDay == today)

        #expect(throws: DaywellValidationError.self) {
            _ = try todayService.quickAddTask(
                title: "Invalid effort",
                priority: .optional,
                on: today,
                effort: 0
            )
        }
        #expect(throws: DaywellValidationError.self) {
            _ = try todayService.quickAddTask(
                title: "Invalid effort",
                priority: .optional,
                on: today,
                effort: 6
            )
        }
    }
}
