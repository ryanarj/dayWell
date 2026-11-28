import XCTest

@MainActor
final class DaywellPhase2UITests: XCTestCase {
    func testDWENERGY001To004AndDWTODAY001To002EnergyCheckInAndHistory() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // DW-TODAY-001 Subtext
        XCTAssertTrue(app.staticTexts["Let's make today manageable."].waitForExistence(timeout: 5))

        // DW-TODAY-002 Invite state
        let energyCardPrompt = app.staticTexts["How much room do you have today?"]
        XCTAssertTrue(energyCardPrompt.exists)

        // DW-EASE-001 One tap on the inline selector saves today's energy
        let level4Button = app.buttons["Energy 4 of 5, Good"]
        XCTAssertTrue(level4Button.waitForExistence(timeout: 3))
        level4Button.tap()

        // DW-TODAY-002 Recorded state on Today screen
        XCTAssertTrue(app.staticTexts["4 / 5"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["A good amount of room today."].exists)
        XCTAssertFalse(app.buttons["Energy 4 of 5, Good"].exists)

        // DW-ENERGY-001..004 Open energy sheet, add a note, view history
        app.staticTexts["4 / 5"].tap()
        let historyHeader = app.staticTexts["Personal energy history"]
        XCTAssertTrue(historyHeader.waitForExistence(timeout: 3))

        let noteField = app.textFields["Energy note field"]
        if noteField.exists {
            noteField.tap()
            noteField.typeText("Feeling steady")
        }

        let saveButton = app.buttons["Save energy"]
        XCTAssertTrue(saveButton.exists)
        saveButton.tap()

        XCTAssertTrue(app.staticTexts["4 / 5"].waitForExistence(timeout: 3))
    }

    func testDWEASE001InlineCheckInLinkOpensNotesAndHistory() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        let link = app.buttons["Add an energy note or see history"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()

        XCTAssertTrue(app.staticTexts["Personal energy history"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Save energy"].exists)
    }

    func testDWTODAY003To005And007QuickAddProgressRingAndGentleDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // DW-TODAY-003 Empty state & DW-TODAY-004 Progress ring
        XCTAssertTrue(app.staticTexts["Nothing planned. That's allowed."].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["0 of 0 done"].exists)

        // DW-TODAY-005 Quick add Essential task
        let quickAdd = app.buttons["Quick add task"]
        XCTAssertTrue(quickAdd.exists)
        quickAdd.tap()

        let titleField = app.textFields["Quick add title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Take morning meds")

        app.buttons["Priority option Essential"].tap()
        app.buttons["Add to today"].tap()

        XCTAssertTrue(app.staticTexts["Take morning meds"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["0 of 1 done"].exists)

        // Quick add Optional task
        quickAdd.tap()
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Water plants")
        app.buttons["Add to today"].tap()

        XCTAssertTrue(app.staticTexts["Water plants"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["0 of 2 done"].exists)

        // DW-TODAY-007 Gentle Day mode hides Optional and Can-wait tasks
        let gentleDayToggle = app.buttons["Gentle Day toggle"]
        XCTAssertTrue(gentleDayToggle.exists)
        gentleDayToggle.tap()

        XCTAssertTrue(app.staticTexts["Take morning meds"].exists)
        XCTAssertFalse(app.staticTexts["Water plants"].exists)

        // Turn Gentle Day off -> Optional task reappears
        gentleDayToggle.tap()
        XCTAssertTrue(app.staticTexts["Water plants"].waitForExistence(timeout: 2))

        // DW-TASK-004 Complete task updates progress ring
        let completeMeds = app.buttons["Complete Take morning meds"]
        XCTAssertTrue(completeMeds.exists)
        completeMeds.tap()

        XCTAssertTrue(app.staticTexts["1 of 2 done"].waitForExistence(timeout: 3))
    }

    func testDWEASE002TodayRowActionsMenuAndMoveToTomorrow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // Quick add a task to Today
        let quickAdd = app.buttons["Quick add task"]
        XCTAssertTrue(quickAdd.waitForExistence(timeout: 5))
        quickAdd.tap()

        let titleField = app.textFields["Quick add title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Pick up groceries")
        app.buttons["Add to today"].tap()

        XCTAssertTrue(app.staticTexts["Pick up groceries"].waitForExistence(timeout: 3))

        // DW-EASE-002 Ellipsis menu provides direct row actions
        let actionsButton = app.buttons["Actions for Pick up groceries"]
        XCTAssertTrue(actionsButton.waitForExistence(timeout: 3))
        actionsButton.tap()

        let moveToTomorrow = app.buttons["Move to tomorrow"]
        XCTAssertTrue(moveToTomorrow.waitForExistence(timeout: 3))
        moveToTomorrow.tap()

        // Moved task disappears from Today priorities
        let taskText = app.staticTexts["Pick up groceries"]
        XCTAssertTrue(taskText.waitForNonExistence(timeout: 2))

        // DW-EASE-003 Undo toast appears with Undo button; tapping Undo restores the task to Today
        let undoButton = app.buttons["Undo"]
        XCTAssertTrue(undoButton.waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Moved to tomorrow"].exists)
        undoButton.tap()

        XCTAssertTrue(app.staticTexts["Pick up groceries"].waitForExistence(timeout: 3))
    }

    func testDWEASE004EffortBudgetHintActionTurnsOnGentleDay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // 1. Set energy to level 1 (budget = 3)
        let level1Button = app.buttons["Energy 1 of 5, Resting"]
        XCTAssertTrue(level1Button.waitForExistence(timeout: 5))
        level1Button.tap()

        // 2. Add an Essential task with default effort 2 (total 2 <= 3, fits comfortably)
        let quickAdd = app.buttons["Quick add task"]
        XCTAssertTrue(quickAdd.waitForExistence(timeout: 3))
        quickAdd.tap()

        let titleField = app.textFields["Quick add title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Morning stretches")
        app.buttons["Priority option Essential"].tap()
        app.buttons["Add to today"].tap()

        // 3. Add an Optional task with effort 2 (total 4 > 3 -> over budget)
        quickAdd.tap()
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Read article")
        app.buttons["Add to today"].tap()

        // DW-EASE-004 Effort hint banner offers "Turn on Gentle Day" action
        let turnOnGentleDayButton = app.buttons["Turn on Gentle Day"]
        XCTAssertTrue(turnOnGentleDayButton.waitForExistence(timeout: 3))
        turnOnGentleDayButton.tap()

        // Gentle Day is now active: toggle reflects active state, optional task rests
        XCTAssertTrue(app.staticTexts["Gentle Day on"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Read article"].exists)
        XCTAssertTrue(app.staticTexts["Morning stretches"].exists)
    }

    func testDWTODAY006BringForwardBannerMovesEarlierTasks() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory", "--uitesting-seed-earlier-task"]
        app.launch()

        let bannerText = app.staticTexts["Bring 1 unfinished task to today?"]
        XCTAssertTrue(bannerText.waitForExistence(timeout: 5))

        let bringButton = app.buttons["Bring to today"]
        XCTAssertTrue(bringButton.exists)
        bringButton.tap()

        XCTAssertFalse(bannerText.exists)
        XCTAssertTrue(app.staticTexts["Call pharmacy"].waitForExistence(timeout: 3))
    }

    func testDWTASK001To006TasksScreenCreateEditAndRemoveWithConfirmation() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        let tasksTab = app.tabBars.firstMatch.buttons["Tasks tab"]
        XCTAssertTrue(tasksTab.waitForExistence(timeout: 5))
        tasksTab.tap()

        let addTaskButton = app.buttons["Add task"]
        XCTAssertTrue(addTaskButton.waitForExistence(timeout: 3))
        addTaskButton.tap()

        // DW-TASK-001 Empty title hint & disabled save
        XCTAssertTrue(app.staticTexts["Let's add a short title first."].waitForExistence(timeout: 3))
        let saveTaskButton = app.buttons["Save task"]
        XCTAssertFalse(saveTaskButton.isEnabled)

        let titleField = app.textFields["Task title field"]
        titleField.tap()
        titleField.typeText("Pack clinic bag")

        XCTAssertTrue(saveTaskButton.isEnabled)
        saveTaskButton.tap()

        XCTAssertTrue(app.staticTexts["Pack clinic bag"].waitForExistence(timeout: 3))

        // DW-TASK-003 Edit task
        app.staticTexts["Pack clinic bag"].tap()
        let editTitleField = app.textFields["Task title field"]
        XCTAssertTrue(editTitleField.waitForExistence(timeout: 3))

        // DW-TASK-005 Delete confirmation inside task editor or row
        let removeButton = app.buttons["Remove task button"]
        XCTAssertTrue(removeButton.exists)
        removeButton.tap()

        XCTAssertTrue(app.staticTexts["Remove this task? You can't undo this."].waitForExistence(timeout: 3))
        app.buttons["Confirm remove task"].tap()

        XCTAssertFalse(app.staticTexts["Pack clinic bag"].waitForExistence(timeout: 2))
    }

    func testDWEASE005QuickAddKeyboardSubmitAndWhenEffortPills() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-in-memory"]
        app.launch()

        // 1. Submit on keyboard Done with defaults (Today, Effort 2)
        let quickAdd = app.buttons["Quick add task"]
        XCTAssertTrue(quickAdd.waitForExistence(timeout: 5))
        quickAdd.tap()

        let titleField = app.textFields["Quick add title field"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Keyboard submit task\n")

        // Task should appear on Today with zero extra taps
        XCTAssertTrue(app.staticTexts["Keyboard submit task"].waitForExistence(timeout: 3))

        // 2. Schedule for Tomorrow with custom effort 4
        quickAdd.tap()
        XCTAssertTrue(titleField.waitForExistence(timeout: 3))
        titleField.typeText("Tomorrow task")

        let tomorrowPill = app.buttons["When option Tomorrow"]
        XCTAssertTrue(tomorrowPill.waitForExistence(timeout: 3))
        tomorrowPill.tap()

        let effort4Pill = app.buttons["Effort 4"]
        XCTAssertTrue(effort4Pill.waitForExistence(timeout: 3))
        effort4Pill.tap()

        let addToTomorrowButton = app.buttons["Add to tomorrow"]
        XCTAssertTrue(addToTomorrowButton.waitForExistence(timeout: 3))
        addToTomorrowButton.tap()

        // It should NOT appear on Today
        XCTAssertTrue(app.staticTexts["Tomorrow task"].waitForNonExistence(timeout: 2))

        // Switch to Tasks tab to verify it appears in Upcoming
        let tasksTab = app.tabBars.firstMatch.buttons["Tasks tab"]
        XCTAssertTrue(tasksTab.waitForExistence(timeout: 3))
        tasksTab.tap()

        XCTAssertTrue(app.staticTexts["Tomorrow task"].waitForExistence(timeout: 3))
    }
}
