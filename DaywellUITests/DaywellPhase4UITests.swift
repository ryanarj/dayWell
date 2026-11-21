import XCTest

@MainActor
final class DaywellPhase4UITests: XCTestCase {
    func testDWREM001To004RemindersOffByDefaultEnergyReminderTaskReminderAndPrivacy() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // Open Settings from Today
        let settingsButton = app.buttons["Settings"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 5))
        settingsButton.tap()

        // DW-REM-001 Off by default
        let energyReminderToggle = app.switches["Energy check-in reminder toggle"]
        XCTAssertTrue(energyReminderToggle.waitForExistence(timeout: 3))
        XCTAssertEqual(energyReminderToggle.value as? String, "0")

        let detailsToggle = app.switches["Show details in notifications toggle"]
        XCTAssertTrue(detailsToggle.exists)
        XCTAssertEqual(detailsToggle.value as? String, "0")

        // DW-REM-002 Turn on energy check-in reminder
        energyReminderToggle.switches.firstMatch.tap()
        XCTAssertEqual(energyReminderToggle.value as? String, "1")

        // DW-REM-004 Default notification preview is generic
        XCTAssertTrue(
            app.staticTexts["Notification preview: A gentle reminder from Daywell."]
                .waitForExistence(timeout: 2)
        )

        // Turn on "Show details in notifications"
        detailsToggle.switches.firstMatch.tap()
        XCTAssertEqual(detailsToggle.value as? String, "1")
        XCTAssertTrue(
            app.staticTexts["Notification preview: How much room do you have today?"]
                .waitForExistence(timeout: 2)
        )

        app.buttons["Done"].tap()

        // DW-REM-003 Create a task with a reminder on Tasks tab
        let tasksTab = app.tabBars.firstMatch.buttons["Tasks tab"]
        XCTAssertTrue(tasksTab.waitForExistence(timeout: 3))
        tasksTab.tap()

        app.buttons["Add task"].tap()
        let titleField = app.textFields["Task title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.tap()
        titleField.typeText("Afternoon tea check")

        let taskReminderToggle = app.switches["Task reminder toggle"]
        XCTAssertTrue(taskReminderToggle.exists)
        taskReminderToggle.switches.firstMatch.tap()
        XCTAssertEqual(taskReminderToggle.value as? String, "1")

        app.buttons["Save task"].tap()
        XCTAssertTrue(app.staticTexts["Afternoon tea check"].waitForExistence(timeout: 3))
    }

    func testDWROUT001To002CreateRoutineAndSkipForTodayOnly() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        let tasksTab = app.tabBars.firstMatch.buttons["Tasks tab"]
        XCTAssertTrue(tasksTab.waitForExistence(timeout: 5))
        tasksTab.tap()

        // Open Routines sheet
        let routinesButton = app.buttons["Routines"]
        XCTAssertTrue(routinesButton.waitForExistence(timeout: 3))
        routinesButton.tap()

        let addRoutineButton = app.buttons["Add routine"]
        XCTAssertTrue(addRoutineButton.waitForExistence(timeout: 3))
        addRoutineButton.tap()

        let titleField = app.textFields["Routine title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.tap()
        titleField.typeText("Gentle morning stretch")

        // Every day is selected by default; save routine
        app.buttons["Save routine"].tap()
        XCTAssertTrue(app.staticTexts["Gentle morning stretch"].waitForExistence(timeout: 3))

        app.buttons["Done"].tap()

        // DW-ROUT-001 Today's instance appears on Tasks
        XCTAssertTrue(app.staticTexts["Gentle morning stretch"].waitForExistence(timeout: 3))

        // DW-ROUT-002 Skip today's instance without penalty
        let skipButton = app.buttons["Skip Gentle morning stretch today"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 3))
        skipButton.tap()

        XCTAssertFalse(app.staticTexts["Gentle morning stretch"].waitForExistence(timeout: 2))

        // DW-FIX-009 Removing a routine asks for confirmation
        routinesButton.tap()
        let removeRoutineButton = app.buttons["Remove routine Gentle morning stretch"]
        XCTAssertTrue(removeRoutineButton.waitForExistence(timeout: 3))
        removeRoutineButton.tap()

        XCTAssertTrue(
            app.staticTexts["Remove this routine? You can't undo this."].waitForExistence(timeout: 3)
        )
        app.buttons["Keep"].tap()
        XCTAssertTrue(app.staticTexts["Gentle morning stretch"].exists)

        removeRoutineButton.tap()
        app.buttons["Confirm remove routine"].tap()
        XCTAssertFalse(app.staticTexts["Gentle morning stretch"].waitForExistence(timeout: 2))
    }

    func testDWHELP001To003HelperRequestsDoneGroupAndShareMessage() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        let prepareTab = app.tabBars.firstMatch.buttons["Prepare tab"]
        XCTAssertTrue(prepareTab.waitForExistence(timeout: 5))
        prepareTab.tap()

        // Open My Helpers sheet from Prepare toolbar
        let helpersButton = app.buttons["My Helpers"]
        XCTAssertTrue(helpersButton.waitForExistence(timeout: 3))
        helpersButton.tap()

        // DW-HELP-001 Create a helper request with category
        let newRequestButton = app.buttons["New helper request"]
        XCTAssertTrue(newRequestButton.waitForExistence(timeout: 3))
        newRequestButton.tap()

        let titleField = app.textFields["Helper request title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.tap()
        titleField.typeText("Warm soup on Wednesday")

        app.buttons["Helper category Meals"].tap()
        app.buttons["Save helper request"].tap()

        XCTAssertTrue(app.staticTexts["Warm soup on Wednesday"].waitForExistence(timeout: 3))

        // DW-HELP-003 Select request and verify friendly share message + share button
        let selectForShare = app.buttons["Select Warm soup on Wednesday to share"]
        XCTAssertTrue(selectForShare.waitForExistence(timeout: 2))
        selectForShare.tap()

        XCTAssertTrue(app.buttons["Share helper requests"].waitForExistence(timeout: 2))
        let previewPredicate = NSPredicate(
            format: "label CONTAINS %@",
            "Hi! A few things that would really help me this week:"
        )
        XCTAssertTrue(
            app.staticTexts.containing(previewPredicate).firstMatch.waitForExistence(timeout: 2)
        )

        // DW-HELP-002 Mark request as done -> collapses into Done group
        let markDoneButton = app.buttons["Mark request Warm soup on Wednesday done"]
        XCTAssertTrue(markDoneButton.exists)
        markDoneButton.tap()

        XCTAssertTrue(app.staticTexts["Done (1)"].waitForExistence(timeout: 2))
    }
}
