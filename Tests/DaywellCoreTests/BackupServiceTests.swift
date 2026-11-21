import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-PRIV-005 Encrypted Export and Import")
struct BackupServiceTests {

    @MainActor
    private func makeContext() throws -> (ModelContainer, ModelContext) {
        let container = try DaywellStore.make(inMemory: true)
        return (container, container.mainContext)
    }

    @Test("DW-PRIV-005 Export creates encrypted file with no readable plaintext")
    @MainActor
    func exportHasNoPlaintext() throws {
        let (container, context) = try makeContext()
        _ = container
        let today = try LocalDay(isoString: "2026-11-10")

        // Seed confidential items
        let secretTitle = "Confidential medical appointment"
        let secretNote = "Private reflection note for my eyes only"
        context.insert(TaskItem(title: secretTitle, scheduledDay: today))
        context.insert(Reflection(day: today, wentWell: secretNote))
        try context.save()

        let backupService = DaywellBackupService(context: context)
        let password = "SuperSecretPassword123!"
        let encryptedData = try backupService.exportEncrypted(password: password)

        #expect(encryptedData.count > 64)

        // Verify no plaintext strings appear in the encrypted bytes
        let rawString = String(decoding: encryptedData, as: UTF8.self)
        #expect(!rawString.contains(secretTitle))
        #expect(!rawString.contains(secretNote))
    }

    @Test("DW-PRIV-005 Import with correct password restores all entities")
    @MainActor
    func importWithCorrectPasswordRestoresEntities() throws {
        let (sourceContainer, sourceContext) = try makeContext()
        _ = sourceContainer
        let today = try LocalDay(isoString: "2026-11-10")

        // Seed data
        let task = TaskItem(title: "Pick up glasses", priority: .essential, effort: 2, scheduledDay: today)
        let energy = EnergyEntry(day: today, level: 4, note: "Energized")
        let reflection = Reflection(day: today, wentWell: "Walked 5 miles")
        let routine = Routine(title: "Morning stretch", weekdays: [.monday, .wednesday, .friday])
        let helper = HelperRequest(title: "Walk dog", category: .household)
        let checklist = Checklist(title: "Travel packing")
        checklist.items.append(ChecklistItem(title: "Passport", sortOrder: 0))

        sourceContext.insert(task)
        sourceContext.insert(energy)
        sourceContext.insert(reflection)
        sourceContext.insert(routine)
        sourceContext.insert(helper)
        sourceContext.insert(checklist)
        try sourceContext.save()

        let backupServiceA = DaywellBackupService(context: sourceContext)
        let password = "CorrectPassword123!"
        let encryptedData = try backupServiceA.exportEncrypted(password: password)

        // Import into fresh store
        let (targetContainer, targetContext) = try makeContext()
        _ = targetContainer
        let backupServiceB = DaywellBackupService(context: targetContext)
        try backupServiceB.importEncrypted(data: encryptedData, password: password, mode: .replace)

        let restoredTasks = try targetContext.fetch(FetchDescriptor<TaskItem>())
        let restoredEnergy = try targetContext.fetch(FetchDescriptor<EnergyEntry>())
        let restoredReflections = try targetContext.fetch(FetchDescriptor<Reflection>())
        let restoredRoutines = try targetContext.fetch(FetchDescriptor<Routine>())
        let restoredHelpers = try targetContext.fetch(FetchDescriptor<HelperRequest>())
        let restoredChecklists = try targetContext.fetch(FetchDescriptor<Checklist>())

        #expect(restoredTasks.count == 1)
        #expect(restoredTasks.first?.title == "Pick up glasses")
        #expect(restoredEnergy.count == 1)
        #expect(restoredEnergy.first?.level == 4)
        #expect(restoredReflections.count == 1)
        #expect(restoredReflections.first?.wentWell == "Walked 5 miles")
        #expect(restoredRoutines.count == 1)
        #expect(restoredHelpers.count == 1)
        #expect(restoredChecklists.count == 1)
        #expect(restoredChecklists.first?.items.count == 1)
    }

    @Test("DW-PRIV-005 Import with wrong password fails gracefully and leaves existing data untouched")
    @MainActor
    func wrongPasswordFailsAndPreservesData() throws {
        let (sourceContainer, sourceContext) = try makeContext()
        _ = sourceContainer
        let today = try LocalDay(isoString: "2026-11-10")
        sourceContext.insert(TaskItem(title: "Existing task", scheduledDay: today))
        try sourceContext.save()

        let backupServiceA = DaywellBackupService(context: sourceContext)
        let encryptedData = try backupServiceA.exportEncrypted(password: "PasswordA")

        // Target store has its own data
        let (targetContainer, targetContext) = try makeContext()
        _ = targetContainer
        targetContext.insert(TaskItem(title: "Target task keep me", scheduledDay: today))
        try targetContext.save()

        let backupServiceB = DaywellBackupService(context: targetContext)

        #expect(throws: DaywellBackupError.invalidPasswordOrCorrupted) {
            try backupServiceB.importEncrypted(data: encryptedData, password: "WrongPasswordB", mode: .replace)
        }

        // Verify target store still has its original data intact
        let existing = try targetContext.fetch(FetchDescriptor<TaskItem>())
        #expect(existing.count == 1)
        #expect(existing.first?.title == "Target task keep me")
    }

    @Test("DW-PRIV-005 Import merge mode preserves existing and adds new entities")
    @MainActor
    func importMergeMode() throws {
        let (sourceContainer, sourceContext) = try makeContext()
        _ = sourceContainer
        let today = try LocalDay(isoString: "2026-11-10")
        sourceContext.insert(TaskItem(title: "Imported task", scheduledDay: today))
        try sourceContext.save()

        let backupServiceA = DaywellBackupService(context: sourceContext)
        let encryptedData = try backupServiceA.exportEncrypted(password: "Password123")

        let (targetContainer, targetContext) = try makeContext()
        _ = targetContainer
        targetContext.insert(TaskItem(title: "Local task", scheduledDay: today))
        try targetContext.save()

        let backupServiceB = DaywellBackupService(context: targetContext)
        try backupServiceB.importEncrypted(data: encryptedData, password: "Password123", mode: .merge)

        let allTasks = try targetContext.fetch(FetchDescriptor<TaskItem>())
        #expect(allTasks.count == 2)
        let titles = Set(allTasks.map { $0.title })
        #expect(titles.contains("Local task"))
        #expect(titles.contains("Imported task"))
    }

    @Test("DW-FIX-001 Import restores routine skippedDays, updatedAt, isActive, and active ChecklistRun")
    @MainActor
    func importRestoresRoutineSkippedDaysAndActiveChecklistRun() throws {
        let (sourceContainer, sourceContext) = try makeContext()
        _ = sourceContainer
        let today = try LocalDay(isoString: "2026-11-10")
        let yesterday = try LocalDay(isoString: "2026-11-09")
        let explicitUpdatedAt = Date(timeIntervalSince1970: 1_762_700_000)

        let linkedTask = TaskItem(title: "Clinic visit", scheduledDay: today)
        let routine = Routine(
            title: "Hydrate",
            priority: .essential,
            effort: 1,
            weekdays: RoutineWeekday.everyDay,
            skippedDays: [yesterday, today],
            isActive: false,
            createdAt: explicitUpdatedAt,
            updatedAt: explicitUpdatedAt
        )
        let checklist = Checklist(title: "Clinic bag", linkedDay: today, linkedTaskID: linkedTask.id)
        let item1 = ChecklistItem(checklist: checklist, title: "Water bottle", sortOrder: 0)
        let item2 = ChecklistItem(checklist: checklist, title: "Book", sortOrder: 1)
        let run = ChecklistRun(
            checklist: checklist,
            day: today,
            linkedTaskID: linkedTask.id,
            checkedItemIDs: [item1.id],
            startedAt: explicitUpdatedAt,
            finishedAt: nil
        )

        sourceContext.insert(linkedTask)
        sourceContext.insert(routine)
        sourceContext.insert(checklist)
        sourceContext.insert(item1)
        sourceContext.insert(item2)
        sourceContext.insert(run)
        try sourceContext.save()

        let encrypted = try DaywellBackupService(context: sourceContext).exportEncrypted(password: "BackupPass!1")

        for mode in [ImportMode.replace, ImportMode.merge] {
            let (targetContainer, targetContext) = try makeContext()
            _ = targetContainer
            try DaywellBackupService(context: targetContext).importEncrypted(
                data: encrypted,
                password: "BackupPass!1",
                mode: mode
            )

            let restoredRoutines = try targetContext.fetch(FetchDescriptor<Routine>())
            #expect(restoredRoutines.count == 1)
            let restoredRoutine = try #require(restoredRoutines.first)
            #expect(restoredRoutine.skippedLocalDays == [yesterday, today])
            #expect(restoredRoutine.isActive == false)
            #expect(restoredRoutine.updatedAt == explicitUpdatedAt)

            let checklistRepo = SwiftDataChecklistRepository(context: targetContext)
            let restoredChecklists = try checklistRepo.allChecklists()
            #expect(restoredChecklists.count == 1)
            let restoredChecklist = try #require(restoredChecklists.first)
            let restoredRun = try #require(restoredChecklist.activeRun)
            #expect(restoredRun.id == run.id)
            #expect(restoredRun.day == today)
            #expect(restoredRun.linkedTaskID == linkedTask.id)
            #expect(restoredRun.checkedItemIDs == [item1.id])
            #expect(restoredRun.finishedAt == nil)
        }
    }

    @Test("DW-FIX-002 Replace import validates upfront and rolls back without losing existing data on corrupt payload")
    @MainActor
    func replaceImportIsAtomicOnInvalidPayload() throws {
        let (targetContainer, targetContext) = try makeContext()
        _ = targetContainer
        let today = try LocalDay(isoString: "2026-11-10")
        targetContext.insert(TaskItem(title: "Important existing task", scheduledDay: today))
        targetContext.insert(EnergyEntry(day: today, level: 4))
        try targetContext.save()

        // Craft an encrypted v1 payload containing invalid task + duplicate energy day
        let badPayload = DaywellBackupPayload(
            tasks: [
                TaskItemSnapshot(
                    id: UUID(),
                    title: "   ",
                    notes: nil,
                    priority: .essential,
                    effort: 99,
                    scheduledDay: today,
                    isCompleted: false,
                    completedAt: nil,
                    createdAt: Date(),
                    updatedAt: Date()
                )
            ],
            energyEntries: [
                EnergyEntrySnapshot(id: UUID(), day: today, level: 3, note: nil, updatedAt: Date()),
                EnergyEntrySnapshot(id: UUID(), day: today, level: 4, note: nil, updatedAt: Date())
            ],
            reflections: [],
            routines: [],
            helpers: [],
            checklists: []
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let plainData = try encoder.encode(badPayload)
        let salt = Data(repeating: 7, count: 16)
        let key = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: Data("Secret123".utf8)),
            salt: salt,
            info: Data("daywell-encrypted-backup-v1".utf8),
            outputByteCount: 32
        )
        let combined = try #require(try AES.GCM.seal(plainData, using: key).combined)
        var corruptBlob = Data("DWBK".utf8)
        corruptBlob.append(UInt8(1))
        corruptBlob.append(salt)
        corruptBlob.append(combined)

        let backupService = DaywellBackupService(context: targetContext)
        #expect(throws: DaywellBackupError.invalidPasswordOrCorrupted) {
            try backupService.importEncrypted(data: corruptBlob, password: "Secret123", mode: .replace)
        }

        let remainingTasks = try targetContext.fetch(FetchDescriptor<TaskItem>())
        let remainingEnergy = try targetContext.fetch(FetchDescriptor<EnergyEntry>())
        #expect(remainingTasks.count == 1)
        #expect(remainingTasks.first?.title == "Important existing task")
        #expect(remainingEnergy.count == 1)
        #expect(remainingEnergy.first?.level == 4)
    }

    @Test("DW-FIX-002 Replace import over existing on-disk store with overlapping IDs and unique days succeeds atomically")
    @MainActor
    func replaceImportOverOverlappingOnDiskStoreSucceeds() throws {
        let tempRoot = FileManager.default.temporaryDirectory
            .appending(path: "DaywellBackupAtomic-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempRoot }
        )
        let container = try DaywellStore.make(inMemory: false, environment: env)
        let context = container.mainContext
        let today = try LocalDay(isoString: "2026-11-10")

        let task = TaskItem(title: "Original task", priority: .essential, effort: 2, scheduledDay: today)
        let energy = EnergyEntry(day: today, level: 3, note: "Steady")
        let reflection = Reflection(day: today, wentWell: "Quiet tea")
        let routine = Routine(title: "Stretch", weekdays: [.monday])
        let checklist = Checklist(title: "Appointment")
        let item = ChecklistItem(checklist: checklist, title: "ID card", sortOrder: 0)
        let run = ChecklistRun(checklist: checklist, day: today, checkedItemIDs: [item.id])

        context.insert(task)
        context.insert(energy)
        context.insert(reflection)
        context.insert(routine)
        context.insert(checklist)
        context.insert(item)
        context.insert(run)
        try context.save()

        let service = DaywellBackupService(context: context)
        let backup = try service.exportEncrypted(password: "Pass123!")

        // Mutate locally after export (same IDs / unique days, plus an extra task that should be replaced)
        task.title = "Mutated locally"
        energy.level = 1
        reflection.wentWell = "Mutated reflection"
        context.insert(TaskItem(title: "Extra local task", scheduledDay: today))
        try context.save()

        try service.importEncrypted(data: backup, password: "Pass123!", mode: .replace)

        // Reopen store from disk to verify persistence
        let reopened = try DaywellStore.make(inMemory: false, environment: env)
        let reopenedContext = reopened.mainContext
        let tasks = try reopenedContext.fetch(FetchDescriptor<TaskItem>())
        let energies = try reopenedContext.fetch(FetchDescriptor<EnergyEntry>())
        let reflections = try reopenedContext.fetch(FetchDescriptor<Reflection>())

        #expect(tasks.count == 1)
        #expect(tasks.first?.id == task.id)
        #expect(tasks.first?.title == "Original task")
        #expect(energies.count == 1)
        #expect(energies.first?.level == 3)
        #expect(reflections.count == 1)
        #expect(reflections.first?.wentWell == "Quiet tea")
    }

    @Test("DW-FIX-003 Export writes format v2 header with PBKDF2 rounds and round-trips asynchronously")
    @MainActor
    func exportFormatV2HeaderAndAsyncRoundTrip() async throws {
        let (sourceContainer, sourceContext) = try makeContext()
        _ = sourceContainer
        let today = try LocalDay(isoString: "2026-11-10")
        sourceContext.insert(TaskItem(title: "Async v2 task", scheduledDay: today))
        try sourceContext.save()

        let serviceA = DaywellBackupService(context: sourceContext)
        let encrypted = try await serviceA.exportEncryptedAsync(password: "StrongPass!2026")

        // Header: "DWBK" (4) | version = 2 (1) | salt (16) | rounds big-endian (4)
        #expect(encrypted.count > 25)
        #expect(encrypted.prefix(4) == Data("DWBK".utf8))
        #expect(encrypted[4] == 2)
        let roundsBytes = encrypted.subdata(in: 21..<25)
        let rounds = roundsBytes.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        #expect(rounds == DaywellBackupService.defaultPBKDF2Rounds)

        let (targetContainer, targetContext) = try makeContext()
        _ = targetContainer
        let serviceB = DaywellBackupService(context: targetContext)
        try await serviceB.importEncryptedAsync(data: encrypted, password: "StrongPass!2026", mode: .replace)

        let restoredTasks = try targetContext.fetch(FetchDescriptor<TaskItem>())
        #expect(restoredTasks.count == 1)
        #expect(restoredTasks.first?.title == "Async v2 task")
    }

    @Test("DW-FIX-003 Import remains backward-compatible with v1 HKDF backup files")
    @MainActor
    func importRemainsCompatibleWithV1HKDF() async throws {
        let today = try LocalDay(isoString: "2026-11-10")
        let v1Payload = DaywellBackupPayload(
            tasks: [
                TaskItemSnapshot(
                    id: UUID(),
                    title: "Legacy v1 task",
                    notes: "From HKDF export",
                    priority: .optional,
                    effort: 2,
                    scheduledDay: today,
                    isCompleted: false,
                    completedAt: nil,
                    createdAt: Date(),
                    updatedAt: Date()
                )
            ],
            energyEntries: [],
            reflections: [],
            routines: [],
            helpers: [],
            checklists: []
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let plainData = try encoder.encode(v1Payload)
        let salt = Data((0..<16).map(UInt8.init))
        let key = HKDF<SHA256>.deriveKey(
            inputKeyMaterial: SymmetricKey(data: Data("V1Password!".utf8)),
            salt: salt,
            info: Data("daywell-encrypted-backup-v1".utf8),
            outputByteCount: 32
        )
        let combined = try #require(try AES.GCM.seal(plainData, using: key).combined)
        var v1Data = Data("DWBK".utf8)
        v1Data.append(UInt8(1))
        v1Data.append(salt)
        v1Data.append(combined)

        let (targetContainer, targetContext) = try makeContext()
        _ = targetContainer
        let service = DaywellBackupService(context: targetContext)
        try await service.importEncryptedAsync(data: v1Data, password: "V1Password!", mode: .replace)

        let restoredTasks = try targetContext.fetch(FetchDescriptor<TaskItem>())
        #expect(restoredTasks.count == 1)
        #expect(restoredTasks.first?.title == "Legacy v1 task")
    }

    @Test("DW-FIX-003 Unknown format version or absurd round count throws invalidFormat")
    @MainActor
    func unknownVersionOrInvalidRoundsThrowsInvalidFormat() throws {
        let (container, context) = try makeContext()
        _ = container
        let service = DaywellBackupService(context: context)

        var unknownVersionBlob = Data("DWBK".utf8)
        unknownVersionBlob.append(UInt8(99))
        unknownVersionBlob.append(Data(repeating: 1, count: 48))

        #expect(throws: DaywellBackupError.invalidFormat) {
            try service.importEncrypted(data: unknownVersionBlob, password: "Pass", mode: .replace)
        }

        // Format v2 with rounds = 0 (below minPBKDF2Rounds)
        var zeroRoundsBlob = Data("DWBK".utf8)
        zeroRoundsBlob.append(UInt8(2))
        zeroRoundsBlob.append(Data(repeating: 2, count: 16)) // salt
        zeroRoundsBlob.append(contentsOf: [0, 0, 0, 0]) // 0 rounds
        zeroRoundsBlob.append(Data(repeating: 3, count: 32))

        #expect(throws: DaywellBackupError.invalidFormat) {
            try service.importEncrypted(data: zeroRoundsBlob, password: "Pass", mode: .replace)
        }

        // Format v2 with rounds = 100_000_000 (above maxPBKDF2Rounds)
        var hugeRoundsBlob = Data("DWBK".utf8)
        hugeRoundsBlob.append(UInt8(2))
        hugeRoundsBlob.append(Data(repeating: 2, count: 16)) // salt
        var hugeBigEndian = UInt32(100_000_000).bigEndian
        withUnsafeBytes(of: &hugeBigEndian) { hugeRoundsBlob.append(contentsOf: $0) }
        hugeRoundsBlob.append(Data(repeating: 3, count: 32))

        #expect(throws: DaywellBackupError.invalidFormat) {
            try service.importEncrypted(data: hugeRoundsBlob, password: "Pass", mode: .replace)
        }
    }

    @Test("DW-FIX-012 Temporary exported backup file is written and removed on cleanup")
    func temporaryExportedBackupFileWriteAndCleanup() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellExportTemp-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let sampleData = Data("encrypted-backup-bytes".utf8)
        let fileURL = try DaywellBackupService.writeTemporaryExportFile(
            data: sampleData,
            directory: tempDir
        )
        #expect(FileManager.default.fileExists(atPath: fileURL.path()))
        #expect(fileURL.pathExtension == "daywell")

        DaywellBackupService.removeTemporaryExportFile(at: fileURL)
        #expect(!FileManager.default.fileExists(atPath: fileURL.path()))
    }
}
