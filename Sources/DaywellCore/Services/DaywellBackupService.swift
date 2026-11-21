import CryptoKit
import Foundation
import SwiftData

public enum ImportMode: Hashable, Sendable {
    case replace
    case merge
}

public enum DaywellBackupError: Error, Equatable, Sendable {
    case invalidFormat
    case invalidPasswordOrCorrupted
    case emptyPassword
}

public struct DaywellBackupPayload: Codable, Sendable {
    public let version: Int
    public let exportedAt: Date
    public let tasks: [TaskItemSnapshot]
    public let energyEntries: [EnergyEntrySnapshot]
    public let reflections: [ReflectionSnapshot]
    public let routines: [RoutineSnapshot]
    public let helpers: [HelperRequestSnapshot]
    public let checklists: [ChecklistSnapshot]

    public init(
        version: Int = 1,
        exportedAt: Date = Date(),
        tasks: [TaskItemSnapshot],
        energyEntries: [EnergyEntrySnapshot],
        reflections: [ReflectionSnapshot],
        routines: [RoutineSnapshot],
        helpers: [HelperRequestSnapshot],
        checklists: [ChecklistSnapshot]
    ) {
        self.version = version
        self.exportedAt = exportedAt
        self.tasks = tasks
        self.energyEntries = energyEntries
        self.reflections = reflections
        self.routines = routines
        self.helpers = helpers
        self.checklists = checklists
    }
}

@MainActor
public final class DaywellBackupService: Sendable {
    private static let magicHeader = Data("DWBK".utf8)
    private static let infoString = Data("daywell-encrypted-backup-v1".utf8)
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func exportEncrypted(password: String) throws -> Data {
        guard !password.isEmpty else {
            throw DaywellBackupError.emptyPassword
        }

        let taskRepo = SwiftDataTaskRepository(context: context)
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let reflectionRepo = SwiftDataReflectionRepository(context: context)
        let routineRepo = SwiftDataRoutineRepository(context: context)
        let helperRepo = SwiftDataHelperRepository(context: context)
        let checklistRepo = SwiftDataChecklistRepository(context: context)

        let tasks = try taskRepo.fetchAll()
        let energyEntries = try energyRepo.allEntries()
        let reflections = try reflectionRepo.allReflections()
        let routines = try routineRepo.fetchAll()
        let helpers = try helperRepo.fetchAll()
        let checklists = try checklistRepo.allChecklists()

        let payload = DaywellBackupPayload(
            tasks: tasks,
            energyEntries: energyEntries,
            reflections: reflections,
            routines: routines,
            helpers: helpers,
            checklists: checklists
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let plainData = try encoder.encode(payload)

        // Generate 16 bytes of random salt
        var saltBytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, saltBytes.count, &saltBytes)
        let salt = Data(saltBytes)

        let key = deriveKey(password: password, salt: salt)
        let sealedBox = try AES.GCM.seal(plainData, using: key)
        guard let combined = sealedBox.combined else {
            throw DaywellBackupError.invalidFormat
        }

        var result = Data()
        result.append(Self.magicHeader)
        result.append(UInt8(1)) // format version
        result.append(salt)
        result.append(combined)
        return result
    }

    public func importEncrypted(data: Data, password: String, mode: ImportMode) throws {
        guard !password.isEmpty else {
            throw DaywellBackupError.emptyPassword
        }

        guard data.count > Self.magicHeader.count + 1 + 16 else {
            throw DaywellBackupError.invalidFormat
        }

        let header = data.prefix(Self.magicHeader.count)
        guard header == Self.magicHeader else {
            throw DaywellBackupError.invalidFormat
        }

        let formatVersion = data[Self.magicHeader.count]
        guard formatVersion == 1 else {
            throw DaywellBackupError.invalidFormat
        }

        let saltStart = Self.magicHeader.count + 1
        let salt = data.subdata(in: saltStart..<(saltStart + 16))
        let cipherData = data.subdata(in: (saltStart + 16)..<data.count)

        let key = deriveKey(password: password, salt: salt)

        let decryptedData: Data
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: cipherData)
            decryptedData = try AES.GCM.open(sealedBox, using: key)
        } catch {
            throw DaywellBackupError.invalidPasswordOrCorrupted
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload: DaywellBackupPayload
        do {
            payload = try decoder.decode(DaywellBackupPayload.self, from: decryptedData)
        } catch {
            throw DaywellBackupError.invalidPasswordOrCorrupted
        }

        try validatePayload(payload)
        try applyPayload(payload, mode: mode)
    }

    private func deriveKey(password: String, salt: Data) -> SymmetricKey {
        let passwordData = Data(password.utf8)
        let keyMaterial = SymmetricKey(data: passwordData)
        return HKDF<SHA256>.deriveKey(
            inputKeyMaterial: keyMaterial,
            salt: salt,
            info: Self.infoString,
            outputByteCount: 32
        )
    }

    private func validatePayload(_ payload: DaywellBackupPayload) throws {
        var taskIDs = Set<UUID>()
        for task in payload.tasks {
            guard taskIDs.insert(task.id).inserted else {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            do {
                _ = try DaywellValidator.normalizeAndValidateTaskTitle(task.title)
                try DaywellValidator.validateTaskEffort(task.effort)
            } catch {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
        }

        var energyIDs = Set<UUID>()
        var energyDays = Set<LocalDay>()
        for entry in payload.energyEntries {
            guard energyIDs.insert(entry.id).inserted,
                  energyDays.insert(entry.day).inserted else {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            do {
                try DaywellValidator.validateEnergyLevel(entry.level)
                _ = try DaywellValidator.normalizeAndValidateEnergyNote(entry.note)
            } catch {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
        }

        var reflectionIDs = Set<UUID>()
        var reflectionDays = Set<LocalDay>()
        for reflection in payload.reflections {
            guard reflectionIDs.insert(reflection.id).inserted,
                  reflectionDays.insert(reflection.day).inserted else {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            do {
                _ = try DaywellValidator.normalizeAndValidateReflectionFields(
                    wentWell: reflection.wentWell,
                    wasDifficult: reflection.wasDifficult,
                    tomorrowNote: reflection.tomorrowNote
                )
            } catch {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
        }

        var routineIDs = Set<UUID>()
        for routine in payload.routines {
            guard routineIDs.insert(routine.id).inserted else {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            do {
                _ = try DaywellValidator.normalizeAndValidateRoutineTitle(routine.title)
                try DaywellValidator.validateTaskEffort(routine.effort)
                try DaywellValidator.validateRoutineWeekdays(routine.weekdays)
            } catch {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
        }

        var helperIDs = Set<UUID>()
        for helper in payload.helpers {
            guard helperIDs.insert(helper.id).inserted else {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            do {
                _ = try DaywellValidator.normalizeAndValidateHelperRequestTitle(helper.title)
            } catch {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
        }

        var checklistIDs = Set<UUID>()
        var checklistItemIDs = Set<UUID>()
        var runIDs = Set<UUID>()
        for checklist in payload.checklists {
            guard checklistIDs.insert(checklist.id).inserted else {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            do {
                _ = try DaywellValidator.normalizeAndValidateChecklistTitle(checklist.title)
                for item in checklist.items {
                    guard checklistItemIDs.insert(item.id).inserted else {
                        throw DaywellBackupError.invalidPasswordOrCorrupted
                    }
                    _ = try DaywellValidator.normalizeAndValidateChecklistItemTitle(item.title)
                }
            } catch {
                throw DaywellBackupError.invalidPasswordOrCorrupted
            }
            if let run = checklist.activeRun {
                guard runIDs.insert(run.id).inserted else {
                    throw DaywellBackupError.invalidPasswordOrCorrupted
                }
            }
        }
    }

    private func applyPayload(_ payload: DaywellBackupPayload, mode: ImportMode) throws {
        do {
            if mode == .replace {
                try deleteAllEntities(save: false)
            }

            let existingTaskIDs: Set<UUID> =
                mode == .replace ? [] : Set(try context.fetch(FetchDescriptor<TaskItem>()).map(\.id))
            for t in payload.tasks where !existingTaskIDs.contains(t.id) {
                let entity = TaskItem(
                    id: t.id,
                    title: t.title,
                    notes: t.notes,
                    priority: t.priority,
                    effort: t.effort,
                    scheduledDay: t.scheduledDay,
                    isCompleted: t.isCompleted,
                    completedAt: t.completedAt,
                    reminderAt: t.reminderAt,
                    routineID: t.routineID,
                    createdAt: t.createdAt,
                    updatedAt: t.updatedAt
                )
                context.insert(entity)
            }

            let existingEnergyEntries = mode == .replace ? [] : try context.fetch(FetchDescriptor<EnergyEntry>())
            let existingEnergyDays = Set(existingEnergyEntries.map(\.day))
            let existingEnergyIDs = Set(existingEnergyEntries.map(\.id))
            for e in payload.energyEntries
            where !existingEnergyDays.contains(e.day.rawValue) && !existingEnergyIDs.contains(e.id) {
                let entity = EnergyEntry(
                    id: e.id,
                    day: e.day,
                    level: e.level,
                    note: e.note,
                    updatedAt: e.updatedAt
                )
                context.insert(entity)
            }

            let existingReflections = mode == .replace ? [] : try context.fetch(FetchDescriptor<Reflection>())
            let existingReflectionDays = Set(existingReflections.map(\.day))
            let existingReflectionIDs = Set(existingReflections.map(\.id))
            for r in payload.reflections
            where !existingReflectionDays.contains(r.day.rawValue) && !existingReflectionIDs.contains(r.id) {
                let entity = Reflection(
                    id: r.id,
                    day: r.day,
                    wentWell: r.wentWell,
                    wasDifficult: r.wasDifficult,
                    tomorrowNote: r.tomorrowNote,
                    createdAt: r.createdAt,
                    updatedAt: r.updatedAt
                )
                context.insert(entity)
            }

            let existingRoutineIDs: Set<UUID> =
                mode == .replace ? [] : Set(try context.fetch(FetchDescriptor<Routine>()).map(\.id))
            for ro in payload.routines where !existingRoutineIDs.contains(ro.id) {
                let entity = Routine(
                    id: ro.id,
                    title: ro.title,
                    priority: ro.priority,
                    effort: ro.effort,
                    weekdays: ro.weekdays,
                    skippedDays: ro.skippedDays,
                    isActive: ro.isActive,
                    createdAt: ro.createdAt,
                    updatedAt: ro.updatedAt
                )
                context.insert(entity)
            }

            let existingHelperIDs: Set<UUID> =
                mode == .replace ? [] : Set(try context.fetch(FetchDescriptor<HelperRequest>()).map(\.id))
            for h in payload.helpers where !existingHelperIDs.contains(h.id) {
                let entity = HelperRequest(
                    id: h.id,
                    title: h.title,
                    category: h.category,
                    details: h.details,
                    isDone: h.isDone,
                    createdAt: h.createdAt,
                    updatedAt: h.updatedAt
                )
                context.insert(entity)
            }

            let existingChecklistIDs: Set<UUID> =
                mode == .replace ? [] : Set(try context.fetch(FetchDescriptor<Checklist>()).map(\.id))
            for c in payload.checklists where !existingChecklistIDs.contains(c.id) {
                let checklist = Checklist(
                    id: c.id,
                    title: c.title,
                    summary: c.summary,
                    templateKind: c.templateKind,
                    linkedDay: c.linkedDay,
                    linkedTaskID: c.linkedTaskID,
                    createdAt: c.createdAt,
                    updatedAt: c.updatedAt
                )
                context.insert(checklist)
                for item in c.items {
                    let itemEntity = ChecklistItem(
                        id: item.id,
                        checklist: checklist,
                        title: item.title,
                        sortOrder: item.sortOrder
                    )
                    context.insert(itemEntity)
                }
                if let run = c.activeRun {
                    let runEntity = ChecklistRun(
                        id: run.id,
                        checklist: checklist,
                        day: run.day,
                        linkedTaskID: run.linkedTaskID,
                        checkedItemIDs: run.checkedItemIDs,
                        startedAt: run.startedAt,
                        finishedAt: run.finishedAt
                    )
                    context.insert(runEntity)
                }
            }

            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    public func deleteAllEntities() throws {
        try deleteAllEntities(save: true)
    }

    private func deleteAllEntities(save: Bool) throws {
        for item in try context.fetch(FetchDescriptor<TaskItem>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<EnergyEntry>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<Reflection>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<Routine>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<HelperRequest>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<ChecklistRun>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<ChecklistItem>()) { context.delete(item) }
        for item in try context.fetch(FetchDescriptor<Checklist>()) { context.delete(item) }
        if save {
            try context.save()
        }
    }
}
