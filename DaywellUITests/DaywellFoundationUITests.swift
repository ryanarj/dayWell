import XCTest

@MainActor
final class DaywellFoundationUITests: XCTestCase {
    func testDWFND007TabShellDisplaysAllFourTabsAndEmptyStates() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

        let todayTab = tabBar.buttons["Today tab"]
        let tasksTab = tabBar.buttons["Tasks tab"]
        let prepareTab = tabBar.buttons["Prepare tab"]
        let reflectTab = tabBar.buttons["Reflect tab"]

        XCTAssertTrue(todayTab.exists)
        XCTAssertTrue(tasksTab.exists)
        XCTAssertTrue(prepareTab.exists)
        XCTAssertTrue(reflectTab.exists)

        XCTAssertTrue(app.staticTexts["Make today manageable."].waitForExistence(timeout: 2))

        tasksTab.tap()
        XCTAssertTrue(app.staticTexts["Nothing planned yet."].waitForExistence(timeout: 2))

        prepareTab.tap()
        XCTAssertTrue(app.staticTexts["Reusable checklists for recurring days."].waitForExistence(timeout: 2))

        reflectTab.tap()
        XCTAssertTrue(app.staticTexts["A quiet place to look back."].waitForExistence(timeout: 2))
    }

    func testDWPREP001To004ChecklistsTemplatesRunResetAndLinkToToday() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DaywellInMemoryStore", "YES", "-DaywellTestHour", "10"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))
        tabBar.buttons["Prepare tab"].tap()

        // DW-PREP-002 Starter templates visible on Prepare
        XCTAssertTrue(app.buttons["Add starter template Treatment day"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Add starter template Appointment"].exists)
        XCTAssertTrue(app.buttons["Add starter template Groceries"].exists)
        XCTAssertTrue(app.buttons["Add starter template Rest day"].exists)

        // Add Rest day template
        app.buttons["Add starter template Rest day"].tap()
        let restDayCell = app.buttons["Open checklist Rest day"]
        XCTAssertTrue(restDayCell.waitForExistence(timeout: 2))
        restDayCell.tap()

        // DW-PREP-003 Use checklist & Reset
        let firstItemToggle = app.buttons["Toggle item Fresh glass of water nearby"]
        XCTAssertTrue(firstItemToggle.waitForExistence(timeout: 2))
        firstItemToggle.tap()
        XCTAssertTrue(app.staticTexts["1 of 4 checked"].waitForExistence(timeout: 2))

        let resetButton = app.buttons["Reset checklist"]
        XCTAssertTrue(resetButton.exists)
        resetButton.tap()
        XCTAssertTrue(app.staticTexts["0 of 4 checked"].waitForExistence(timeout: 2))

        // DW-PREP-004 Link checklist to today
        let linkTodayButton = app.buttons["Link to Today"]
        XCTAssertTrue(linkTodayButton.exists)
        linkTodayButton.tap()
        XCTAssertTrue(app.staticTexts["Linked to Today"].waitForExistence(timeout: 2))

        // Verify linked checklist appears on Today tab
        tabBar.buttons["Today tab"].tap()
        XCTAssertTrue(app.staticTexts["Linked checklists for today"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Rest day"].exists)
    }

    func testDWREFL001To003DailyReflectionCalendarAndEveningPrompt() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-DaywellInMemoryStore", "YES", "-DaywellTestHour", "18"]
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 5))

        // DW-REFL-003 After 17:00, Today shows dismissible "A moment to reflect?" banner
        XCTAssertTrue(app.staticTexts["A moment to reflect?"].waitForExistence(timeout: 2))

        // Navigate to Reflect tab
        tabBar.buttons["Reflect tab"].tap()

        // DW-REFL-001 Answer reflection prompt and save
        let wentWellField = app.textFields["What went well prompt field"]
        XCTAssertTrue(wentWellField.waitForExistence(timeout: 2))
        wentWellField.tap()
        wentWellField.typeText("Warm tea on the porch")

        let saveButton = app.buttons["Save reflection"]
        XCTAssertTrue(saveButton.exists)
        saveButton.tap()

        // DW-REFL-002 Past reflections calendar shows saved entry
        XCTAssertTrue(app.staticTexts["Warm tea on the porch"].waitForExistence(timeout: 2))

        // Returning to Today after saving reflection hides the evening banner
        tabBar.buttons["Today tab"].tap()
        XCTAssertFalse(app.staticTexts["A moment to reflect?"].exists)
    }

    func testDWFND008DebugDesignGalleryDisplaysComponents() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        let galleryButton = app.buttons["Open Design Gallery"]
        XCTAssertTrue(galleryButton.waitForExistence(timeout: 5))
        galleryButton.tap()

        XCTAssertTrue(app.navigationBars["Design Gallery"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Light & Dark Preview"].exists)
        XCTAssertTrue(app.staticTexts["Accessibility Dynamic Type Preview"].exists)
    }
}
