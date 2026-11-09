import Foundation
import SwiftData

public struct AppSettingsSnapshot: Equatable, Sendable {
    public let id: UUID
    public var gentleDayFor: LocalDay?
    public var effortBudgetHintEnabled: Bool
    public var bringForwardDismissedFor: LocalDay?
    public var remindersEnabled: Bool
    public var energyReminderTime: Date?
    public var notificationPrivacy: Bool
    public var appLockEnabled: Bool
    public var spotlightEnabled: Bool
    public var widgetRedaction: Bool
    public var onboardingCompleted: Bool

    public init(
        id: UUID = UUID(),
        gentleDayFor: LocalDay? = nil,
        effortBudgetHintEnabled: Bool = true,
        bringForwardDismissedFor: LocalDay? = nil,
        remindersEnabled: Bool = false,
        energyReminderTime: Date? = nil,
        notificationPrivacy: Bool = true,
        appLockEnabled: Bool = false,
        spotlightEnabled: Bool = true,
        widgetRedaction: Bool = true,
        onboardingCompleted: Bool = false
    ) {
        self.id = id
        self.gentleDayFor = gentleDayFor
        self.effortBudgetHintEnabled = effortBudgetHintEnabled
        self.bringForwardDismissedFor = bringForwardDismissedFor
        self.remindersEnabled = remindersEnabled
        self.energyReminderTime = energyReminderTime
        self.notificationPrivacy = notificationPrivacy
        self.appLockEnabled = appLockEnabled
        self.spotlightEnabled = spotlightEnabled
        self.widgetRedaction = widgetRedaction
        self.onboardingCompleted = onboardingCompleted
    }
}

@MainActor
public protocol SettingsRepositoryProtocol {
    func settings() throws -> AppSettingsSnapshot
    @discardableResult
    func update(_ mutation: (inout AppSettingsSnapshot) -> Void) throws -> AppSettingsSnapshot
}

@MainActor
public final class SwiftDataSettingsRepository: SettingsRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func settings() throws -> AppSettingsSnapshot {
        let entity = try fetchOrCreateEntity()
        return snapshot(from: entity)
    }

    @discardableResult
    public func update(_ mutation: (inout AppSettingsSnapshot) -> Void) throws -> AppSettingsSnapshot {
        let entity = try fetchOrCreateEntity()
        var current = snapshot(from: entity)
        mutation(&current)
        entity.gentleLocalDay = current.gentleDayFor
        entity.effortBudgetHintEnabled = current.effortBudgetHintEnabled
        entity.bringForwardDismissedLocalDay = current.bringForwardDismissedFor
        entity.remindersEnabled = current.remindersEnabled
        entity.energyReminderTime = current.energyReminderTime
        entity.notificationPrivacy = current.notificationPrivacy
        entity.appLockEnabled = current.appLockEnabled
        entity.spotlightEnabled = current.spotlightEnabled
        entity.widgetRedaction = current.widgetRedaction
        entity.onboardingCompleted = current.onboardingCompleted
        try context.save()
        return snapshot(from: entity)
    }

    private func fetchOrCreateEntity() throws -> AppSettings {
        let descriptor = FetchDescriptor<AppSettings>()
        if let existing = try context.fetch(descriptor).first {
            return existing
        }
        let created = AppSettings()
        context.insert(created)
        try context.save()
        return created
    }

    private func snapshot(from entity: AppSettings) -> AppSettingsSnapshot {
        AppSettingsSnapshot(
            id: entity.id,
            gentleDayFor: entity.gentleLocalDay,
            effortBudgetHintEnabled: entity.effortBudgetHintEnabled,
            bringForwardDismissedFor: entity.bringForwardDismissedLocalDay,
            remindersEnabled: entity.remindersEnabled,
            energyReminderTime: entity.energyReminderTime,
            notificationPrivacy: entity.notificationPrivacy,
            appLockEnabled: entity.appLockEnabled,
            spotlightEnabled: entity.spotlightEnabled,
            widgetRedaction: entity.widgetRedaction,
            onboardingCompleted: entity.onboardingCompleted
        )
    }
}
