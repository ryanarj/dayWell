import Foundation
import Testing
@testable import DaywellCore

@Suite("DW-PERF-003..006 RefreshPolicy and TabRefreshTracker")
struct RefreshPolicyTests {
    @Test("DW-PERF-003 RefreshPolicy maps each mutation to its minimal required RefreshScope")
    func refreshPolicyMapsMutationsToMinimalScopes() {
        #expect(RefreshPolicy.scope(for: .task) == [.today, .tasks])
        #expect(RefreshPolicy.scope(for: .energy) == [.today, .energyHistory])
        #expect(RefreshPolicy.scope(for: .routine) == [.today, .tasks, .routines])
        #expect(RefreshPolicy.scope(for: .helper) == [.helpers])
        #expect(RefreshPolicy.scope(for: .checklist) == [.checklists])
        #expect(RefreshPolicy.scope(for: .reflection) == [.reflections])

        #expect(RefreshPolicy.scope(for: .setting(.gentleDay)) == [.today])
        #expect(RefreshPolicy.scope(for: .setting(.effortBudgetHint)) == [.today, .settings])
        #expect(RefreshPolicy.scope(for: .setting(.energyReminder)) == [.settings])
        #expect(RefreshPolicy.scope(for: .setting(.notificationPrivacy)) == [.settings])
        #expect(RefreshPolicy.scope(for: .setting(.spotlight)) == [.settings])
        #expect(RefreshPolicy.scope(for: .setting(.widgetRedaction)) == [.settings])
        #expect(RefreshPolicy.scope(for: .setting(.appLock)) == [.settings])
        #expect(RefreshPolicy.scope(for: .setting(.onboarding)) == [.settings])

        #expect(RefreshPolicy.scope(for: .foreground) == [.today, .tasks, .energyHistory])
        #expect(RefreshPolicy.scope(for: .dayChanged) == .all)
        #expect(RefreshPolicy.scope(for: .imported) == .all)
        #expect(RefreshPolicy.scope(for: .reset) == .all)
    }

    @Test("DW-PERF-004 Routine instances are ensured once per day and on routine mutations")
    func routineInstancesEnsuredOncePerDayAndOnRoutineChanges() throws {
        let day1 = try LocalDay(isoString: "2026-11-10")
        let day2 = try LocalDay(isoString: "2026-11-11")

        // First load of day1 (lastEnsuredDay == nil) -> true even for .task or .foreground
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .task, lastEnsuredDay: nil, currentDay: day1) == true
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .foreground, lastEnsuredDay: nil, currentDay: day1) == true
        )

        // Subsequent mutations on the same day (lastEnsuredDay == day1) -> false for non-routine mutations
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .task, lastEnsuredDay: day1, currentDay: day1) == false
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .energy, lastEnsuredDay: day1, currentDay: day1) == false
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .helper, lastEnsuredDay: day1, currentDay: day1) == false
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .setting(.gentleDay), lastEnsuredDay: day1, currentDay: day1) == false
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .foreground, lastEnsuredDay: day1, currentDay: day1) == false
        )

        // Routine mutation, import, reset, or dayChanged on the same day -> true
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .routine, lastEnsuredDay: day1, currentDay: day1) == true
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .imported, lastEnsuredDay: day1, currentDay: day1) == true
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .reset, lastEnsuredDay: day1, currentDay: day1) == true
        )
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .dayChanged, lastEnsuredDay: day1, currentDay: day1) == true
        )

        // Rollover to day2 -> true
        #expect(
            RefreshPolicy.ensuresRoutineInstances(for: .foreground, lastEnsuredDay: day1, currentDay: day2) == true
        )
    }
}
