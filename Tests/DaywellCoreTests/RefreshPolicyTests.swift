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
}
