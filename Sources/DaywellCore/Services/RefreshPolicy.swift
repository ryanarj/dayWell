import Foundation

public struct RefreshScope: OptionSet, Equatable, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static let today = RefreshScope(rawValue: 1 << 0)
    public static let tasks = RefreshScope(rawValue: 1 << 1)
    public static let energyHistory = RefreshScope(rawValue: 1 << 2)
    public static let routines = RefreshScope(rawValue: 1 << 3)
    public static let helpers = RefreshScope(rawValue: 1 << 4)
    public static let settings = RefreshScope(rawValue: 1 << 5)
    public static let checklists = RefreshScope(rawValue: 1 << 6)
    public static let reflections = RefreshScope(rawValue: 1 << 7)

    public static let all: RefreshScope = [
        .today,
        .tasks,
        .energyHistory,
        .routines,
        .helpers,
        .settings,
        .checklists,
        .reflections,
    ]
}

public enum DaywellSettingKey: Equatable, Sendable {
    case gentleDay
    case effortBudgetHint
    case energyReminder
    case notificationPrivacy
    case spotlight
    case widgetRedaction
    case appLock
    case onboarding
}

public enum DaywellMutation: Equatable, Sendable {
    case task
    case energy
    case routine
    case helper
    case setting(DaywellSettingKey)
    case checklist
    case reflection
    case foreground
    case dayChanged
    case imported
    case reset
}

public enum RefreshPolicy {
    public static func scope(for mutation: DaywellMutation) -> RefreshScope {
        switch mutation {
        case .task:
            return [.today, .tasks]
        case .energy:
            return [.today, .energyHistory]
        case .routine:
            return [.today, .tasks, .routines]
        case .helper:
            return [.helpers]
        case .checklist:
            return [.checklists]
        case .reflection:
            return [.reflections]
        case .setting(let key):
            switch key {
            case .gentleDay:
                return [.today]
            case .effortBudgetHint:
                return [.today, .settings]
            case .energyReminder, .notificationPrivacy, .spotlight, .widgetRedaction, .appLock, .onboarding:
                return [.settings]
            }
        case .foreground:
            return [.today, .tasks, .energyHistory]
        case .dayChanged, .imported, .reset:
            return .all
        }
    }

    public static func ensuresRoutineInstances(
        for mutation: DaywellMutation,
        lastEnsuredDay: LocalDay?,
        currentDay: LocalDay
    ) -> Bool {
        if lastEnsuredDay != currentDay {
            return true
        }
        switch mutation {
        case .routine, .dayChanged, .imported, .reset:
            return true
        case .task, .energy, .helper, .setting, .checklist, .reflection, .foreground:
            return false
        }
    }

    public static func reloadsWidgets(for mutation: DaywellMutation) -> Bool {
        switch mutation {
        case .task, .energy, .routine, .dayChanged, .imported, .reset:
            return true
        case .setting(let key):
            return key == .gentleDay || key == .widgetRedaction
        case .helper, .checklist, .reflection, .foreground:
            return false
        }
    }

    public static func syncsSpotlight(for mutation: DaywellMutation) -> Bool {
        switch mutation {
        case .task, .routine, .checklist, .dayChanged, .imported, .reset:
            return true
        case .setting(let key):
            return key == .spotlight
        case .energy, .helper, .reflection, .foreground:
            return false
        }
    }
}
