import Foundation
import SwiftData

@MainActor
public final class DataResetService: Sendable {
    private let context: ModelContext
    private let settingsRepository: SettingsRepositoryProtocol
    private let notificationScheduler: NotificationSchedulerProtocol?
    private let spotlightClient: SpotlightIndexClientProtocol?
    private let onWidgetsReload: (@MainActor () -> Void)?

    public init(
        context: ModelContext,
        settingsRepository: SettingsRepositoryProtocol,
        notificationScheduler: NotificationSchedulerProtocol? = nil,
        spotlightClient: SpotlightIndexClientProtocol? = nil,
        onWidgetsReload: (@MainActor () -> Void)? = nil
    ) {
        self.context = context
        self.settingsRepository = settingsRepository
        self.notificationScheduler = notificationScheduler
        self.spotlightClient = spotlightClient
        self.onWidgetsReload = onWidgetsReload
    }

    public func resetAllData() throws {
        // 1. Delete all user data entities
        for item in try context.fetch(FetchDescriptor<TaskItem>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<EnergyEntry>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<Reflection>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<Routine>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<HelperRequest>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<ChecklistRun>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<ChecklistItem>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<Checklist>()) { context.delete(item) }

        // 2. Reset settings to pristine default state
        try settingsRepository.update { settings in
            settings.gentleDayFor = nil
            settings.effortBudgetHintEnabled = true
            settings.bringForwardDismissedFor = nil
            settings.remindersEnabled = false
            settings.energyReminderTime = nil
            settings.notificationPrivacy = true
            settings.appLockEnabled = false
            settings.spotlightEnabled = true
            settings.widgetRedaction = true
            settings.onboardingCompleted = false
        }

        try context.save()

        // 3. Clear all scheduled notifications
        notificationScheduler?.cancelAll()

        // 4. Clear Spotlight index
        try spotlightClient?.deleteAll()

        // 5. Reload widgets
        onWidgetsReload?()
    }
}
