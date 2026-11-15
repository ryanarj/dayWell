import Foundation
import SwiftData
import os

public struct DaywellStoreEnvironment: Sendable {
    public var appGroupURL: @Sendable () -> URL?
    public var applicationSupportURL: @Sendable () throws -> URL

    public init(
        appGroupURL: @escaping @Sendable () -> URL?,
        applicationSupportURL: @escaping @Sendable () throws -> URL
    ) {
        self.appGroupURL = appGroupURL
        self.applicationSupportURL = applicationSupportURL
    }

    public static let live = DaywellStoreEnvironment(
        appGroupURL: {
            FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: DaywellStore.appGroupID
            )
        },
        applicationSupportURL: {
            try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
        }
    )
}

public struct DaywellStoreLocation: Sendable, Equatable {
    public let directoryURL: URL
    public let storeURL: URL
    public let usedAppGroup: Bool

    public init(directoryURL: URL, storeURL: URL, usedAppGroup: Bool) {
        self.directoryURL = directoryURL
        self.storeURL = storeURL
        self.usedAppGroup = usedAppGroup
    }
}

public enum DaywellStoreError: Error, Equatable, Sendable {
    case invalidStoreFile
}

public enum DaywellStoreOpenState {
    case ready(ModelContainer)
    case recoveryRequired(message: String)
}

public enum DaywellStore {
    public static let appGroupID = "group.app.daywell"
    public static let storeFileName = "Daywell.store"
    private static let sqliteMagicHeader = Data("SQLite format 3\0".utf8)

    public static func resolveStoreLocation(
        environment: DaywellStoreEnvironment = .live
    ) throws -> DaywellStoreLocation {
        if let groupRoot = environment.appGroupURL() {
            let directory = groupRoot.appending(path: "Daywell", directoryHint: .isDirectory)
            let store = directory.appending(path: storeFileName)
            return DaywellStoreLocation(
                directoryURL: directory,
                storeURL: store,
                usedAppGroup: true
            )
        } else {
            let supportRoot = try environment.applicationSupportURL()
            let directory = supportRoot.appending(path: "Daywell", directoryHint: .isDirectory)
            let store = directory.appending(path: storeFileName)
            return DaywellStoreLocation(
                directoryURL: directory,
                storeURL: store,
                usedAppGroup: false
            )
        }
    }

    public static func makeConfiguration(
        inMemory: Bool = false,
        environment: DaywellStoreEnvironment = .live
    ) throws -> ModelConfiguration {
        let schema = Schema(versionedSchema: DaywellSchemaV4.self)
        if inMemory {
            return ModelConfiguration(
                "DaywellInMemory-\(UUID().uuidString)",
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
        } else {
            let location = try resolveStoreLocation(environment: environment)
            try prepareAndProtectDirectory(at: location.directoryURL)
            return ModelConfiguration(
                schema: schema,
                url: location.storeURL,
                cloudKitDatabase: .none
            )
        }
    }

    public static func make(
        inMemory: Bool = false,
        environment: DaywellStoreEnvironment = .live
    ) throws -> ModelContainer {
        if !inMemory {
            let location = try resolveStoreLocation(environment: environment)
            try validateExistingStoreIfPresent(at: location.storeURL)
        }
        let schema = Schema(versionedSchema: DaywellSchemaV4.self)
        let config = try makeConfiguration(inMemory: inMemory, environment: environment)
        let container = try ModelContainer(
            for: schema,
            migrationPlan: DaywellMigrationPlan.self,
            configurations: [config]
        )
        if !inMemory {
            let location = try resolveStoreLocation(environment: environment)
            try prepareAndProtectDirectory(at: location.directoryURL)
        }
        return container
    }

    private static func validateExistingStoreIfPresent(at storeURL: URL) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: storeURL.path(), isDirectory: &isDirectory) else {
            return
        }
        if isDirectory.boolValue {
            throw DaywellStoreError.invalidStoreFile
        }
        let handle = try FileHandle(forReadingFrom: storeURL)
        defer { try? handle.close() }
        let header = try handle.read(upToCount: sqliteMagicHeader.count) ?? Data()
        if !header.isEmpty && header != sqliteMagicHeader {
            throw DaywellStoreError.invalidStoreFile
        }
    }

    private static let logger = Logger(subsystem: "app.daywell", category: "store")

    public static func openWithRecovery(
        inMemory: Bool = false,
        environment: DaywellStoreEnvironment = .live
    ) -> DaywellStoreOpenState {
        do {
            let container = try make(inMemory: inMemory, environment: environment)
            return .ready(container)
        } catch {
            logger.error("DaywellStore open failed: \(error.localizedDescription, privacy: .public)")
            return .recoveryRequired(
                message: "We couldn't open your saved data right now (\(error.localizedDescription)). Your information is still safely on this iPhone and has not been removed."
            )
        }
    }

    public static func purgeStore(environment: DaywellStoreEnvironment = .live) throws {
        let location = try resolveStoreLocation(environment: environment)
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: location.directoryURL.path()) {
            try fileManager.removeItem(at: location.directoryURL)
        }
    }

    public static func prepareAndProtectDirectory(at directoryURL: URL) throws {
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true,
            attributes: [
                .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication
            ]
        )
        try FileManager.default.setAttributes(
            [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication],
            ofItemAtPath: directoryURL.path()
        )
        var protectedURL = directoryURL
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try protectedURL.setResourceValues(resourceValues)
    }
}
