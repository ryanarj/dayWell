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
}
