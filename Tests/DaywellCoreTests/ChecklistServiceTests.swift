import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-PREP-001 to DW-PREP-004 Checklist Service & Repository")
struct ChecklistServiceTests {
    @Test("DW-PREP-001 Create, rename, and delete checklist with cascade deletion of items and runs")
    @MainActor
    func createRenameAndCascadeDeleteChecklist() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let repo = SwiftDataChecklistRepository(context: context)
        let service = ChecklistService(repository: repo)

        let created = try service.createChecklist(
            title: "  Hospital bag  ",
            summary: "  Things to pack  "
        )
        #expect(created.title == "Hospital bag")
        #expect(created.summary == "Things to pack")
        #expect(created.items.isEmpty)

        // Empty or whitespace title throws validation error
        #expect(throws: DaywellValidationError.emptyChecklistTitle) {
            _ = try service.createChecklist(title: "   ")
        }

        // Rename checklist
        let renamed = try service.renameChecklist(
            id: created.id,
            title: "Clinic visit bag",
            summary: nil
        )
        #expect(renamed.title == "Clinic visit bag")
        #expect(renamed.summary == nil)

        // Add an item and start a run
        let item = try service.addItem(to: created.id, title: "Charged phone")
        #expect(item.title == "Charged phone")
        let run = try service.startOrActiveRun(for: created.id)
        _ = try service.toggleItemInRun(runID: run.id, itemID: item.id)

        // Delete checklist cascades to items and runs
        try service.deleteChecklist(id: created.id)
        #expect(try service.allChecklists().isEmpty)

        let remainingItems = try context.fetch(FetchDescriptor<ChecklistItem>())
        let remainingRuns = try context.fetch(FetchDescriptor<ChecklistRun>())
        #expect(remainingItems.isEmpty)
        #expect(remainingRuns.isEmpty)
    }

    @Test("DW-PREP-001 Add, edit, reorder, and delete checklist items and persist sortOrder across restart")
    @MainActor
    func addEditReorderDeleteItemsAndPersistSortOrder() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellChecklistPersist-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempDir }
        )

        let checklistID: UUID
        let item1ID: UUID
        let item2ID: UUID
        let item3ID: UUID

        do {
            let container = try DaywellStore.make(inMemory: false, environment: env)
            let repo = SwiftDataChecklistRepository(context: container.mainContext)
            let service = ChecklistService(repository: repo)

            let checklist = try service.createChecklist(title: "Morning prep")
            checklistID = checklist.id

            let i1 = try service.addItem(to: checklistID, title: "First item")
            let i2 = try service.addItem(to: checklistID, title: "Second item")
            let i3 = try service.addItem(to: checklistID, title: "Third item")
            item1ID = i1.id
            item2ID = i2.id
            item3ID = i3.id

            #expect(i1.sortOrder == 0)
            #expect(i2.sortOrder == 1)
            #expect(i3.sortOrder == 2)

            // Edit item title
            let updatedI2 = try service.updateItem(id: item2ID, title: "  Updated second  ")
            #expect(updatedI2.title == "Updated second")

            // Empty item title throws
            #expect(throws: DaywellValidationError.emptyChecklistItemTitle) {
                _ = try service.addItem(to: checklistID, title: "   ")
            }

            // Reorder: move item3 first, then item1, then item2
            let reordered = try service.reorderItems(
                in: checklistID,
                orderedItemIDs: [item3ID, item1ID, item2ID]
            )
            #expect(reordered.items.map(\.id) == [item3ID, item1ID, item2ID])
            #expect(reordered.items.map(\.sortOrder) == [0, 1, 2])
        }

        // Reopen container ("app restart") and verify sortOrder persisted
        do {
            let reopened = try DaywellStore.make(inMemory: false, environment: env)
            let repo = SwiftDataChecklistRepository(context: reopened.mainContext)
            let service = ChecklistService(repository: repo)

            let loaded = try #require(try service.checklist(id: checklistID))
            #expect(loaded.items.map(\.id) == [item3ID, item1ID, item2ID])
            #expect(loaded.items.map(\.title) == ["Third item", "First item", "Updated second"])
            #expect(loaded.items.map(\.sortOrder) == [0, 1, 2])

            // Delete middle item (item1ID) and verify remaining items re-index cleanly
            let afterDelete = try service.deleteItem(id: item1ID, in: checklistID)
            #expect(afterDelete.items.map(\.id) == [item3ID, item2ID])
            #expect(afterDelete.items.map(\.sortOrder) == [0, 1])
        }
    }

    @Test("DW-PREP-002 Starter templates create ordinary checklists owned by the user")
    @MainActor
    func starterTemplatesBecomeUserOwnedChecklists() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataChecklistRepository(context: container.mainContext)
        let service = ChecklistService(repository: repo)

        // All 4 required starter templates exist
        let templates = ChecklistTemplateKind.allCases
        #expect(templates.map(\.displayTitle) == ["Treatment day", "Appointment", "Groceries", "Rest day"])

        let created = try service.addStarterTemplate(.treatmentDay)
        #expect(created.title == "Treatment day")
        #expect(created.templateKind == .treatmentDay)
        #expect(!created.items.isEmpty)
        #expect(created.items.map(\.sortOrder) == Array(0..<created.items.count))

        // User fully owns the checklist: can rename, edit items, add items, or delete
        let renamed = try service.renameChecklist(id: created.id, title: "My treatment day", summary: "Custom note")
        #expect(renamed.title == "My treatment day")
        let firstItem = try #require(renamed.items.first)
        let editedItem = try service.updateItem(id: firstItem.id, title: "My favorite blanket")
        #expect(editedItem.title == "My favorite blanket")

        try service.deleteChecklist(id: created.id)
        #expect(try service.allChecklists().isEmpty)
    }

    @Test("DW-PREP-003 Use a checklist via ChecklistRun, check off items, and reset without altering items")
    @MainActor
    func useChecklistAndResetRun() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataChecklistRepository(context: container.mainContext)
        let service = ChecklistService(repository: repo)

        let checklist = try service.addStarterTemplate(.restDay)
        let originalItemTitles = checklist.items.map(\.title)
        let originalItemIDs = checklist.items.map(\.id)
        let firstID = try #require(originalItemIDs.first)
        let secondID = try #require(originalItemIDs.dropFirst().first)

        // Start using checklist creates a ChecklistRun
        let run = try service.startOrActiveRun(for: checklist.id)
        #expect(run.checklistID == checklist.id)
        #expect(run.checkedItemIDs.isEmpty)

        // Check items off
        let afterFirstCheck = try service.toggleItemInRun(runID: run.id, itemID: firstID)
        #expect(afterFirstCheck.checkedItemIDs == [firstID])

        let afterSecondCheck = try service.toggleItemInRun(runID: run.id, itemID: secondID)
        #expect(Set(afterSecondCheck.checkedItemIDs) == Set([firstID, secondID]))

        // Toggling again unchecks
        let afterUncheckFirst = try service.toggleItemInRun(runID: run.id, itemID: firstID)
        #expect(afterUncheckFirst.checkedItemIDs == [secondID])

        // Reset clears all checked items while leaving checklist items untouched
        let resetRun = try service.resetRun(runID: run.id)
        #expect(resetRun.checkedItemIDs.isEmpty)

        let reloadedChecklist = try #require(try service.checklist(id: checklist.id))
        #expect(reloadedChecklist.items.map(\.id) == originalItemIDs)
        #expect(reloadedChecklist.items.map(\.title) == originalItemTitles)
    }

    @Test("DW-PREP-004 Link a checklist to a date or task and surface linked checklists on Today")
    @MainActor
    func linkChecklistToDateOrTaskForToday() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let repo = SwiftDataChecklistRepository(context: context)
        let service = ChecklistService(repository: repo)

        let today = try LocalDay(isoString: "2026-11-07")
        let tomorrow = try LocalDay(isoString: "2026-11-08")

        // Create two tasks: one on today, one on tomorrow
        let todayTask = TaskItem(title: "Oncology appointment", priority: .essential, effort: 3, scheduledDay: today)
        let tomorrowTask = TaskItem(title: "Grocery delivery", priority: .optional, effort: 2, scheduledDay: tomorrow)
        context.insert(todayTask)
        context.insert(tomorrowTask)
        try context.save()

        let cDateLinked = try service.createChecklist(title: "Treatment day prep")
        let cTaskLinked = try service.createChecklist(title: "Questions for doctor")
        let cTomorrowLinked = try service.createChecklist(title: "Tomorrow groceries")
        let cUnlinked = try service.createChecklist(title: "General rest day")

        _ = try service.linkChecklist(id: cDateLinked.id, toDay: today, taskID: nil)
        _ = try service.linkChecklist(id: cTaskLinked.id, toDay: nil, taskID: todayTask.id)
        _ = try service.linkChecklist(id: cTomorrowLinked.id, toDay: tomorrow, taskID: tomorrowTask.id)

        let todayLinked = try service.checklistsForDay(today)
        #expect(Set(todayLinked.map(\.id)) == Set([cDateLinked.id, cTaskLinked.id]))
        #expect(!todayLinked.map(\.id).contains(cTomorrowLinked.id))
        #expect(!todayLinked.map(\.id).contains(cUnlinked.id))

        let tomorrowLinked = try service.checklistsForDay(tomorrow)
        #expect(tomorrowLinked.map(\.id) == [cTomorrowLinked.id])
    }
}
