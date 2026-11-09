import Foundation
import UserNotifications

public enum NotificationTrigger: Equatable, Sendable {
    case daily(hour: Int, minute: Int)
    case once(Date)
}

public struct ScheduledNotificationRequest: Equatable, Sendable, Identifiable {
    public var id: String { identifier }
    public let identifier: String
    public let title: String
    public let body: String
    public let trigger: NotificationTrigger

    public init(
        identifier: String,
        title: String = "Daywell",
        body: String,
        trigger: NotificationTrigger
    ) {
        self.identifier = identifier
        self.title = title
        self.body = body
        self.trigger = trigger
    }
}

@MainActor
public protocol NotificationSchedulerProtocol: AnyObject {
    var authorizationRequestCount: Int { get }
    @discardableResult
    func requestAuthorization() -> Bool
    func schedule(_ request: ScheduledNotificationRequest)
    func cancel(identifier: String)
    func cancelAll()
    func scheduledRequests() -> [ScheduledNotificationRequest]
}

@MainActor
public final class InMemoryNotificationScheduler: NotificationSchedulerProtocol {
    public private(set) var authorizationRequestCount: Int = 0
    public var authorizationGranted: Bool
    private var requestsByID: [String: ScheduledNotificationRequest] = [:]

    public init(authorizationGranted: Bool = true) {
        self.authorizationGranted = authorizationGranted
    }

    @discardableResult
    public func requestAuthorization() -> Bool {
        authorizationRequestCount += 1
        return authorizationGranted
    }

    public func schedule(_ request: ScheduledNotificationRequest) {
        guard authorizationGranted else { return }
        requestsByID[request.identifier] = request
    }

    public func cancel(identifier: String) {
        requestsByID.removeValue(forKey: identifier)
    }

    public func cancelAll() {
        requestsByID.removeAll()
    }

    public func scheduledRequests() -> [ScheduledNotificationRequest] {
        requestsByID.values.sorted { $0.identifier < $1.identifier }
    }
}

@MainActor
public final class UserNotificationScheduler: NotificationSchedulerProtocol {
    public private(set) var authorizationRequestCount: Int = 0
    private var mirroredRequests: [String: ScheduledNotificationRequest] = [:]
    private let calendar: Calendar

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    @discardableResult
    public func requestAuthorization() -> Bool {
        authorizationRequestCount += 1
        guard Bundle.main.bundleIdentifier != nil else { return true }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        return true
    }

    public func schedule(_ request: ScheduledNotificationRequest) {
        mirroredRequests[request.identifier] = request
        guard Bundle.main.bundleIdentifier != nil else { return }

        let content = UNMutableNotificationContent()
        content.title = request.title
        content.body = request.body
        content.sound = .default

        let unTrigger: UNNotificationTrigger
        switch request.trigger {
        case .daily(let hour, let minute):
            var components = DateComponents()
            components.hour = hour
            components.minute = minute
            unTrigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        case .once(let date):
            let components = calendar.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: date
            )
            unTrigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        }

        let unRequest = UNNotificationRequest(
            identifier: request.identifier,
            content: content,
            trigger: unTrigger
        )
        UNUserNotificationCenter.current().add(unRequest, withCompletionHandler: nil)
    }

    public func cancel(identifier: String) {
        mirroredRequests.removeValue(forKey: identifier)
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    public func cancelAll() {
        mirroredRequests.removeAll()
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    public func scheduledRequests() -> [ScheduledNotificationRequest] {
        mirroredRequests.values.sorted { $0.identifier < $1.identifier }
    }
}

public struct ReminderSettingsSnapshot: Equatable, Sendable {
    public let isEnergyReminderEnabled: Bool
    public let energyReminderTime: Date?
    public let showDetailsInNotifications: Bool

    public init(
        isEnergyReminderEnabled: Bool,
        energyReminderTime: Date?,
        showDetailsInNotifications: Bool
    ) {
        self.isEnergyReminderEnabled = isEnergyReminderEnabled
        self.energyReminderTime = energyReminderTime
        self.showDetailsInNotifications = showDetailsInNotifications
    }
}

@MainActor
public final class ReminderService {
    public static let energyReminderIdentifier = "daywell.energy.daily"
    public static let genericNotificationBody = "A gentle reminder from Daywell."
    public static let detailedEnergyNotificationBody = "How much room do you have today?"

    public static func taskReminderIdentifier(for taskID: UUID) -> String {
        "daywell.task.\(taskID.uuidString)"
    }

    private let settingsRepository: any SettingsRepositoryProtocol
    private let taskRepository: any TaskRepositoryProtocol
    private let scheduler: any NotificationSchedulerProtocol
    private let calendar: Calendar

    public init(
        settingsRepository: any SettingsRepositoryProtocol,
        taskRepository: any TaskRepositoryProtocol,
        scheduler: any NotificationSchedulerProtocol,
        calendar: Calendar = .current
    ) {
        self.settingsRepository = settingsRepository
        self.taskRepository = taskRepository
        self.scheduler = scheduler
        self.calendar = calendar
        // DW-REM-001: Never request permission or schedule notifications on init.
    }

    public func reminderSettings() throws -> ReminderSettingsSnapshot {
        let settings = try settingsRepository.settings()
        return ReminderSettingsSnapshot(
            isEnergyReminderEnabled: settings.remindersEnabled,
            energyReminderTime: settings.energyReminderTime,
            showDetailsInNotifications: !settings.notificationPrivacy
        )
    }

    public func setEnergyReminder(enabled: Bool, time: Date) throws {
        let updated = try settingsRepository.update { settings in
            settings.remindersEnabled = enabled
            settings.energyReminderTime = time
        }

        if enabled {
            _ = scheduler.requestAuthorization()
            scheduleEnergyNotification(
                time: time,
                showDetails: !updated.notificationPrivacy
            )
        } else {
            scheduler.cancel(identifier: Self.energyReminderIdentifier)
        }
    }

    public func setShowDetailsInNotifications(_ showDetails: Bool) throws {
        let updated = try settingsRepository.update { settings in
            settings.notificationPrivacy = !showDetails
        }

        // Refresh scheduled notifications to match the new privacy preference
        if updated.remindersEnabled, let reminderTime = updated.energyReminderTime {
            scheduleEnergyNotification(time: reminderTime, showDetails: showDetails)
        }

        let allTasks = try taskRepository.fetchAll()
        for task in allTasks where !task.isCompleted {
            if let reminderAt = task.reminderAt {
                scheduleTaskNotification(
                    taskID: task.id,
                    title: task.title,
                    reminderAt: reminderAt,
                    showDetails: showDetails
                )
            }
        }
    }

    public func syncTaskReminder(for task: TaskItemSnapshot) throws {
        let identifier = Self.taskReminderIdentifier(for: task.id)
        guard !task.isCompleted, let reminderAt = task.reminderAt else {
            scheduler.cancel(identifier: identifier)
            return
        }

        _ = scheduler.requestAuthorization()
        let settings = try settingsRepository.settings()
        scheduleTaskNotification(
            taskID: task.id,
            title: task.title,
            reminderAt: reminderAt,
            showDetails: !settings.notificationPrivacy
        )
    }

    public func cancelTaskReminder(taskID: UUID) {
        scheduler.cancel(identifier: Self.taskReminderIdentifier(for: taskID))
    }

    public static func notificationBody(
        forTaskTitle taskTitle: String,
        showDetails: Bool
    ) -> String {
        showDetails ? taskTitle : genericNotificationBody
    }

    private func scheduleEnergyNotification(time: Date, showDetails: Bool) {
        let hour = calendar.component(.hour, from: time)
        let minute = calendar.component(.minute, from: time)
        let body = showDetails ? Self.detailedEnergyNotificationBody : Self.genericNotificationBody
        let request = ScheduledNotificationRequest(
            identifier: Self.energyReminderIdentifier,
            body: body,
            trigger: .daily(hour: hour, minute: minute)
        )
        scheduler.schedule(request)
    }

    private func scheduleTaskNotification(
        taskID: UUID,
        title: String,
        reminderAt: Date,
        showDetails: Bool
    ) {
        let body = Self.notificationBody(forTaskTitle: title, showDetails: showDetails)
        let request = ScheduledNotificationRequest(
            identifier: Self.taskReminderIdentifier(for: taskID),
            body: body,
            trigger: .once(reminderAt)
        )
        scheduler.schedule(request)
    }
}
