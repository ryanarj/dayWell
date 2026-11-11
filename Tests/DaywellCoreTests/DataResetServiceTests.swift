import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-PRIV-006 Delete all my data")
struct DataResetServiceTests {

    private final class MockSpotlightClient: SpotlightIndexClientProtocol, @unchecked Sendable {
        var didDeleteAll = false
        func index(items: [SpotlightItem]) throws {}
        func delete(identifiers: [String]) throws {}
        func deleteAll() throws {
            didDeleteAll = true
        }
    }

    @MainActor
    private func makeContext() throws -> (ModelContainer, ModelContext) {
        let container = try DaywellStore.make(inMemory: true)
        return (container, container.mainContext)
    }

    @Test("DW-PRIV-006 Reset deletes all entities, clears spotlight, cancels notifications, resets onboarding")
    @MainActor
    func resetDeletesAllDataAndResetsState() throws {
        let (container, context) = try makeContext()
        _ = container
        let today = try LocalDay(isoString: "2026-11-10")

        // Seed data across models
        context.insert(TaskItem(title: "Important errand", scheduledDay: today))
        context.insert(EnergyEntry(day: today, level: 3))
        context.insert(Reflection(day: today, wentWell: "Everything"))
        context.insert(Routine(title: "Daily stretch", weekdays: [.monday]))
        context.insert(HelperRequest(title: "Pick up meds", category: .errands))
        let checklist = Checklist(title: "Trip prep")
        checklist.items.append(ChecklistItem(title: "Passport", sortOrder: 0))
        context.insert(checklist)

        let settingsRepo = SwiftDataSettingsRepository(context: context)
        try settingsRepo.update { settings in
            settings.onboardingCompleted = true
            settings.appLockEnabled = true
            settings.remindersEnabled = true
        }
        try context.save()

        let notificationScheduler = InMemoryNotificationScheduler(authorizationGranted: true)
        notificationScheduler.schedule(ScheduledNotificationRequest(
            identifier: "task-test",
            title: "Task reminder",
            body: "Do this",
            trigger: .once(Date())
        ))
        #expect(notificationScheduler.scheduledRequests().count == 1)

        let spotlightClient = MockSpotlightClient()
        final class ReloadTracker: @unchecked Sendable {
            var reloaded = false
        }
        let tracker = ReloadTracker()

        let resetService = DataResetService(
            context: context,
            settingsRepository: settingsRepo,
            notificationScheduler: notificationScheduler,
            spotlightClient: spotlightClient,
            onWidgetsReload: {
                tracker.reloaded = true
            }
        )

        try resetService.resetAllData()

        // 1. Entities are deleted
        #expect(try context.fetch(FetchDescriptor<TaskItem>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<EnergyEntry>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Reflection>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Routine>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<HelperRequest>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Checklist>()).isEmpty)
        #expect(try context.fetch(FetchDescriptor<ChecklistItem>()).isEmpty)

        // 2. Settings reset
        let currentSettings = try settingsRepo.settings()
        #expect(currentSettings.onboardingCompleted == false)
        #expect(currentSettings.appLockEnabled == false)
        #expect(currentSettings.remindersEnabled == false)

        // 3. Notifications cancelled
        #expect(notificationScheduler.scheduledRequests().isEmpty)

        // 4. Spotlight wiped
        #expect(spotlightClient.didDeleteAll == true)

        // 5. Widgets reloaded
        #expect(tracker.reloaded == true)
    }
}
