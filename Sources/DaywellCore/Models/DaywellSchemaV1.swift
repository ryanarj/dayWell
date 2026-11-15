import Foundation
import SwiftData

public enum TaskPriority: String, Codable, CaseIterable, Sendable {
    case essential
    case optional
    case canWait

    public var displayTitle: String {
        switch self {
        case .essential: "Essential"
        case .optional: "Optional"
        case .canWait: "Can wait"
        }
    }
}

public enum RoutineWeekday: Int, Codable, CaseIterable, Sendable, Comparable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    public var id: Int { rawValue }

    public static func < (lhs: RoutineWeekday, rhs: RoutineWeekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var shortLabel: String {
        switch self {
        case .sunday: "Sun"
        case .monday: "Mon"
        case .tuesday: "Tue"
        case .wednesday: "Wed"
        case .thursday: "Thu"
        case .friday: "Fri"
        case .saturday: "Sat"
        }
    }

    public var displayName: String {
        switch self {
        case .sunday: "Sunday"
        case .monday: "Monday"
        case .tuesday: "Tuesday"
        case .wednesday: "Wednesday"
        case .thursday: "Thursday"
        case .friday: "Friday"
        case .saturday: "Saturday"
        }
    }

    public static var everyDay: Set<RoutineWeekday> {
        Set(allCases)
    }

    public static var weekdays: Set<RoutineWeekday> {
        [.monday, .tuesday, .wednesday, .thursday, .friday]
    }

    public static var weekends: Set<RoutineWeekday> {
        [.saturday, .sunday]
    }

    public static func from(day: LocalDay, calendar: Calendar = .current) -> RoutineWeekday {
        let date = day.startDate(in: calendar)
        let weekdayComponent = calendar.component(.weekday, from: date)
        return RoutineWeekday(rawValue: weekdayComponent) ?? .monday
    }
}

public enum HelperCategory: String, Codable, CaseIterable, Sendable, Identifiable {
    case meals
    case rides
    case errands
    case company
    case household
    case other

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .meals: "Meals"
        case .rides: "Rides"
        case .errands: "Errands"
        case .company: "Company"
        case .household: "Household"
        case .other: "Other"
        }
    }

    public var systemImage: String {
        switch self {
        case .meals: "fork.knife"
        case .rides: "car"
        case .errands: "bag"
        case .company: "person.2"
        case .household: "house"
        case .other: "heart.text.square"
        }
    }
}

public enum ChecklistTemplateKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case treatmentDay
    case appointment
    case groceries
    case restDay

    public var id: String { rawValue }

    public var displayTitle: String {
        switch self {
        case .treatmentDay: "Treatment day"
        case .appointment: "Appointment"
        case .groceries: "Groceries"
        case .restDay: "Rest day"
        }
    }

    public var defaultSummary: String {
        switch self {
        case .treatmentDay: "Comforts and essentials for a smoother visit."
        case .appointment: "Notes and practical items to bring along."
        case .groceries: "Simple staples for easy meals at home."
        case .restDay: "A few small comforts within arm's reach."
        }
    }

    public var defaultItems: [String] {
        switch self {
        case .treatmentDay:
            [
                "Refillable water bottle",
                "Warm socks or cardigan",
                "Phone charger and headphones",
                "Easy snacks or mints",
                "Insurance card and ID",
            ]
        case .appointment:
            [
                "Questions to ask today",
                "Current medication list",
                "Notebook or notes app ready",
                "Water bottle",
            ]
        case .groceries:
            [
                "Broth or gentle soup",
                "Oatmeal or toast",
                "Fresh fruit or berries",
                "Herbal tea or electrolyte drink",
                "Easy protein snack",
            ]
        case .restDay:
            [
                "Fresh glass of water nearby",
                "Comfortable blanket and pillow",
                "Phone charger next to the bed or couch",
                "Something light to eat when ready",
            ]
        }
    }
}

public enum DaywellSchemaV1: VersionedSchema {
    public static var versionIdentifier: Schema.Version {
        Schema.Version(1, 0, 0)
    }

    public static var models: [any PersistentModel.Type] {
        [
            TaskItem.self,
            EnergyEntry.self,
            AppSettings.self,
        ]
    }

    @Model
    public final class TaskItem {
        #Index<TaskItem>([\.scheduledDay])

        @Attribute(.unique) public var id: UUID
        public var title: String
        public var notes: String?
        public var priorityRaw: String
        public var effort: Int
        public var scheduledDay: String?
        public var isCompleted: Bool
        public var completedAt: Date?
        public var reminderAt: Date?
        public var routineID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        public var priority: TaskPriority {
            get { TaskPriority(rawValue: priorityRaw) ?? .optional }
            set { priorityRaw = newValue.rawValue }
        }

        public var scheduledLocalDay: LocalDay? {
            get {
                guard let scheduledDay else { return nil }
                return try? LocalDay(isoString: scheduledDay)
            }
            set {
                scheduledDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            notes: String? = nil,
            priority: TaskPriority = .optional,
            effort: Int = 2,
            scheduledDay: LocalDay? = nil,
            isCompleted: Bool = false,
            completedAt: Date? = nil,
            reminderAt: Date? = nil,
            routineID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.notes = notes
            self.priorityRaw = priority.rawValue
            self.effort = effort
            self.scheduledDay = scheduledDay?.rawValue
            self.isCompleted = isCompleted
            self.completedAt = completedAt
            self.reminderAt = reminderAt
            self.routineID = routineID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class EnergyEntry {
        #Unique<EnergyEntry>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var level: Int
        public var note: String?
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            level: Int,
            note: String? = nil,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.level = level
            self.note = note
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class AppSettings {
        @Attribute(.unique) public var id: UUID
        public var gentleDayFor: String?
        public var remindersEnabled: Bool
        public var energyReminderTime: Date?
        public var notificationPrivacy: Bool
        public var appLockEnabled: Bool
        public var spotlightEnabled: Bool
        public var widgetRedaction: Bool
        public var onboardingCompleted: Bool

        public var gentleLocalDay: LocalDay? {
            get {
                guard let gentleDayFor else { return nil }
                return try? LocalDay(isoString: gentleDayFor)
            }
            set {
                gentleDayFor = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            gentleDayFor: LocalDay? = nil,
            remindersEnabled: Bool = false,
            energyReminderTime: Date? = nil,
            notificationPrivacy: Bool = true,
            appLockEnabled: Bool = false,
            spotlightEnabled: Bool = true,
            widgetRedaction: Bool = true,
            onboardingCompleted: Bool = false
        ) {
            self.id = id
            self.gentleDayFor = gentleDayFor?.rawValue
            self.remindersEnabled = remindersEnabled
            self.energyReminderTime = energyReminderTime
            self.notificationPrivacy = notificationPrivacy
            self.appLockEnabled = appLockEnabled
            self.spotlightEnabled = spotlightEnabled
            self.widgetRedaction = widgetRedaction
            self.onboardingCompleted = onboardingCompleted
        }
    }
}

public enum DaywellSchemaV1_1: VersionedSchema {
    public static var versionIdentifier: Schema.Version {
        Schema.Version(1, 1, 0)
    }

    public static var models: [any PersistentModel.Type] {
        [
            TaskItem.self,
            EnergyEntry.self,
            AppSettings.self,
        ]
    }

    @Model
    public final class TaskItem {
        #Index<TaskItem>([\.scheduledDay])

        @Attribute(.unique) public var id: UUID
        public var title: String
        public var notes: String?
        public var priorityRaw: String
        public var effort: Int
        public var scheduledDay: String?
        public var isCompleted: Bool
        public var completedAt: Date?
        public var reminderAt: Date?
        public var routineID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        public var priority: TaskPriority {
            get { TaskPriority(rawValue: priorityRaw) ?? .optional }
            set { priorityRaw = newValue.rawValue }
        }

        public var scheduledLocalDay: LocalDay? {
            get {
                guard let scheduledDay else { return nil }
                return try? LocalDay(isoString: scheduledDay)
            }
            set {
                scheduledDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            notes: String? = nil,
            priority: TaskPriority = .optional,
            effort: Int = 2,
            scheduledDay: LocalDay? = nil,
            isCompleted: Bool = false,
            completedAt: Date? = nil,
            reminderAt: Date? = nil,
            routineID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.notes = notes
            self.priorityRaw = priority.rawValue
            self.effort = effort
            self.scheduledDay = scheduledDay?.rawValue
            self.isCompleted = isCompleted
            self.completedAt = completedAt
            self.reminderAt = reminderAt
            self.routineID = routineID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class EnergyEntry {
        #Unique<EnergyEntry>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var level: Int
        public var note: String?
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            level: Int,
            note: String? = nil,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.level = level
            self.note = note
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class AppSettings {
        @Attribute(.unique) public var id: UUID
        public var gentleDayFor: String?
        public var effortBudgetHintEnabled: Bool = true
        public var bringForwardDismissedFor: String?
        public var remindersEnabled: Bool
        public var energyReminderTime: Date?
        public var notificationPrivacy: Bool
        public var appLockEnabled: Bool
        public var spotlightEnabled: Bool
        public var widgetRedaction: Bool
        public var onboardingCompleted: Bool

        public var gentleLocalDay: LocalDay? {
            get {
                guard let gentleDayFor else { return nil }
                return try? LocalDay(isoString: gentleDayFor)
            }
            set {
                gentleDayFor = newValue?.rawValue
            }
        }

        public var bringForwardDismissedLocalDay: LocalDay? {
            get {
                guard let bringForwardDismissedFor else { return nil }
                return try? LocalDay(isoString: bringForwardDismissedFor)
            }
            set {
                bringForwardDismissedFor = newValue?.rawValue
            }
        }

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
            self.gentleDayFor = gentleDayFor?.rawValue
            self.effortBudgetHintEnabled = effortBudgetHintEnabled
            self.bringForwardDismissedFor = bringForwardDismissedFor?.rawValue
            self.remindersEnabled = remindersEnabled
            self.energyReminderTime = energyReminderTime
            self.notificationPrivacy = notificationPrivacy
            self.appLockEnabled = appLockEnabled
            self.spotlightEnabled = spotlightEnabled
            self.widgetRedaction = widgetRedaction
            self.onboardingCompleted = onboardingCompleted
        }
    }
}

public enum DaywellSchemaV2: VersionedSchema {
    public static var versionIdentifier: Schema.Version {
        Schema.Version(2, 0, 0)
    }

    public static var models: [any PersistentModel.Type] {
        [
            TaskItem.self,
            EnergyEntry.self,
            Checklist.self,
            ChecklistItem.self,
            ChecklistRun.self,
            AppSettings.self,
        ]
    }

    @Model
    public final class TaskItem {
        #Index<TaskItem>([\.scheduledDay])

        @Attribute(.unique) public var id: UUID
        public var title: String
        public var notes: String?
        public var priorityRaw: String
        public var effort: Int
        public var scheduledDay: String?
        public var isCompleted: Bool
        public var completedAt: Date?
        public var reminderAt: Date?
        public var routineID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        public var priority: TaskPriority {
            get { TaskPriority(rawValue: priorityRaw) ?? .optional }
            set { priorityRaw = newValue.rawValue }
        }

        public var scheduledLocalDay: LocalDay? {
            get {
                guard let scheduledDay else { return nil }
                return try? LocalDay(isoString: scheduledDay)
            }
            set {
                scheduledDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            notes: String? = nil,
            priority: TaskPriority = .optional,
            effort: Int = 2,
            scheduledDay: LocalDay? = nil,
            isCompleted: Bool = false,
            completedAt: Date? = nil,
            reminderAt: Date? = nil,
            routineID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.notes = notes
            self.priorityRaw = priority.rawValue
            self.effort = effort
            self.scheduledDay = scheduledDay?.rawValue
            self.isCompleted = isCompleted
            self.completedAt = completedAt
            self.reminderAt = reminderAt
            self.routineID = routineID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class EnergyEntry {
        #Unique<EnergyEntry>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var level: Int
        public var note: String?
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            level: Int,
            note: String? = nil,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.level = level
            self.note = note
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class Checklist {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var summary: String?
        public var templateKindRaw: String?
        public var linkedDay: String?
        public var linkedTaskID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        @Relationship(deleteRule: .cascade, inverse: \ChecklistItem.checklist)
        public var items: [ChecklistItem] = []

        @Relationship(deleteRule: .cascade, inverse: \ChecklistRun.checklist)
        public var runs: [ChecklistRun] = []

        public var templateKind: ChecklistTemplateKind? {
            get {
                guard let templateKindRaw else { return nil }
                return ChecklistTemplateKind(rawValue: templateKindRaw)
            }
            set {
                templateKindRaw = newValue?.rawValue
            }
        }

        public var linkedLocalDay: LocalDay? {
            get {
                guard let linkedDay else { return nil }
                return try? LocalDay(isoString: linkedDay)
            }
            set {
                linkedDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            summary: String? = nil,
            templateKind: ChecklistTemplateKind? = nil,
            linkedDay: LocalDay? = nil,
            linkedTaskID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.summary = summary
            self.templateKindRaw = templateKind?.rawValue
            self.linkedDay = linkedDay?.rawValue
            self.linkedTaskID = linkedTaskID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class ChecklistItem {
        @Attribute(.unique) public var id: UUID
        public var checklist: Checklist?
        public var title: String
        public var sortOrder: Int

        public init(
            id: UUID = UUID(),
            checklist: Checklist? = nil,
            title: String,
            sortOrder: Int
        ) {
            self.id = id
            self.checklist = checklist
            self.title = title
            self.sortOrder = sortOrder
        }
    }

    @Model
    public final class ChecklistRun {
        @Attribute(.unique) public var id: UUID
        public var checklist: Checklist?
        public var day: String?
        public var linkedTaskID: UUID?
        public var checkedItemIDs: [UUID]
        public var startedAt: Date
        public var finishedAt: Date?

        public var localDay: LocalDay? {
            get {
                guard let day else { return nil }
                return try? LocalDay(isoString: day)
            }
            set {
                day = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            checklist: Checklist? = nil,
            day: LocalDay? = nil,
            linkedTaskID: UUID? = nil,
            checkedItemIDs: [UUID] = [],
            startedAt: Date = Date(),
            finishedAt: Date? = nil
        ) {
            self.id = id
            self.checklist = checklist
            self.day = day?.rawValue
            self.linkedTaskID = linkedTaskID
            self.checkedItemIDs = checkedItemIDs
            self.startedAt = startedAt
            self.finishedAt = finishedAt
        }
    }

    @Model
    public final class AppSettings {
        @Attribute(.unique) public var id: UUID
        public var gentleDayFor: String?
        public var effortBudgetHintEnabled: Bool = true
        public var bringForwardDismissedFor: String?
        public var remindersEnabled: Bool
        public var energyReminderTime: Date?
        public var notificationPrivacy: Bool
        public var appLockEnabled: Bool
        public var spotlightEnabled: Bool
        public var widgetRedaction: Bool
        public var onboardingCompleted: Bool

        public var gentleLocalDay: LocalDay? {
            get {
                guard let gentleDayFor else { return nil }
                return try? LocalDay(isoString: gentleDayFor)
            }
            set {
                gentleDayFor = newValue?.rawValue
            }
        }

        public var bringForwardDismissedLocalDay: LocalDay? {
            get {
                guard let bringForwardDismissedFor else { return nil }
                return try? LocalDay(isoString: bringForwardDismissedFor)
            }
            set {
                bringForwardDismissedFor = newValue?.rawValue
            }
        }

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
            self.gentleDayFor = gentleDayFor?.rawValue
            self.effortBudgetHintEnabled = effortBudgetHintEnabled
            self.bringForwardDismissedFor = bringForwardDismissedFor?.rawValue
            self.remindersEnabled = remindersEnabled
            self.energyReminderTime = energyReminderTime
            self.notificationPrivacy = notificationPrivacy
            self.appLockEnabled = appLockEnabled
            self.spotlightEnabled = spotlightEnabled
            self.widgetRedaction = widgetRedaction
            self.onboardingCompleted = onboardingCompleted
        }
    }
}

public enum DaywellSchemaV3: VersionedSchema {
    public static var versionIdentifier: Schema.Version {
        Schema.Version(3, 0, 0)
    }

    public static var models: [any PersistentModel.Type] {
        [
            TaskItem.self,
            EnergyEntry.self,
            Checklist.self,
            ChecklistItem.self,
            ChecklistRun.self,
            Reflection.self,
            AppSettings.self,
        ]
    }

    @Model
    public final class TaskItem {
        #Index<TaskItem>([\.scheduledDay])

        @Attribute(.unique) public var id: UUID
        public var title: String
        public var notes: String?
        public var priorityRaw: String
        public var effort: Int
        public var scheduledDay: String?
        public var isCompleted: Bool
        public var completedAt: Date?
        public var reminderAt: Date?
        public var routineID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        public var priority: TaskPriority {
            get { TaskPriority(rawValue: priorityRaw) ?? .optional }
            set { priorityRaw = newValue.rawValue }
        }

        public var scheduledLocalDay: LocalDay? {
            get {
                guard let scheduledDay else { return nil }
                return try? LocalDay(isoString: scheduledDay)
            }
            set {
                scheduledDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            notes: String? = nil,
            priority: TaskPriority = .optional,
            effort: Int = 2,
            scheduledDay: LocalDay? = nil,
            isCompleted: Bool = false,
            completedAt: Date? = nil,
            reminderAt: Date? = nil,
            routineID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.notes = notes
            self.priorityRaw = priority.rawValue
            self.effort = effort
            self.scheduledDay = scheduledDay?.rawValue
            self.isCompleted = isCompleted
            self.completedAt = completedAt
            self.reminderAt = reminderAt
            self.routineID = routineID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class EnergyEntry {
        #Unique<EnergyEntry>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var level: Int
        public var note: String?
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            level: Int,
            note: String? = nil,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.level = level
            self.note = note
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class Checklist {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var summary: String?
        public var templateKindRaw: String?
        public var linkedDay: String?
        public var linkedTaskID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        @Relationship(deleteRule: .cascade, inverse: \ChecklistItem.checklist)
        public var items: [ChecklistItem] = []

        @Relationship(deleteRule: .cascade, inverse: \ChecklistRun.checklist)
        public var runs: [ChecklistRun] = []

        public var templateKind: ChecklistTemplateKind? {
            get {
                guard let templateKindRaw else { return nil }
                return ChecklistTemplateKind(rawValue: templateKindRaw)
            }
            set {
                templateKindRaw = newValue?.rawValue
            }
        }

        public var linkedLocalDay: LocalDay? {
            get {
                guard let linkedDay else { return nil }
                return try? LocalDay(isoString: linkedDay)
            }
            set {
                linkedDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            summary: String? = nil,
            templateKind: ChecklistTemplateKind? = nil,
            linkedDay: LocalDay? = nil,
            linkedTaskID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.summary = summary
            self.templateKindRaw = templateKind?.rawValue
            self.linkedDay = linkedDay?.rawValue
            self.linkedTaskID = linkedTaskID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class ChecklistItem {
        @Attribute(.unique) public var id: UUID
        public var checklist: Checklist?
        public var title: String
        public var sortOrder: Int

        public init(
            id: UUID = UUID(),
            checklist: Checklist? = nil,
            title: String,
            sortOrder: Int
        ) {
            self.id = id
            self.checklist = checklist
            self.title = title
            self.sortOrder = sortOrder
        }
    }

    @Model
    public final class ChecklistRun {
        @Attribute(.unique) public var id: UUID
        public var checklist: Checklist?
        public var day: String?
        public var linkedTaskID: UUID?
        public var checkedItemIDs: [UUID]
        public var startedAt: Date
        public var finishedAt: Date?

        public var localDay: LocalDay? {
            get {
                guard let day else { return nil }
                return try? LocalDay(isoString: day)
            }
            set {
                day = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            checklist: Checklist? = nil,
            day: LocalDay? = nil,
            linkedTaskID: UUID? = nil,
            checkedItemIDs: [UUID] = [],
            startedAt: Date = Date(),
            finishedAt: Date? = nil
        ) {
            self.id = id
            self.checklist = checklist
            self.day = day?.rawValue
            self.linkedTaskID = linkedTaskID
            self.checkedItemIDs = checkedItemIDs
            self.startedAt = startedAt
            self.finishedAt = finishedAt
        }
    }

    @Model
    public final class Reflection {
        #Unique<Reflection>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var wentWell: String?
        public var wasDifficult: String?
        public var tomorrowNote: String?
        public var createdAt: Date
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            wentWell: String? = nil,
            wasDifficult: String? = nil,
            tomorrowNote: String? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.wentWell = wentWell
            self.wasDifficult = wasDifficult
            self.tomorrowNote = tomorrowNote
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class AppSettings {
        @Attribute(.unique) public var id: UUID
        public var gentleDayFor: String?
        public var effortBudgetHintEnabled: Bool = true
        public var bringForwardDismissedFor: String?
        public var eveningReflectionPromptEnabled: Bool = true
        public var eveningReflectionDismissedFor: String?
        public var remindersEnabled: Bool
        public var energyReminderTime: Date?
        public var notificationPrivacy: Bool
        public var appLockEnabled: Bool
        public var spotlightEnabled: Bool
        public var widgetRedaction: Bool
        public var onboardingCompleted: Bool

        public var gentleLocalDay: LocalDay? {
            get {
                guard let gentleDayFor else { return nil }
                return try? LocalDay(isoString: gentleDayFor)
            }
            set {
                gentleDayFor = newValue?.rawValue
            }
        }

        public var bringForwardDismissedLocalDay: LocalDay? {
            get {
                guard let bringForwardDismissedFor else { return nil }
                return try? LocalDay(isoString: bringForwardDismissedFor)
            }
            set {
                bringForwardDismissedFor = newValue?.rawValue
            }
        }

        public var eveningReflectionDismissedLocalDay: LocalDay? {
            get {
                guard let eveningReflectionDismissedFor else { return nil }
                return try? LocalDay(isoString: eveningReflectionDismissedFor)
            }
            set {
                eveningReflectionDismissedFor = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            gentleDayFor: LocalDay? = nil,
            effortBudgetHintEnabled: Bool = true,
            bringForwardDismissedFor: LocalDay? = nil,
            eveningReflectionPromptEnabled: Bool = true,
            eveningReflectionDismissedFor: LocalDay? = nil,
            remindersEnabled: Bool = false,
            energyReminderTime: Date? = nil,
            notificationPrivacy: Bool = true,
            appLockEnabled: Bool = false,
            spotlightEnabled: Bool = true,
            widgetRedaction: Bool = true,
            onboardingCompleted: Bool = false
        ) {
            self.id = id
            self.gentleDayFor = gentleDayFor?.rawValue
            self.effortBudgetHintEnabled = effortBudgetHintEnabled
            self.bringForwardDismissedFor = bringForwardDismissedFor?.rawValue
            self.eveningReflectionPromptEnabled = eveningReflectionPromptEnabled
            self.eveningReflectionDismissedFor = eveningReflectionDismissedFor?.rawValue
            self.remindersEnabled = remindersEnabled
            self.energyReminderTime = energyReminderTime
            self.notificationPrivacy = notificationPrivacy
            self.appLockEnabled = appLockEnabled
            self.spotlightEnabled = spotlightEnabled
            self.widgetRedaction = widgetRedaction
            self.onboardingCompleted = onboardingCompleted
        }
    }
}

public enum DaywellSchemaV4: VersionedSchema {
    public static var versionIdentifier: Schema.Version {
        Schema.Version(4, 0, 0)
    }

    public static var models: [any PersistentModel.Type] {
        [
            TaskItem.self,
            EnergyEntry.self,
            Checklist.self,
            ChecklistItem.self,
            ChecklistRun.self,
            Reflection.self,
            Routine.self,
            HelperRequest.self,
            AppSettings.self,
        ]
    }

    @Model
    public final class TaskItem {
        #Index<TaskItem>([\.scheduledDay])

        @Attribute(.unique) public var id: UUID
        public var title: String
        public var notes: String?
        public var priorityRaw: String
        public var effort: Int
        public var scheduledDay: String?
        public var isCompleted: Bool
        public var completedAt: Date?
        public var reminderAt: Date?
        public var routineID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        public var priority: TaskPriority {
            get { TaskPriority(rawValue: priorityRaw) ?? .optional }
            set { priorityRaw = newValue.rawValue }
        }

        public var scheduledLocalDay: LocalDay? {
            get {
                guard let scheduledDay else { return nil }
                return try? LocalDay(isoString: scheduledDay)
            }
            set {
                scheduledDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            notes: String? = nil,
            priority: TaskPriority = .optional,
            effort: Int = 2,
            scheduledDay: LocalDay? = nil,
            isCompleted: Bool = false,
            completedAt: Date? = nil,
            reminderAt: Date? = nil,
            routineID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.notes = notes
            self.priorityRaw = priority.rawValue
            self.effort = effort
            self.scheduledDay = scheduledDay?.rawValue
            self.isCompleted = isCompleted
            self.completedAt = completedAt
            self.reminderAt = reminderAt
            self.routineID = routineID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class EnergyEntry {
        #Unique<EnergyEntry>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var level: Int
        public var note: String?
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            level: Int,
            note: String? = nil,
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.level = level
            self.note = note
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class Checklist {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var summary: String?
        public var templateKindRaw: String?
        public var linkedDay: String?
        public var linkedTaskID: UUID?
        public var createdAt: Date
        public var updatedAt: Date

        @Relationship(deleteRule: .cascade, inverse: \ChecklistItem.checklist)
        public var items: [ChecklistItem] = []

        @Relationship(deleteRule: .cascade, inverse: \ChecklistRun.checklist)
        public var runs: [ChecklistRun] = []

        public var templateKind: ChecklistTemplateKind? {
            get {
                guard let templateKindRaw else { return nil }
                return ChecklistTemplateKind(rawValue: templateKindRaw)
            }
            set {
                templateKindRaw = newValue?.rawValue
            }
        }

        public var linkedLocalDay: LocalDay? {
            get {
                guard let linkedDay else { return nil }
                return try? LocalDay(isoString: linkedDay)
            }
            set {
                linkedDay = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            summary: String? = nil,
            templateKind: ChecklistTemplateKind? = nil,
            linkedDay: LocalDay? = nil,
            linkedTaskID: UUID? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.summary = summary
            self.templateKindRaw = templateKind?.rawValue
            self.linkedDay = linkedDay?.rawValue
            self.linkedTaskID = linkedTaskID
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class ChecklistItem {
        @Attribute(.unique) public var id: UUID
        public var checklist: Checklist?
        public var title: String
        public var sortOrder: Int

        public init(
            id: UUID = UUID(),
            checklist: Checklist? = nil,
            title: String,
            sortOrder: Int
        ) {
            self.id = id
            self.checklist = checklist
            self.title = title
            self.sortOrder = sortOrder
        }
    }

    @Model
    public final class ChecklistRun {
        @Attribute(.unique) public var id: UUID
        public var checklist: Checklist?
        public var day: String?
        public var linkedTaskID: UUID?
        public var checkedItemIDs: [UUID]
        public var startedAt: Date
        public var finishedAt: Date?

        public var localDay: LocalDay? {
            get {
                guard let day else { return nil }
                return try? LocalDay(isoString: day)
            }
            set {
                day = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            checklist: Checklist? = nil,
            day: LocalDay? = nil,
            linkedTaskID: UUID? = nil,
            checkedItemIDs: [UUID] = [],
            startedAt: Date = Date(),
            finishedAt: Date? = nil
        ) {
            self.id = id
            self.checklist = checklist
            self.day = day?.rawValue
            self.linkedTaskID = linkedTaskID
            self.checkedItemIDs = checkedItemIDs
            self.startedAt = startedAt
            self.finishedAt = finishedAt
        }
    }

    @Model
    public final class Reflection {
        #Unique<Reflection>([\.day])

        @Attribute(.unique) public var id: UUID
        public var day: String
        public var wentWell: String?
        public var wasDifficult: String?
        public var tomorrowNote: String?
        public var createdAt: Date
        public var updatedAt: Date

        public var localDay: LocalDay? {
            get { try? LocalDay(isoString: day) }
            set {
                if let newValue {
                    day = newValue.rawValue
                }
            }
        }

        public init(
            id: UUID = UUID(),
            day: LocalDay,
            wentWell: String? = nil,
            wasDifficult: String? = nil,
            tomorrowNote: String? = nil,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.day = day.rawValue
            self.wentWell = wentWell
            self.wasDifficult = wasDifficult
            self.tomorrowNote = tomorrowNote
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class Routine {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var priorityRaw: String
        public var effort: Int
        public var weekdayRawValues: [Int]
        public var skippedDayStrings: [String] = []
        public var isActive: Bool
        public var createdAt: Date
        public var updatedAt: Date

        public var priority: TaskPriority {
            get { TaskPriority(rawValue: priorityRaw) ?? .optional }
            set { priorityRaw = newValue.rawValue }
        }

        public var weekdays: Set<RoutineWeekday> {
            get { Set(weekdayRawValues.compactMap(RoutineWeekday.init(rawValue:))) }
            set { weekdayRawValues = newValue.map(\.rawValue).sorted() }
        }

        public var skippedLocalDays: Set<LocalDay> {
            get {
                Set(skippedDayStrings.compactMap { try? LocalDay(isoString: $0) })
            }
            set {
                skippedDayStrings = newValue.map(\.rawValue).sorted()
            }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            priority: TaskPriority = .optional,
            effort: Int = 2,
            weekdays: Set<RoutineWeekday>,
            skippedDays: Set<LocalDay> = [],
            isActive: Bool = true,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.priorityRaw = priority.rawValue
            self.effort = effort
            self.weekdayRawValues = weekdays.map(\.rawValue).sorted()
            self.skippedDayStrings = skippedDays.map(\.rawValue).sorted()
            self.isActive = isActive
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class HelperRequest {
        @Attribute(.unique) public var id: UUID
        public var title: String
        public var categoryRaw: String
        public var details: String?
        public var isDone: Bool
        public var createdAt: Date
        public var updatedAt: Date

        public var category: HelperCategory {
            get { HelperCategory(rawValue: categoryRaw) ?? .other }
            set { categoryRaw = newValue.rawValue }
        }

        public init(
            id: UUID = UUID(),
            title: String,
            category: HelperCategory = .other,
            details: String? = nil,
            isDone: Bool = false,
            createdAt: Date = Date(),
            updatedAt: Date = Date()
        ) {
            self.id = id
            self.title = title
            self.categoryRaw = category.rawValue
            self.details = details
            self.isDone = isDone
            self.createdAt = createdAt
            self.updatedAt = updatedAt
        }
    }

    @Model
    public final class AppSettings {
        @Attribute(.unique) public var id: UUID
        public var gentleDayFor: String?
        public var effortBudgetHintEnabled: Bool = true
        public var bringForwardDismissedFor: String?
        public var eveningReflectionPromptEnabled: Bool = true
        public var eveningReflectionDismissedFor: String?
        public var remindersEnabled: Bool
        public var energyReminderTime: Date?
        public var notificationPrivacy: Bool
        public var appLockEnabled: Bool
        public var spotlightEnabled: Bool
        public var widgetRedaction: Bool
        public var onboardingCompleted: Bool

        public var gentleLocalDay: LocalDay? {
            get {
                guard let gentleDayFor else { return nil }
                return try? LocalDay(isoString: gentleDayFor)
            }
            set {
                gentleDayFor = newValue?.rawValue
            }
        }

        public var bringForwardDismissedLocalDay: LocalDay? {
            get {
                guard let bringForwardDismissedFor else { return nil }
                return try? LocalDay(isoString: bringForwardDismissedFor)
            }
            set {
                bringForwardDismissedFor = newValue?.rawValue
            }
        }

        public var eveningReflectionDismissedLocalDay: LocalDay? {
            get {
                guard let eveningReflectionDismissedFor else { return nil }
                return try? LocalDay(isoString: eveningReflectionDismissedFor)
            }
            set {
                eveningReflectionDismissedFor = newValue?.rawValue
            }
        }

        public init(
            id: UUID = UUID(),
            gentleDayFor: LocalDay? = nil,
            effortBudgetHintEnabled: Bool = true,
            bringForwardDismissedFor: LocalDay? = nil,
            eveningReflectionPromptEnabled: Bool = true,
            eveningReflectionDismissedFor: LocalDay? = nil,
            remindersEnabled: Bool = false,
            energyReminderTime: Date? = nil,
            notificationPrivacy: Bool = true,
            appLockEnabled: Bool = false,
            spotlightEnabled: Bool = true,
            widgetRedaction: Bool = true,
            onboardingCompleted: Bool = false
        ) {
            self.id = id
            self.gentleDayFor = gentleDayFor?.rawValue
            self.effortBudgetHintEnabled = effortBudgetHintEnabled
            self.bringForwardDismissedFor = bringForwardDismissedFor?.rawValue
            self.eveningReflectionPromptEnabled = eveningReflectionPromptEnabled
            self.eveningReflectionDismissedFor = eveningReflectionDismissedFor?.rawValue
            self.remindersEnabled = remindersEnabled
            self.energyReminderTime = energyReminderTime
            self.notificationPrivacy = notificationPrivacy
            self.appLockEnabled = appLockEnabled
            self.spotlightEnabled = spotlightEnabled
            self.widgetRedaction = widgetRedaction
            self.onboardingCompleted = onboardingCompleted
        }
    }
}

public typealias TaskItem = DaywellSchemaV4.TaskItem
public typealias EnergyEntry = DaywellSchemaV4.EnergyEntry
public typealias Checklist = DaywellSchemaV4.Checklist
public typealias ChecklistItem = DaywellSchemaV4.ChecklistItem
public typealias ChecklistRun = DaywellSchemaV4.ChecklistRun
public typealias Reflection = DaywellSchemaV4.Reflection
public typealias Routine = DaywellSchemaV4.Routine
public typealias HelperRequest = DaywellSchemaV4.HelperRequest
public typealias AppSettings = DaywellSchemaV4.AppSettings

public enum DaywellMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [
            DaywellSchemaV1.self,
            DaywellSchemaV1_1.self,
            DaywellSchemaV2.self,
            DaywellSchemaV3.self,
            DaywellSchemaV4.self,
        ]
    }

    public static var migrateV1toV1_1: MigrationStage {
        MigrationStage.lightweight(
            fromVersion: DaywellSchemaV1.self,
            toVersion: DaywellSchemaV1_1.self
        )
    }

    public static var migrateV1_1toV2: MigrationStage {
        MigrationStage.lightweight(
            fromVersion: DaywellSchemaV1_1.self,
            toVersion: DaywellSchemaV2.self
        )
    }

    public static var migrateV2toV3: MigrationStage {
        MigrationStage.lightweight(
            fromVersion: DaywellSchemaV2.self,
            toVersion: DaywellSchemaV3.self
        )
    }

    public static var migrateV3toV4: MigrationStage {
        MigrationStage.lightweight(
            fromVersion: DaywellSchemaV3.self,
            toVersion: DaywellSchemaV4.self
        )
    }

    public static var stages: [MigrationStage] {
        [
            migrateV1toV1_1,
            migrateV1_1toV2,
            migrateV2toV3,
            migrateV3toV4,
        ]
    }
}

public enum MigrationTestHarness {
    @MainActor
    public static func seedAndReopen(
        storeDirectory: URL,
        fromSchema: any VersionedSchema.Type = DaywellSchemaV4.self,
        toSchema: any VersionedSchema.Type = DaywellSchemaV4.self,
        migrationPlan: (any SchemaMigrationPlan.Type)? = DaywellMigrationPlan.self,
        seed: (ModelContext) throws -> Void,
        verify: (ModelContext) throws -> Void
    ) throws {
        try FileManager.default.createDirectory(at: storeDirectory, withIntermediateDirectories: true)
        let storeURL = storeDirectory.appending(path: "Daywell.store")

        do {
            let initialSchema = Schema(versionedSchema: fromSchema)
            let initialConfig = ModelConfiguration(
                schema: initialSchema,
                url: storeURL,
                cloudKitDatabase: .none
            )
            let initialContainer = try ModelContainer(
                for: initialSchema,
                configurations: [initialConfig]
            )
            try seed(initialContainer.mainContext)
        }

        let targetSchema = Schema(versionedSchema: toSchema)
        let targetConfig = ModelConfiguration(
            schema: targetSchema,
            url: storeURL,
            cloudKitDatabase: .none
        )
        let reopenedContainer = try ModelContainer(
            for: targetSchema,
            migrationPlan: migrationPlan,
            configurations: [targetConfig]
        )
        try verify(reopenedContainer.mainContext)
    }
}
