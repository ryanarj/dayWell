import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-FND-003 Store factory")
struct DaywellStoreTests {
    @Test("DW-FND-003 Places store inside App Group container when available")
    func usesAppGroupWhenAvailable() throws {
        let tempRoot = FileManager.default.temporaryDirectory
            .appending(path: "DaywellAppGroup-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { tempRoot.appending(path: "SharedGroup", directoryHint: .isDirectory) },
            applicationSupportURL: { tempRoot.appending(path: "AppSupport", directoryHint: .isDirectory) }
        )

        let resolved = try DaywellStore.resolveStoreLocation(environment: env)
        #expect(resolved.storeURL.path().contains("SharedGroup"))
        #expect(resolved.storeURL.lastPathComponent == "Daywell.store")
        #expect(resolved.usedAppGroup == true)
    }

    @Test("DW-FND-003 Falls back to Application Support/Daywell when App Group is unavailable")
    @MainActor
    func fallsBackToApplicationSupport() throws {
        let tempRoot = FileManager.default.temporaryDirectory
            .appending(path: "DaywellFallback-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempRoot.appending(path: "AppSupport", directoryHint: .isDirectory) }
        )

        let resolved = try DaywellStore.resolveStoreLocation(environment: env)
        #expect(resolved.storeURL.path().contains("AppSupport/Daywell/Daywell.store"))
        #expect(resolved.usedAppGroup == false)

        let container = try DaywellStore.make(inMemory: false, environment: env)
        let context = container.mainContext
        context.insert(TaskItem(title: "Rest a while"))
        try context.save()

        let tasks = try context.fetch(FetchDescriptor<TaskItem>())
        #expect(tasks.count == 1)
    }

    @Test("DW-FND-003 ModelConfiguration disables CloudKit, excludes from backup, and sets file protection")
    func configurationAndProtection() throws {
        let tempRoot = FileManager.default.temporaryDirectory
            .appending(path: "DaywellProtection-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempRoot }
        )

        let config = try DaywellStore.makeConfiguration(inMemory: false, environment: env)
        #expect(String(describing: config.cloudKitDatabase) == String(describing: ModelConfiguration.CloudKitDatabase.none))

        _ = try DaywellStore.make(inMemory: false, environment: env)
        let location = try DaywellStore.resolveStoreLocation(environment: env)

        let resourceValues = try location.directoryURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(resourceValues.isExcludedFromBackup == true)

        let attributes = try FileManager.default.attributesOfItem(atPath: location.directoryURL.path())
        let protection = attributes[.protectionKey] as? FileProtectionType
        #expect(protection == .completeUntilFirstUserAuthentication)
    }

    @Test("DW-FND-003 make(inMemory: true) creates isolated containers for tests")
    @MainActor
    func inMemoryIsolation() throws {
        let containerA = try DaywellStore.make(inMemory: true)
        let containerB = try DaywellStore.make(inMemory: true)

        containerA.mainContext.insert(TaskItem(title: "Only in A"))
        try containerA.mainContext.save()

        let tasksA = try containerA.mainContext.fetch(FetchDescriptor<TaskItem>())
        let tasksB = try containerB.mainContext.fetch(FetchDescriptor<TaskItem>())
        #expect(tasksA.count == 1)
        #expect(tasksB.isEmpty)
    }

    @Test("DW-FIX-011 openWithRecovery returns calm copy without technical error strings")
    func openWithRecoveryReturnsCalmNonTechnicalCopy() throws {
        let tempRoot = FileManager.default.temporaryDirectory
            .appending(path: "DaywellRecoveryCopy-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempRoot }
        )
        let location = try DaywellStore.resolveStoreLocation(environment: env)
        try FileManager.default.createDirectory(at: location.directoryURL, withIntermediateDirectories: true)
        try Data("not-a-sqlite-store".utf8).write(to: location.storeURL)

        let state = DaywellStore.openWithRecovery(inMemory: false, environment: env)
        switch state {
        case .ready:
            Issue.record("Expected recoveryRequired for invalid store file")
        case .recoveryRequired(let message):
            #expect(message.contains("safely on this iPhone"))
            #expect(!message.contains("Error"))
            #expect(!message.contains("DaywellStoreError"))
            #expect(!message.contains("Domain"))
            #expect(!message.contains("("))
        }
    }
}
