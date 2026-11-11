import Foundation
import Testing
@testable import DaywellCore

@Suite("DW-PRIV-002 & DW-PRIV-003 & DW-PRIV-007 Privacy hardening and audit")
struct PrivacyAuditTests {
    private var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test("DW-PRIV-002 No networking APIs anywhere in the codebase")
    func noNetworkingAPIsScan() throws {
        let forbiddenTokens = [
            "URLSession",
            "URLRequest",
            "NWConnection",
            "NWPathMonitor",
            "WKWebView",
            "SFSafariViewController",
            "import WebKit",
            "import SafariServices",
            "import Network"
        ]

        let scanDirectories = ["Sources", "Daywell", "DaywellWidgets"]
        let fileManager = FileManager.default

        for dir in scanDirectories {
            let dirURL = repoRoot.appending(path: dir)
            guard let enumerator = fileManager.enumerator(at: dirURL, includingPropertiesForKeys: [.isRegularFileKey]) else {
                continue
            }

            for case let fileURL as URL in enumerator {
                guard fileURL.pathExtension == "swift" else { continue }
                let content = try String(contentsOf: fileURL, encoding: .utf8)
                for token in forbiddenTokens {
                    #expect(
                        !content.contains(token),
                        "Found forbidden networking token '\(token)' in file \(fileURL.lastPathComponent)"
                    )
                }
            }
        }
    }

    @Test("DW-PRIV-007 PrivacyInfo.xcprivacy exists and declares no tracking and no collected data")
    func privacyManifestValidation() throws {
        let manifestURL = repoRoot.appending(path: "Daywell/PrivacyInfo.xcprivacy")
        #expect(FileManager.default.fileExists(atPath: manifestURL.path()))

        let data = try Data(contentsOf: manifestURL)
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        #expect(plist != nil)

        let tracking = plist?["NSPrivacyTracking"] as? Bool
        #expect(tracking == false)

        let collectedData = plist?["NSPrivacyCollectedDataTypes"] as? [[String: Any]]
        #expect(collectedData?.isEmpty == true)

        let accessedAPITypes = plist?["NSPrivacyAccessedAPITypes"] as? [[String: Any]]
        #expect(accessedAPITypes != nil)
        #expect(!accessedAPITypes!.isEmpty)
    }

    @Test("DW-PRIV-003 Backup exclusion and file protection on store directory")
    func backupExclusionAndFileProtectionOnStore() throws {
        let tempRoot = URL(fileURLWithPath: "/tmp/daywell-privacy-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempRoot) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempRoot }
        )

        let location = try DaywellStore.resolveStoreLocation(environment: env)
        try DaywellStore.prepareAndProtectDirectory(at: location.directoryURL)

        let resourceValues = try location.directoryURL.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(resourceValues.isExcludedFromBackup == true)

        let attributes = try FileManager.default.attributesOfItem(atPath: location.directoryURL.path())
        let protection = attributes[.protectionKey] as? FileProtectionType
        #expect(protection == .completeUntilFirstUserAuthentication)
    }
}
