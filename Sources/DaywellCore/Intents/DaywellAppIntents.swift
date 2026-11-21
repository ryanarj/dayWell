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

public enum EnergyLevelChoice: Int, AppEnum, Sendable {
    case resting = 1
    case low = 2
    case some = 3
    case good = 4
    case bright = 5

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Energy Level"

    public static let caseDisplayRepresentations: [EnergyLevelChoice: DisplayRepresentation] = [
        .resting: DisplayRepresentation(title: "1", subtitle: "Resting"),
        .low: DisplayRepresentation(title: "2", subtitle: "Low"),
        .some: DisplayRepresentation(title: "3", subtitle: "Some"),
        .good: DisplayRepresentation(title: "4", subtitle: "Good"),
        .bright: DisplayRepresentation(title: "5", subtitle: "Bright")
    ]
}

public struct SetEnergyIntent: AppIntent {
    public static let title: LocalizedStringResource = "Set Daywell energy"
    public static let description = IntentDescription("Records today's energy level in Daywell (1 to 5).")

    @Parameter(title: "Energy Level")
    public var level: EnergyLevelChoice

    public init() {
        self.level = .some
    }

    public init(level: Int) {
        self.level = EnergyLevelChoice(rawValue: level) ?? .some
    }

    public init(choice: EnergyLevelChoice) {
        self.level = choice
    }

    @MainActor
    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try DaywellIntentDependencies.makeService()
        let entry = try service.setEnergy(level: level.rawValue)
        return .result(dialog: "Set today's energy to \(entry.level).")
    }
}

public struct OpenEnergyCheckInIntent: AppIntent {
    public static let title: LocalizedStringResource = "Check in with Daywell energy"
    public static let description = IntentDescription("Opens Daywell to today's energy check-in.")
    public static let openAppWhenRun: Bool = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        DaywellRouteBridge.shared.enqueue(.energy)
        return .result()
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
