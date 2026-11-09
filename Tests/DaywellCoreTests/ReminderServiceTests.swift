import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-REM-001..004 Local reminders and notification privacy")
struct ReminderServiceTests {
    @Test("DW-REM-001 On a fresh install, no notifications are scheduled and permission is not requested until a reminder is enabled")
    @MainActor
    func freshInstallHasNoNotificationsAndNoPermissionRequest() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)
        let scheduler = InMemoryNotificationScheduler()

        let service = ReminderService(
            settingsRepository: settingsRepo,
            taskRepository: taskRepo,
            scheduler: scheduler
        )

        let state = try service.reminderSettings()
        #expect(state.isEnergyReminderEnabled == false)
        #expect(state.energyReminderTime == nil)
        #expect(state.showDetailsInNotifications == false)
        #expect(scheduler.authorizationRequestCount == 0)
        #expect(scheduler.scheduledRequests().isEmpty)

        // Enabling a reminder requests authorization for the first time
        let chosenTime = Date(timeIntervalSince1970: 1_762_696_800) // 09:00
        try service.setEnergyReminder(enabled: true, time: chosenTime)
        #expect(scheduler.authorizationRequestCount == 1)
    }

    @Test("DW-REM-002 Enabling energy check-in reminder at a chosen time schedules a daily local notification; disabling removes it")
    @MainActor
    func energyCheckInReminderSchedulesAndCancelsDailyNotification() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)
        let scheduler = InMemoryNotificationScheduler()

        let service = ReminderService(
            settingsRepository: settingsRepo,
            taskRepository: taskRepo,
            scheduler: scheduler,
            calendar: calendar
        )

        let reminderTime = calendar.date(from: DateComponents(year: 2026, month: 11, day: 9, hour: 9, minute: 30))!
        try service.setEnergyReminder(enabled: true, time: reminderTime)

        let requests = scheduler.scheduledRequests()
        #expect(requests.count == 1)
        let energyRequest = try #require(requests.first)
        #expect(energyRequest.identifier == ReminderService.energyReminderIdentifier)
        #expect(energyRequest.trigger == .daily(hour: 9, minute: 30))
        #expect(energyRequest.body == ReminderService.genericNotificationBody)

        let savedSettings = try service.reminderSettings()
        #expect(savedSettings.isEnergyReminderEnabled == true)
        #expect(savedSettings.energyReminderTime == reminderTime)

        // Disabling removes the scheduled notification
        try service.setEnergyReminder(enabled: false, time: reminderTime)
        #expect(scheduler.scheduledRequests().isEmpty)
        #expect(try service.reminderSettings().isEnergyReminderEnabled == false)
    }

    @Test("DW-REM-003 Setting a reminder time on a task schedules a notification, and completing or removing the task cancels it")
    @MainActor
    func perTaskReminderSchedulesAndCancelsOnCompleteOrDelete() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 9, hour: 8, minute: 0))!
        let reminderDate = calendar.date(from: DateComponents(year: 2026, month: 11, day: 9, hour: 14, minute: 15))!
        let today = try LocalDay(isoString: "2026-11-09")

        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let taskRepo = SwiftDataTaskRepository(context: context)
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let scheduler = InMemoryNotificationScheduler()

        let reminderService = ReminderService(
            settingsRepository: settingsRepo,
            taskRepository: taskRepo,
            scheduler: scheduler,
            calendar: calendar
        )
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            reminderService: reminderService,
            calendar: calendar,
            now: { now }
        )

        let task = try taskService.createTask(
            title: "Call clinic nurse",
            notes: nil,
            priority: .essential,
            effort: 2,
            scheduledDay: today,
            reminderAt: reminderDate
        )

        #expect(task.reminderAt == reminderDate)
        #expect(scheduler.authorizationRequestCount == 1)
        let expectedID = ReminderService.taskReminderIdentifier(for: task.id)
        #expect(scheduler.scheduledRequests().map(\.identifier) == [expectedID])
        #expect(scheduler.scheduledRequests().first?.trigger == .once(reminderDate))

        // Completing the task cancels its reminder
        _ = try taskService.setCompleted(id: task.id, isCompleted: true)
        #expect(scheduler.scheduledRequests().isEmpty)

        // Uncompleting the task with an active reminderAt re-schedules it
        _ = try taskService.setCompleted(id: task.id, isCompleted: false)
        #expect(scheduler.scheduledRequests().map(\.identifier) == [expectedID])

        // Removing the task cancels its reminder
        try taskService.deleteTask(id: task.id)
        #expect(scheduler.scheduledRequests().isEmpty)
    }

    @Test("DW-REM-004 Notification body is generic by default and includes task titles only when 'Show details in notifications' is turned on")
    @MainActor
    func privateNotificationContentByDefaultAndDetailedWhenOptedIn() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let reminderDate = calendar.date(from: DateComponents(year: 2026, month: 11, day: 9, hour: 15, minute: 0))!
        let today = try LocalDay(isoString: "2026-11-09")

        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let taskRepo = SwiftDataTaskRepository(context: context)
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let scheduler = InMemoryNotificationScheduler()

        let reminderService = ReminderService(
            settingsRepository: settingsRepo,
            taskRepository: taskRepo,
            scheduler: scheduler,
            calendar: calendar
        )
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            reminderService: reminderService,
            calendar: calendar,
            now: { reminderDate }
        )

        let task = try taskService.createTask(
            title: "Take afternoon medication",
            priority: .essential,
            effort: 1,
            scheduledDay: today,
            reminderAt: reminderDate
        )

        // Default: generic notification body, no personal task title
        let initialRequest = try #require(scheduler.scheduledRequests().first)
        #expect(initialRequest.body == "A gentle reminder from Daywell.")
        #expect(!initialRequest.body.contains("Take afternoon medication"))

        // Opt in to "Show details in notifications"
        try reminderService.setShowDetailsInNotifications(true)
        let detailedRequest = try #require(scheduler.scheduledRequests().first)
        #expect(detailedRequest.body.contains(task.title))

        // Turn off "Show details in notifications" -> reverts to generic body
        try reminderService.setShowDetailsInNotifications(false)
        let revertedRequest = try #require(scheduler.scheduledRequests().first)
        #expect(revertedRequest.body == "A gentle reminder from Daywell.")
        #expect(!revertedRequest.body.contains(task.title))
    }
}
