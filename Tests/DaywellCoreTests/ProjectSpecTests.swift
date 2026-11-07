import Foundation
import Testing

@Suite("DW-FND-001 & DW-FND-002 & DW-FND-008 Project configuration")
struct ProjectSpecTests {
    private var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @Test("DW-FND-001 project.yml defines Daywell, DaywellWidgets, DaywellUITests, DaywellCore, iOS 18, iPhone only")
    func projectYamlDefinesExpectedTargetsAndPlatform() throws {
        let projectYmlURL = repoRoot.appending(path: "project.yml")
        let contents = try String(contentsOf: projectYmlURL, encoding: .utf8)

        #expect(contents.contains("Daywell:"))
        #expect(contents.contains("DaywellWidgets:"))
        #expect(contents.contains("DaywellUITests:"))
        #expect(contents.contains("DaywellCore:"))
        #expect(contents.contains(#"IPHONEOS_DEPLOYMENT_TARGET: "18.0""#))
        #expect(contents.contains(#"TARGETED_DEVICE_FAMILY: "1""#))

        let gitignoreURL = repoRoot.appending(path: ".gitignore")
        let gitignore = try String(contentsOf: gitignoreURL, encoding: .utf8)
        #expect(gitignore.contains("Daywell.xcodeproj"))
    }

    @Test("DW-FND-002 project.yml enforces Swift 6, complete concurrency, and warnings as errors")
    func projectYamlEnforcesStrictBuildSettings() throws {
        let projectYmlURL = repoRoot.appending(path: "project.yml")
        let contents = try String(contentsOf: projectYmlURL, encoding: .utf8)

        #expect(contents.contains(#"SWIFT_VERSION: "6.0""#))
        #expect(contents.contains("SWIFT_STRICT_CONCURRENCY: complete"))
        #expect(contents.contains("SWIFT_TREAT_WARNINGS_AS_ERRORS: YES"))
    }

    @Test("DW-FND-008 DesignGalleryView is guarded by #if DEBUG so it is excluded from Release builds")
    func designGalleryIsDebugOnly() throws {
        let galleryURL = repoRoot.appending(path: "Daywell/Views/DesignGalleryView.swift")
        let contents = try String(contentsOf: galleryURL, encoding: .utf8)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        #expect(contents.hasPrefix("#if DEBUG"))
        #expect(contents.hasSuffix("#endif"))
    }

    @Test("DW-FND-009 scripts/test.sh runs swift test, xcodegen generate, and xcodebuild test, and CI workflow exists")
    func testScriptAndCIWorkflowExist() throws {
        let scriptURL = repoRoot.appending(path: "scripts/test.sh")
        let script = try String(contentsOf: scriptURL, encoding: .utf8)
        #expect(script.contains("set -euo pipefail"))
        #expect(script.contains("swift test"))
        #expect(script.contains("xcodegen generate"))
        #expect(script.contains("xcodebuild test"))

        let ciURL = repoRoot.appending(path: ".github/workflows/ci.yml")
        let ci = try String(contentsOf: ciURL, encoding: .utf8)
        #expect(ci.contains("swift test"))
    }
}
