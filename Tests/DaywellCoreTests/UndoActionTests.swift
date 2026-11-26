import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-EASE-003 Gentle Undo for Move and Skip")
struct UndoActionTests {
    @Test("DW-EASE-003 RoutineRepository removes skipped day and RoutineService undoSkip re-materializes instance")
    @MainActor
    func undoSkipRemovesSkippedDayAndRematerializesInstance() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let monday = try LocalDay(isoString: "2026-11-09")

        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let routineRepo = SwiftDataRoutineRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)

        let service = RoutineService(
            routineRepository: routineRepo,
            taskRepository: taskRepo,
            calendar: calendar
        )

        let routine = try service.createRoutine(
            title: "Morning hydration",
            priority: .essential,
            effort: 1,
            weekdays: [.monday]
        )

        // Ensure instance for Monday
        let instances = try service.ensureInstances(for: monday)
        #expect(instances.count == 1)
        let taskID = instances[0].id

        // Skip Monday's instance
        try service.skipInstance(taskID: taskID, on: monday)
        var routineAfterSkip = try #require(try routineRepo.fetch(id: routine.id))
        #expect(routineAfterSkip.skippedDays.contains(monday))
        #expect(try taskRepo.fetchAll().filter { $0.scheduledDay == monday }.isEmpty)

        // Undo skip
        let restoredInstance = try service.undoSkip(routineID: routine.id, on: monday)
        #expect(restoredInstance.routineID == routine.id)
        #expect(restoredInstance.scheduledDay == monday)
        #expect(restoredInstance.title == "Morning hydration")

        // Skipped day removed from routine
        routineAfterSkip = try #require(try routineRepo.fetch(id: routine.id))
        #expect(!routineAfterSkip.skippedDays.contains(monday))

        // Task instance is back in repository
        let mondayTasks = try taskRepo.fetchAll().filter { $0.scheduledDay == monday }
        #expect(mondayTasks.count == 1)
        #expect(mondayTasks.first?.id == restoredInstance.id)
    }

    @Test("DW-EASE-003 UndoAction enum represents reschedule and unskip")
    func undoActionEnumRepresentation() throws {
        let taskID = UUID()
        let routineID = UUID()
        let monday = try LocalDay(isoString: "2026-11-09")

        let rescheduleAction = UndoAction.reschedule(taskID: taskID, from: monday)
        let unskipAction = UndoAction.unskip(routineID: routineID, on: monday)

        #expect(rescheduleAction == UndoAction.reschedule(taskID: taskID, from: monday))
        #expect(unskipAction == UndoAction.unskip(routineID: routineID, on: monday))
    }
}
