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

    @Test("DW-PERF-005 Widget reloads and Spotlight syncs are gated to relevant mutations")
    func widgetReloadsAndSpotlightSyncsAreGated() {
        // Widget reloads
        #expect(RefreshPolicy.reloadsWidgets(for: .task) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .energy) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .routine) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .setting(.gentleDay)) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .setting(.widgetRedaction)) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .dayChanged) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .imported) == true)
        #expect(RefreshPolicy.reloadsWidgets(for: .reset) == true)

        #expect(RefreshPolicy.reloadsWidgets(for: .helper) == false)
        #expect(RefreshPolicy.reloadsWidgets(for: .checklist) == false)
        #expect(RefreshPolicy.reloadsWidgets(for: .reflection) == false)
        #expect(RefreshPolicy.reloadsWidgets(for: .setting(.spotlight)) == false)
        #expect(RefreshPolicy.reloadsWidgets(for: .setting(.energyReminder)) == false)
        #expect(RefreshPolicy.reloadsWidgets(for: .setting(.appLock)) == false)
        #expect(RefreshPolicy.reloadsWidgets(for: .foreground) == false)

        // Spotlight syncs
        #expect(RefreshPolicy.syncsSpotlight(for: .task) == true)
        #expect(RefreshPolicy.syncsSpotlight(for: .routine) == true)
        #expect(RefreshPolicy.syncsSpotlight(for: .checklist) == true)
        #expect(RefreshPolicy.syncsSpotlight(for: .setting(.spotlight)) == true)
        #expect(RefreshPolicy.syncsSpotlight(for: .dayChanged) == true)
        #expect(RefreshPolicy.syncsSpotlight(for: .imported) == true)
        #expect(RefreshPolicy.syncsSpotlight(for: .reset) == true)

        #expect(RefreshPolicy.syncsSpotlight(for: .energy) == false)
        #expect(RefreshPolicy.syncsSpotlight(for: .helper) == false)
        #expect(RefreshPolicy.syncsSpotlight(for: .reflection) == false)
        #expect(RefreshPolicy.syncsSpotlight(for: .setting(.gentleDay)) == false)
        #expect(RefreshPolicy.syncsSpotlight(for: .setting(.widgetRedaction)) == false)
        #expect(RefreshPolicy.syncsSpotlight(for: .foreground) == false)
    }

    @Test("DW-PERF-006 TabRefreshTracker reloads only stale tabs or tabs after day rollover")
    func tabRefreshTrackerReloadsOnlyStaleTabsOrAfterDayRollover() throws {
        let day1 = try LocalDay(isoString: "2026-11-10")
        let day2 = try LocalDay(isoString: "2026-11-11")

        var tracker = TabRefreshTracker()
        // Initially all tabs need reload
        for tab in DWAppTab.allCases {
            #expect(tracker.needsReload(for: tab, currentDay: day1) == true)
            #expect(tracker.consumeNeedsReload(for: tab, currentDay: day1) == true)
            #expect(tracker.needsReload(for: tab, currentDay: day1) == false)
        }

        // Switching among clean tabs on the same day requires zero reloads
        #expect(tracker.consumeNeedsReload(for: .today, currentDay: day1) == false)
        #expect(tracker.consumeNeedsReload(for: .tasks, currentDay: day1) == false)
        #expect(tracker.consumeNeedsReload(for: .prepare, currentDay: day1) == false)
        #expect(tracker.consumeNeedsReload(for: .reflect, currentDay: day1) == false)

        // Energy mutation while on .today marks .tasks stale, keeps .today fresh, leaves .prepare & .reflect clean
        tracker.recordMutation(.energy, activeTab: .today, currentDay: day1)
        #expect(tracker.needsReload(for: .today, currentDay: day1) == false)
        #expect(tracker.needsReload(for: .tasks, currentDay: day1) == true)
        #expect(tracker.needsReload(for: .prepare, currentDay: day1) == false)
        #expect(tracker.needsReload(for: .reflect, currentDay: day1) == false)
        #expect(tracker.consumeNeedsReload(for: .tasks, currentDay: day1) == true)
        #expect(tracker.consumeNeedsReload(for: .tasks, currentDay: day1) == false)

        // Reflection mutation while on .reflect marks .today stale, leaves .tasks & .prepare clean
        tracker.recordMutation(.reflection, activeTab: .reflect, currentDay: day1)
        #expect(tracker.needsReload(for: .reflect, currentDay: day1) == false)
        #expect(tracker.needsReload(for: .today, currentDay: day1) == true)
        #expect(tracker.needsReload(for: .tasks, currentDay: day1) == false)
        #expect(tracker.needsReload(for: .prepare, currentDay: day1) == false)
        #expect(tracker.consumeNeedsReload(for: .today, currentDay: day1) == true)

        // Day rollover to day2 makes every tab need reload
        for tab in DWAppTab.allCases {
            #expect(tracker.needsReload(for: tab, currentDay: day2) == true)
        }
    }
}
