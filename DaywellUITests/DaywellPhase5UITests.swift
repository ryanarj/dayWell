import XCTest

@MainActor
final class DaywellPhase5UITests: XCTestCase {
    func testDWSYS006And007SettingsTogglesForSpotlightAndWidgetRedaction() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // Open Settings from Today
        let settingsButton = app.buttons["Settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        // DW-SYS-006: On-device Spotlight search toggle
        let spotlightToggle = app.switches["On-device Spotlight search toggle"]
        XCTAssertTrue(spotlightToggle.waitForExistence(timeout: 3))
        XCTAssertEqual(spotlightToggle.value as? String, "1") // Defaults to on

        // Toggle Spotlight off
        spotlightToggle.switches.firstMatch.tap()
        XCTAssertEqual(spotlightToggle.value as? String, "0")

        // Toggle Spotlight back on
        spotlightToggle.switches.firstMatch.tap()
        XCTAssertEqual(spotlightToggle.value as? String, "1")

        // DW-SYS-007: Hide details when locked toggle (widget redaction)
        let widgetRedactionToggle = app.switches["Hide details when locked toggle"]
        XCTAssertTrue(widgetRedactionToggle.waitForExistence(timeout: 3))
        XCTAssertEqual(widgetRedactionToggle.value as? String, "1") // Defaults to on

        // Toggle widget redaction off
        widgetRedactionToggle.switches.firstMatch.tap()
        XCTAssertEqual(widgetRedactionToggle.value as? String, "0")

        app.buttons["Done"].tap()
    }
}
