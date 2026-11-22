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

public struct TabRefreshTracker: Equatable, Sendable {
    private var staleTabs: Set<DWAppTab>
    private var loadedDayByTab: [DWAppTab: LocalDay]

    public init(initiallyStale: Set<DWAppTab> = Set(DWAppTab.allCases)) {
        self.staleTabs = initiallyStale
        self.loadedDayByTab = [:]
    }

    public static func affectedTabs(for mutation: DaywellMutation) -> Set<DWAppTab> {
        switch mutation {
        case .task, .routine:
            return [.today, .tasks, .prepare]
        case .energy:
            return [.today, .tasks]
        case .helper:
            return [.prepare]
        case .checklist:
            return [.today, .prepare]
        case .reflection:
            return [.today, .reflect]
        case .setting(let key):
            switch key {
            case .gentleDay, .effortBudgetHint:
                return [.today, .tasks]
            case .energyReminder, .notificationPrivacy, .spotlight, .widgetRedaction, .appLock, .onboarding:
                return [.today]
            }
        case .foreground, .dayChanged, .imported, .reset:
            return Set(DWAppTab.allCases)
        }
    }

    public mutating func recordMutation(
        _ mutation: DaywellMutation,
        activeTab: DWAppTab? = nil,
        currentDay: LocalDay? = nil
    ) {
        let affected = Self.affectedTabs(for: mutation)
        staleTabs.formUnion(affected)
        if let activeTab, let currentDay, affected.contains(activeTab) {
            staleTabs.remove(activeTab)
            loadedDayByTab[activeTab] = currentDay
        }
    }

    public func needsReload(for tab: DWAppTab, currentDay: LocalDay) -> Bool {
        staleTabs.contains(tab) || loadedDayByTab[tab] != currentDay
    }

    @discardableResult
    public mutating func consumeNeedsReload(for tab: DWAppTab, currentDay: LocalDay) -> Bool {
        let shouldReload = needsReload(for: tab, currentDay: currentDay)
        staleTabs.remove(tab)
        loadedDayByTab[tab] = currentDay
        return shouldReload
    }

    public mutating func markLoaded(_ tab: DWAppTab, on day: LocalDay) {
        staleTabs.remove(tab)
        loadedDayByTab[tab] = day
    }
}
