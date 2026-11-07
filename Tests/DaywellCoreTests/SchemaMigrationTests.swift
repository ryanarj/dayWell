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

    @Test("DW-FND-004 Migrates DaywellSchemaV1 to DaywellSchemaV1_1 preserving data and defaulting new settings")
    @MainActor
    func migratesSchemaV1ToV1_1() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellMigrationV1_1Test-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let day = try LocalDay(isoString: "2026-11-07")

        try MigrationTestHarness.seedAndReopen(
            storeDirectory: tempDir,
            fromSchema: DaywellSchemaV1.self,
            toSchema: DaywellSchemaV1_1.self,
            migrationPlan: DaywellMigrationPlan.self,
            seed: { context in
                let settings = DaywellSchemaV1.AppSettings(gentleDayFor: day)
                context.insert(settings)
                try context.save()
            },
            verify: { context in
                let settingsList = try context.fetch(FetchDescriptor<DaywellSchemaV1_1.AppSettings>())
                #expect(settingsList.count == 1)
                let migrated = try #require(settingsList.first)
                #expect(migrated.gentleLocalDay == day)
                #expect(migrated.effortBudgetHintEnabled == true)
                #expect(migrated.bringForwardDismissedLocalDay == nil)
            }
        )
    }
}
