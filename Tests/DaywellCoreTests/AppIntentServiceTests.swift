import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-SYS-004 & DW-SYS-002 App Intents")
struct AppIntentServiceTests {

    private final class ReloadTracker: @unchecked Sendable {
        var count = 0
        func increment() {
            count += 1
        }
    }

    @Test("DW-SYS-004 'Add a task to Daywell' creates a task with title and optional date, and rejects empty title")
    @MainActor
    func addTaskIntentCreatesTaskAndRejectsEmpty() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let fixedDate = Date(timeIntervalSince1970: 1700000000)
        let localDay = LocalDay.today(calendar: .current, now: fixedDate)

        let tracker = ReloadTracker()
        let service = DaywellIntentService(
            context: context,
            calendar: .current,
            now: { fixedDate },
            reloadWidgets: { tracker.increment() }
        )

        // Empty title rejected
        #expect(throws: DaywellValidationError.emptyTaskTitle) {
            _ = try service.addTask(title: "   ", scheduledDate: nil)
        }

        // Valid task with date
        let created = try service.addTask(title: "Pick up prescription", scheduledDate: fixedDate)
        #expect(created.title == "Pick up prescription")
        #expect(created.scheduledDay == localDay)
        #expect(created.priority == .optional)
        #expect(tracker.count == 1)

        // Valid task without date (someday)
        let somedayTask = try service.addTask(title: "Read a book", scheduledDate: nil)
        #expect(somedayTask.title == "Read a book")
        #expect(somedayTask.scheduledDay == nil)
        #expect(tracker.count == 2)
    }

    @Test("DW-SYS-004 'Set my Daywell energy to 3' upserts today's energy and rejects values outside 1-5")
    @MainActor
    func setEnergyIntentUpsertsAndRejectsInvalid() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let fixedDate = Date(timeIntervalSince1970: 1700000000)
        let localDay = LocalDay.today(calendar: .current, now: fixedDate)

        let tracker = ReloadTracker()
        let service = DaywellIntentService(
            context: context,
            calendar: .current,
            now: { fixedDate },
            reloadWidgets: { tracker.increment() }
        )

        // Reject 0 and 6
        #expect(throws: DaywellValidationError.energyLevelOutOfRange(0)) {
            _ = try service.setEnergy(level: 0)
        }
        #expect(throws: DaywellValidationError.energyLevelOutOfRange(6)) {
            _ = try service.setEnergy(level: 6)
        }

        // Set energy to 3
        let entry1 = try service.setEnergy(level: 3)
        #expect(entry1.level == 3)
        #expect(entry1.day == localDay)
        #expect(tracker.count == 1)

        // Upsert energy to 5
        let entry2 = try service.setEnergy(level: 5)
        #expect(entry2.level == 5)
        #expect(tracker.count == 2)

        let history = try SwiftDataEnergyRepository(context: context).allEntries()
        #expect(history.count == 1)
        #expect(history.first?.level == 5)
    }

    @Test("DW-SYS-004 'What's on today in Daywell?' returns a short spoken and text summary")
    @MainActor
    func todaySummaryIntentReturnsSummary() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let fixedDate = Date(timeIntervalSince1970: 1700000000)

        let service = DaywellIntentService(
            context: context,
            calendar: .current,
            now: { fixedDate },
            reloadWidgets: {}
        )

        // When nothing recorded yet
        let emptySummary = try service.todaySummary()
        #expect(emptySummary.contains("No energy recorded yet today."))
        #expect(emptySummary.contains("No tasks scheduled for today."))

        // Add energy and 2 tasks
        _ = try service.setEnergy(level: 3)
        _ = try service.addTask(title: "Call mom", scheduledDate: fixedDate)
        _ = try service.addTask(title: "Pick up groceries", scheduledDate: fixedDate)

        let summary = try service.todaySummary()
        #expect(summary.contains("Today's energy is 3"))
        #expect(summary.contains("2 tasks scheduled for today"))
        #expect(summary.contains("Call mom"))
        #expect(summary.contains("Pick up groceries"))
    }

    @Test("DW-SYS-002 CompleteTaskIntent completes a task by id and triggers widget reload")
    @MainActor
    func completeTaskIntentCompletesTask() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let fixedDate = Date(timeIntervalSince1970: 1700000000)

        let tracker = ReloadTracker()
        let service = DaywellIntentService(
            context: context,
            calendar: .current,
            now: { fixedDate },
            reloadWidgets: { tracker.increment() }
        )

        let task = try service.addTask(title: "Submit report", scheduledDate: fixedDate)
        #expect(task.isCompleted == false)

        let completed = try service.completeTask(id: task.id)
        #expect(completed.isCompleted == true)
        #expect(completed.completedAt != nil)
        #expect(tracker.count >= 2)
    }

    @Test("DW-SYS-004 Shortcuts provider registers AddTask, SetEnergy, and TodaySummary app shortcuts")
    func shortcutsProviderRegistersExpectedShortcuts() {
        let shortcuts = DaywellAppShortcutsProvider.appShortcuts
        #expect(shortcuts.count == 3)
    }

    @Test("DW-FIX-004 OpenEnergyCheckInIntent queues energy route without mutating stored energy")
    @MainActor
    func openEnergyCheckInIntentQueuesRouteWithoutMutatingEnergy() async throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        _ = DaywellRouteBridge.shared.consumePendingRoute()

        let intent = OpenEnergyCheckInIntent()
        #expect(OpenEnergyCheckInIntent.openAppWhenRun == true)
        _ = try await intent.perform()

        #expect(DaywellRouteBridge.shared.consumePendingRoute() == .energy)
        let entries = try SwiftDataEnergyRepository(context: context).allEntries()
        #expect(entries.isEmpty)
    }
}
