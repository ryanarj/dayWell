import AppIntents
import Foundation
import SwiftData

public enum DaywellIntentDependencies {
    @MainActor
    public static var makeService: () throws -> DaywellIntentService = {
        let state = DaywellStore.openWithRecovery()
        guard case .ready(let container) = state else {
            throw DaywellStoreError.invalidStoreFile
        }
        return DaywellIntentService(context: container.mainContext)
    }
}

public struct AddTaskIntent: AppIntent {
    public static let title: LocalizedStringResource = "Add a task to Daywell"
    public static let description = IntentDescription("Creates a new task in Daywell.")

    @Parameter(title: "Task title")
    public var title: String

    @Parameter(title: "Date")
    public var date: Date?

    public init() {}

    public init(title: String, date: Date? = nil) {
        self.title = title
        self.date = date
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try DaywellIntentDependencies.makeService()
        let task = try service.addTask(title: title, scheduledDate: date)
        return .result(dialog: "Added \"\(task.title)\" to Daywell.")
    }
}

public struct SetEnergyIntent: AppIntent {
    public static let title: LocalizedStringResource = "Set Daywell energy"
    public static let description = IntentDescription("Records today's energy level in Daywell (1 to 5).")

    @Parameter(title: "Energy Level")
    public var level: Int

    public init() {}

    public init(level: Int) {
        self.level = level
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try DaywellIntentDependencies.makeService()
        let entry = try service.setEnergy(level: level)
        return .result(dialog: "Set today's energy to \(entry.level).")
    }
}

public struct TodaySummaryIntent: AppIntent {
    public static let title: LocalizedStringResource = "What's on today in Daywell?"
    public static let description = IntentDescription("Returns a summary of today's energy and scheduled tasks.")

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try DaywellIntentDependencies.makeService()
        let summary = try service.todaySummary()
        return .result(dialog: "\(summary)")
    }
}

public struct CompleteTaskIntent: AppIntent {
    public static let title: LocalizedStringResource = "Complete task in Daywell"
    public static let description = IntentDescription("Marks a Daywell task as completed.")

    @Parameter(title: "Task ID")
    public var taskId: String

    public init() {}

    public init(taskId: UUID) {
        self.taskId = taskId.uuidString
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: taskId) else {
            return .result()
        }
        let service = try DaywellIntentDependencies.makeService()
        _ = try service.completeTask(id: uuid)
        return .result()
    }
}

public struct DaywellAppShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: AddTaskIntent(),
            phrases: [
                "Add a task to \(.applicationName)"
            ],
            shortTitle: "Add Task",
            systemImageName: "plus.circle"
        )
        AppShortcut(
            intent: SetEnergyIntent(),
            phrases: [
                "Set my \(.applicationName) energy to \(\.$level)"
            ],
            shortTitle: "Set Energy",
            systemImageName: "bolt.heart"
        )
        AppShortcut(
            intent: TodaySummaryIntent(),
            phrases: [
                "What's on today in \(.applicationName)?"
            ],
            shortTitle: "Today's Summary",
            systemImageName: "sun.max"
        )
    }
}
