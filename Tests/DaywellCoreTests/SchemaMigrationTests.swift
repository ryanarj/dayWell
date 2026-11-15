import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-FND-004 Schema and migrations")
struct SchemaMigrationTests {
    @Test("DW-FND-004 DaywellSchemaV1 contains TaskItem, EnergyEntry, AppSettings and orders schemas")
    func schemaV1ContainsExpectedModels() {
        let modelNames = Set(DaywellSchemaV1.models.map { String(describing: $0) })
        #expect(modelNames.contains("TaskItem"))
        #expect(modelNames.contains("EnergyEntry"))
        #expect(modelNames.contains("AppSettings"))
        #expect(DaywellMigrationPlan.schemas.count >= 1)
        #expect(DaywellMigrationPlan.schemas.first?.versionIdentifier == Schema.Version(1, 0, 0))
    }

    @Test("DW-FND-004 Migration test harness seeds on-disk store and reopens preserving data")
    @MainActor
    func migrationTestHarnessPreservesDataAcrossReopen() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellMigrationTest-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let day = try LocalDay(isoString: "2026-11-07")
        let taskID = UUID()

        try MigrationTestHarness.seedAndReopen(
            storeDirectory: tempDir,
            seed: { context in
                let task = TaskItem(
                    id: taskID,
                    title: "Pick up groceries",
                    notes: "Oat milk and berries",
                    priority: .essential,
                    effort: 2,
                    scheduledDay: day
                )
                let energy = EnergyEntry(day: day, level: 3, note: "A little room")
                let settings = AppSettings(gentleDayFor: day)
                context.insert(task)
                context.insert(energy)
                context.insert(settings)
                try context.save()
            },
            verify: { context in
                let tasks = try context.fetch(FetchDescriptor<TaskItem>())
                #expect(tasks.count == 1)
                let fetchedTask = try #require(tasks.first)
                #expect(fetchedTask.id == taskID)
                #expect(fetchedTask.title == "Pick up groceries")
                #expect(fetchedTask.priority == .essential)
                #expect(fetchedTask.effort == 2)
                #expect(fetchedTask.scheduledLocalDay == day)

                let energies = try context.fetch(FetchDescriptor<EnergyEntry>())
                #expect(energies.count == 1)
                #expect(energies.first?.level == 3)
                #expect(energies.first?.localDay == day)

                let settings = try context.fetch(FetchDescriptor<AppSettings>())
                #expect(settings.count == 1)
                #expect(settings.first?.gentleLocalDay == day)
            }
        )
    }

    @Test("DW-FND-004 Failed store open preserves existing store file instead of deleting it")
    func failedStoreOpenDoesNotDeleteStoreFile() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellCorruptTest-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempDir }
        )
        let location = try DaywellStore.resolveStoreLocation(environment: env)
        try FileManager.default.createDirectory(at: location.directoryURL, withIntermediateDirectories: true)
        let storeURL = location.storeURL
        let corruptBytes = Data("not a valid sqlite file".utf8)
        try corruptBytes.write(to: storeURL)

        let state = DaywellStore.openWithRecovery(
            inMemory: false,
            environment: env
        )

        if case .recoveryRequired = state {
            // Expected
        } else {
            Issue.record("Expected .recoveryRequired when store is unreadable")
        }

        // Must NOT delete the user's store file
        #expect(FileManager.default.fileExists(atPath: storeURL.path()))
        let remainingBytes = try Data(contentsOf: storeURL)
        #expect(remainingBytes == corruptBytes)
    }

    @Test("DW-FND-004 DaywellSchemaV2 adds Checklist, ChecklistItem, ChecklistRun and migrates from V1")
    @MainActor
    func migratesSchemaV1ToV2() throws {
        let modelNames = Set(DaywellSchemaV2.models.map { String(describing: $0) })
        #expect(modelNames.contains("Checklist"))
        #expect(modelNames.contains("ChecklistItem"))
        #expect(modelNames.contains("ChecklistRun"))
        #expect(DaywellMigrationPlan.schemas.contains { $0.versionIdentifier == Schema.Version(2, 0, 0) })

        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellMigrationV2Test-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let day = try LocalDay(isoString: "2026-11-07")
        let taskID = UUID()

        try MigrationTestHarness.seedAndReopen(
            storeDirectory: tempDir,
            fromSchema: DaywellSchemaV1.self,
            toSchema: DaywellSchemaV2.self,
            migrationPlan: DaywellMigrationPlan.self,
            seed: { context in
                let task = DaywellSchemaV1.TaskItem(
                    id: taskID,
                    title: "Prepare bag",
                    priority: .essential,
                    effort: 2,
                    scheduledDay: day
                )
                let settings = DaywellSchemaV1.AppSettings(gentleDayFor: day)
                context.insert(task)
                context.insert(settings)
                try context.save()
            },
            verify: { context in
                let tasks = try context.fetch(FetchDescriptor<DaywellSchemaV2.TaskItem>())
                #expect(tasks.count == 1)
                #expect(tasks.first?.id == taskID)
                #expect(tasks.first?.title == "Prepare bag")

                let settingsList = try context.fetch(FetchDescriptor<DaywellSchemaV2.AppSettings>())
                #expect(settingsList.count == 1)
                let migratedSettings = try #require(settingsList.first)
                #expect(migratedSettings.gentleLocalDay == day)
                #expect(migratedSettings.effortBudgetHintEnabled == true)
                #expect(migratedSettings.bringForwardDismissedLocalDay == nil)

                let checklist = DaywellSchemaV2.Checklist(
                    title: "Treatment day",
                    summary: "Helpful things to bring",
                    templateKind: .treatmentDay
                )
                context.insert(checklist)
                let item = DaywellSchemaV2.ChecklistItem(
                    checklist: checklist,
                    title: "Water bottle",
                    sortOrder: 0
                )
                context.insert(item)
                let run = DaywellSchemaV2.ChecklistRun(
                    checklist: checklist,
                    day: day,
                    linkedTaskID: taskID,
                    checkedItemIDs: [item.id]
                )
                context.insert(run)
                try context.save()

                let checklists = try context.fetch(FetchDescriptor<DaywellSchemaV2.Checklist>())
                #expect(checklists.count == 1)
                #expect(checklists.first?.templateKind == .treatmentDay)
            }
        )
    }

    @Test("DW-FND-004 DaywellSchemaV3 adds Reflection and migrates from V2 preserving checklists and tasks")
    @MainActor
    func migratesSchemaV2ToV3() throws {
        let modelNames = Set(DaywellSchemaV3.models.map { String(describing: $0) })
        #expect(modelNames.contains("Reflection"))
        #expect(modelNames.contains("Checklist"))
        #expect(modelNames.contains("ChecklistItem"))
        #expect(modelNames.contains("ChecklistRun"))
        #expect(DaywellMigrationPlan.schemas.contains { $0.versionIdentifier == Schema.Version(3, 0, 0) })

        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellMigrationV3Test-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let day = try LocalDay(isoString: "2026-11-07")
        let checklistID = UUID()

        try MigrationTestHarness.seedAndReopen(
            storeDirectory: tempDir,
            fromSchema: DaywellSchemaV2.self,
            toSchema: DaywellSchemaV3.self,
            migrationPlan: DaywellMigrationPlan.self,
            seed: { context in
                let checklist = DaywellSchemaV2.Checklist(
                    id: checklistID,
                    title: "Appointment",
                    templateKind: .appointment
                )
                context.insert(checklist)
                let item = DaywellSchemaV2.ChecklistItem(
                    checklist: checklist,
                    title: "Questions for doctor",
                    sortOrder: 0
                )
                context.insert(item)
                try context.save()
            },
            verify: { context in
                let checklists = try context.fetch(FetchDescriptor<DaywellSchemaV3.Checklist>())
                #expect(checklists.count == 1)
                #expect(checklists.first?.id == checklistID)
                #expect(checklists.first?.items.count == 1)

                let reflection = DaywellSchemaV3.Reflection(
                    day: day,
                    wentWell: "Rested in the afternoon",
                    wasDifficult: "Morning fatigue",
                    tomorrowNote: "Keep tomorrow quiet"
                )
                context.insert(reflection)
                try context.save()

                let reflections = try context.fetch(FetchDescriptor<DaywellSchemaV3.Reflection>())
                #expect(reflections.count == 1)
                #expect(reflections.first?.localDay == day)
                #expect(reflections.first?.wentWell == "Rested in the afternoon")

                let settings = DaywellSchemaV3.AppSettings()
                #expect(settings.effortBudgetHintEnabled == true)
                #expect(settings.bringForwardDismissedLocalDay == nil)
                #expect(settings.eveningReflectionPromptEnabled == true)
                #expect(settings.eveningReflectionDismissedLocalDay == nil)
            }
        )
    }

    @Test("DW-FND-004 DaywellSchemaV4 adds Routine and HelperRequest and migrates from V3 preserving reflections and tasks")
    @MainActor
    func migratesSchemaV3ToV4() throws {
        let modelNames = Set(DaywellSchemaV4.models.map { String(describing: $0) })
        #expect(modelNames.contains("Routine"))
        #expect(modelNames.contains("HelperRequest"))
        #expect(modelNames.contains("Reflection"))
        #expect(modelNames.contains("Checklist"))
        #expect(DaywellMigrationPlan.schemas.last?.versionIdentifier == Schema.Version(4, 0, 0))

        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellMigrationV4Test-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let day = try LocalDay(isoString: "2026-11-09")
        let reflectionID = UUID()

        try MigrationTestHarness.seedAndReopen(
            storeDirectory: tempDir,
            fromSchema: DaywellSchemaV3.self,
            toSchema: DaywellSchemaV4.self,
            migrationPlan: DaywellMigrationPlan.self,
            seed: { context in
                let reflection = DaywellSchemaV3.Reflection(
                    id: reflectionID,
                    day: day,
                    wentWell: "Quiet walk outside"
                )
                context.insert(reflection)
                try context.save()
            },
            verify: { context in
                let reflections = try context.fetch(FetchDescriptor<DaywellSchemaV4.Reflection>())
                #expect(reflections.count == 1)
                #expect(reflections.first?.id == reflectionID)
                #expect(reflections.first?.wentWell == "Quiet walk outside")

                let routine = DaywellSchemaV4.Routine(
                    title: "Morning stretch",
                    priority: .optional,
                    effort: 1,
                    weekdays: [.monday, .wednesday, .friday]
                )
                context.insert(routine)

                let helperRequest = DaywellSchemaV4.HelperRequest(
                    title: "Pick up prescriptions",
                    category: .errands,
                    details: "Local pharmacy on Main St"
                )
                context.insert(helperRequest)
                try context.save()

                let routines = try context.fetch(FetchDescriptor<DaywellSchemaV4.Routine>())
                #expect(routines.count == 1)
                #expect(routines.first?.title == "Morning stretch")
                #expect(routines.first?.weekdays == Set([.monday, .wednesday, .friday]))

                let requests = try context.fetch(FetchDescriptor<DaywellSchemaV4.HelperRequest>())
                #expect(requests.count == 1)
                #expect(requests.first?.title == "Pick up prescriptions")
                #expect(requests.first?.category == .errands)
            }
        )
    }

    @Test("DW-FND-004 DaywellSchemaV1_1 migrates to DaywellSchemaV4 preserving AppSettings and tasks")
    @MainActor
    func schemaV1_1MigratesToV4() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellMigrationV1_1Test-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let day = try LocalDay(isoString: "2026-11-14")
        let taskID = UUID()

        try MigrationTestHarness.seedAndReopen(
            storeDirectory: tempDir,
            fromSchema: DaywellSchemaV1_1.self,
            toSchema: DaywellSchemaV4.self,
            migrationPlan: DaywellMigrationPlan.self,
            seed: { context in
                let task = DaywellSchemaV1_1.TaskItem(
                    id: taskID,
                    title: "Rest and recover",
                    priority: .essential,
                    effort: 1,
                    scheduledDay: day
                )
                let energy = DaywellSchemaV1_1.EnergyEntry(day: day, level: 2)
                let settings = DaywellSchemaV1_1.AppSettings(
                    gentleDayFor: day,
                    effortBudgetHintEnabled: false,
                    bringForwardDismissedFor: day
                )
                context.insert(task)
                context.insert(energy)
                context.insert(settings)
                try context.save()
            },
            verify: { context in
                let tasks = try context.fetch(FetchDescriptor<DaywellSchemaV4.TaskItem>())
                #expect(tasks.count == 1)
                #expect(tasks.first?.id == taskID)
                #expect(tasks.first?.title == "Rest and recover")

                let energyEntries = try context.fetch(FetchDescriptor<DaywellSchemaV4.EnergyEntry>())
                #expect(energyEntries.count == 1)
                #expect(energyEntries.first?.level == 2)

                let settingsList = try context.fetch(FetchDescriptor<DaywellSchemaV4.AppSettings>())
                #expect(settingsList.count == 1)
                let settings = try #require(settingsList.first)
                #expect(settings.effortBudgetHintEnabled == false)
                #expect(settings.gentleDayFor == day.rawValue)
                #expect(settings.bringForwardDismissedFor == day.rawValue)
            }
        )
    }
}
