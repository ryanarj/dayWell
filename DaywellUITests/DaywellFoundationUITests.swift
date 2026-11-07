import XCTest

@MainActor
final class DaywellFoundationUITests: XCTestCase {
    func testDWFND007TabShellDisplaysAllFourTabsAndEmptyStates() throws {
        let app = XCUIApplication()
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

    func testDWFND008DebugDesignGalleryDisplaysComponents() throws {
        let app = XCUIApplication()
        app.launch()

        let galleryButton = app.buttons["Open Design Gallery"]
        XCTAssertTrue(galleryButton.waitForExistence(timeout: 5))
        galleryButton.tap()

        XCTAssertTrue(app.navigationBars["Design Gallery"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Light & Dark Preview"].exists)
        XCTAssertTrue(app.staticTexts["Accessibility Dynamic Type Preview"].exists)
    }
}
