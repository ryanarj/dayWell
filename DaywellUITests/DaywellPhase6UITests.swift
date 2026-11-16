import XCTest

@MainActor
final class DaywellPhase6UITests: XCTestCase {

    func testDWUX001OnboardingFlowOnFirstLaunch() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory", "--uitesting-show-onboarding"]
        app.launch()

        // Page 1: Welcome to Daywell
        let welcomeTitle = app.staticTexts["Welcome to Daywell"]
        XCTAssertTrue(welcomeTitle.waitForExistence(timeout: 5))

        let nextButton = app.buttons["Next page button"]
        XCTAssertTrue(nextButton.exists)
        nextButton.tap()

        // Page 2: Not a medical app
        let medicalTitle = app.staticTexts["Not a medical app"]
        XCTAssertTrue(medicalTitle.waitForExistence(timeout: 3))
        nextButton.tap()

        // Page 3: Private to your iPhone
        let privateTitle = app.staticTexts["Private to your iPhone"]
        XCTAssertTrue(privateTitle.waitForExistence(timeout: 3))

        let getStartedButton = app.buttons["Get started button"]
        XCTAssertTrue(getStartedButton.exists)
        getStartedButton.tap()

        // Should now see Today view and Settings button
        let settingsButton = app.buttons["Settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
    }

    func testDWPRIV004And005And006SettingsPrivacyAndResetFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // Open Settings
        let settingsButton = app.buttons["Settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        // Verify App Lock toggle
        let appLockToggle = app.switches["App lock toggle"]
        XCTAssertTrue(appLockToggle.waitForExistence(timeout: 3))
        XCTAssertEqual(appLockToggle.value as? String, "0") // Defaults to off

        // Verify Export sheet
        let exportButton = app.buttons["Export encrypted backup button"]
        XCTAssertTrue(exportButton.waitForExistence(timeout: 3))
        exportButton.tap()

        let exportTitle = app.navigationBars["Export Backup"]
        XCTAssertTrue(exportTitle.waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()

        // Verify Import sheet
        let importButton = app.buttons["Import encrypted backup button"]
        XCTAssertTrue(importButton.waitForExistence(timeout: 3))
        importButton.tap()

        let importTitle = app.navigationBars["Import Backup"]
        XCTAssertTrue(importTitle.waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()

        // Verify Review Onboarding from Settings
        let reviewOnboardingButton = app.buttons["View onboarding guide button"]
        XCTAssertTrue(reviewOnboardingButton.waitForExistence(timeout: 3))
        reviewOnboardingButton.tap()

        let welcomeTitle = app.staticTexts["Welcome to Daywell"]
        XCTAssertTrue(welcomeTitle.waitForExistence(timeout: 3))
        let doneButton = app.buttons["Done reviewing onboarding"]
        XCTAssertTrue(doneButton.waitForExistence(timeout: 3))
        doneButton.tap()

        // Verify Delete all my data double confirmation alerts
        let deleteButton = app.buttons["Delete all my data button"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 3))
        deleteButton.tap()

        // First alert
        let firstAlert = app.alerts["Delete all my data?"]
        XCTAssertTrue(firstAlert.waitForExistence(timeout: 3))
        firstAlert.buttons["Delete all data"].tap()

        // Second alert
        let secondAlert = app.alerts["Are you completely sure?"]
        XCTAssertTrue(secondAlert.waitForExistence(timeout: 3))
        secondAlert.buttons["Cancel"].tap()

        app.buttons["Done"].tap()
    }

    func testDWPRIV004AppLockCoverShownOnLaunchWhenEnabled() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory", "--uitesting-app-lock"]
        app.launch()

        let lockedTitle = app.staticTexts["Daywell is locked"]
        XCTAssertTrue(lockedTitle.waitForExistence(timeout: 5))

        let unlockButton = app.buttons["Unlock Daywell button"]
        XCTAssertTrue(unlockButton.exists)
    }

    func testDWUX002AccessibilityAuditAcrossTabs() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5))
        let auditTypes: XCUIAccessibilityAuditType = [
            .hitRegion,
            .sufficientElementDescription,
            .elementDetection,
            .textClipped
        ]
        try app.performAccessibilityAudit(for: auditTypes) { issue in
            // Ignore ScrollView bottom-fold clipping on starter template rows below EmptyState
            issue.auditType == .textClipped && issue.element?.label == "Appointment"
        }

        let tabNames = ["Tasks tab", "Prepare tab", "Reflect tab", "Today tab"]
        for name in tabNames {
            let tabButton = app.tabBars.buttons[name]
            XCTAssertTrue(tabButton.waitForExistence(timeout: 3))
            tabButton.tap()
            try app.performAccessibilityAudit(for: auditTypes) { issue in
                issue.auditType == .textClipped && issue.element?.label == "Appointment"
            }
        }
    }
}
