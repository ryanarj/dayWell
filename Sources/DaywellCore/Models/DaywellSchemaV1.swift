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

public enum DaywellSchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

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
    public static let versionIdentifier = Schema.Version(1, 1, 0)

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

public typealias TaskItem = DaywellSchemaV1_1.TaskItem
public typealias EnergyEntry = DaywellSchemaV1_1.EnergyEntry
public typealias AppSettings = DaywellSchemaV1_1.AppSettings

public enum DaywellMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [
            DaywellSchemaV1.self,
            DaywellSchemaV1_1.self,
        ]
    }

    public static let migrateV1toV1_1 = MigrationStage.lightweight(
        fromVersion: DaywellSchemaV1.self,
        toVersion: DaywellSchemaV1_1.self
    )

    public static var stages: [MigrationStage] {
        [migrateV1toV1_1]
    }
}

public enum MigrationTestHarness {
    @MainActor
    public static func seedAndReopen(
        storeDirectory: URL,
        fromSchema: any VersionedSchema.Type = DaywellSchemaV1_1.self,
        toSchema: any VersionedSchema.Type = DaywellSchemaV1_1.self,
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
