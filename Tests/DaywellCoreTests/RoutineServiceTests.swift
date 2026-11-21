import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-ROUT-001..002 Routines and skip without penalty")
struct RoutineServiceTests {
    @Test("DW-ROUT-001 Creates routine with title, priority, effort, and weekdays (at least one), and materializes a single task instance idempotently on matching days")
    @MainActor
    func createRoutineAndEnsureInstancesIdempotently() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let monday = try LocalDay(isoString: "2026-11-09") // Monday
        let tuesday = try LocalDay(isoString: "2026-11-10") // Tuesday

        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let routineRepo = SwiftDataRoutineRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)

        let service = RoutineService(
            routineRepository: routineRepo,
            taskRepository: taskRepo,
            calendar: calendar
        )

        // Rejects empty weekdays
        #expect(throws: DaywellValidationError.emptyRoutineWeekdays) {
            _ = try service.createRoutine(
                title: "Short walk",
                priority: .optional,
                effort: 2,
                weekdays: []
            )
        }

        // Rejects empty title
        #expect(throws: DaywellValidationError.emptyRoutineTitle) {
            _ = try service.createRoutine(
                title: "   ",
                priority: .optional,
                effort: 2,
                weekdays: [.monday]
            )
        }

        // Creates routine for Monday & Wednesday
        let routine = try service.createRoutine(
            title: "Morning hydration",
            priority: .essential,
            effort: 1,
            weekdays: [.monday, .wednesday]
        )
        #expect(routine.title == "Morning hydration")
        #expect(routine.priority == .essential)
        #expect(routine.effort == 1)
        #expect(routine.weekdays == Set([.monday, .wednesday]))

        // Viewing Monday creates 1 task instance
        let firstPass = try service.ensureInstances(for: monday)
        #expect(firstPass.count == 1)
        #expect(firstPass.first?.title == "Morning hydration")
        #expect(firstPass.first?.routineID == routine.id)
        #expect(firstPass.first?.scheduledDay == monday)

        // Viewing Monday again is idempotent (still 1 task instance)
        let secondPass = try service.ensureInstances(for: monday)
        #expect(secondPass.count == 0)
        let allTasksOnMonday = try taskRepo.fetchAll().filter { $0.scheduledDay == monday }
        #expect(allTasksOnMonday.count == 1)

        // Viewing Tuesday (non-matching weekday) creates 0 instances
        let tuesdayInstances = try service.ensureInstances(for: tuesday)
        #expect(tuesdayInstances.isEmpty)
        let allTasksOnTuesday = try taskRepo.fetchAll().filter { $0.scheduledDay == tuesday }
        #expect(allTasksOnTuesday.isEmpty)
    }

    @Test("DW-ROUT-002 Skipping today's routine instance removes it for today only, leaves future days unaffected, and never mentions streaks")
    @MainActor
    func skipRoutineInstanceForTodayOnlyWithoutStreaks() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let monday = try LocalDay(isoString: "2026-11-09") // Monday
        let wednesday = try LocalDay(isoString: "2026-11-11") // Wednesday
        let nextMonday = try LocalDay(isoString: "2026-11-16") // Next Monday

        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let routineRepo = SwiftDataRoutineRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)

        let service = RoutineService(
            routineRepository: routineRepo,
            taskRepository: taskRepo,
            calendar: calendar
        )

        _ = try service.createRoutine(
            title: "Gentle stretching",
            priority: .optional,
            effort: 2,
            weekdays: [.monday, .wednesday]
        )

        _ = try service.ensureInstances(for: monday)
        let mondayTask = try #require(try taskRepo.fetchAll().first { $0.scheduledDay == monday })

        // Skip Monday's instance
        try service.skipInstance(taskID: mondayTask.id, on: monday)

        // Monday's instance is gone and does not come back when Monday is viewed again
        #expect(try taskRepo.fetchAll().filter { $0.scheduledDay == monday }.isEmpty)
        _ = try service.ensureInstances(for: monday)
        #expect(try taskRepo.fetchAll().filter { $0.scheduledDay == monday }.isEmpty)

        // Future matching days (Wednesday and next Monday) are unaffected
        _ = try service.ensureInstances(for: wednesday)
        #expect(try taskRepo.fetchAll().filter { $0.scheduledDay == wednesday }.count == 1)

        _ = try service.ensureInstances(for: nextMonday)
        #expect(try taskRepo.fetchAll().filter { $0.scheduledDay == nextMonday }.count == 1)

        // Verify routine summary copy has no mention of streaks or penalties
        let fetchedRoutine = try #require(try service.allRoutines().first)
        #expect(!fetchedRoutine.recurrenceSummary.localizedCaseInsensitiveContains("streak"))
        #expect(!RoutineService.skipConfirmationCopy.localizedCaseInsensitiveContains("streak"))
    }

    @Test("DW-FIX-009 RoutineService defines gentle delete confirmation message")
    func deleteConfirmationMessageMatchesDesignTone() {
        #expect(RoutineService.deleteConfirmationMessage == "Remove this routine? You can't undo this.")
        #expect(!RoutineService.deleteConfirmationMessage.contains("!"))
    }
}
