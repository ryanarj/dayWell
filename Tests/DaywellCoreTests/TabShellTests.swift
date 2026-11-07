import Testing
@testable import DaywellCore

@Suite("DW-FND-007 Tab shell")
struct TabShellTests {
    @Test("DW-FND-007 Defines Today, Tasks, Prepare, Reflect tabs with DESIGN.md symbols and accessibility labels")
    func tabMetadataMatchesDesignSpec() {
        let tabs = DWAppTab.allCases
        #expect(tabs == [.today, .tasks, .prepare, .reflect])

        #expect(DWAppTab.today.title == "Today")
        #expect(DWAppTab.today.systemImage == "sun.horizon")
        #expect(!DWAppTab.today.accessibilityLabel.isEmpty)
        #expect(!DWAppTab.today.emptyTitle.isEmpty)
        #expect(!DWAppTab.today.emptyMessage.isEmpty)

        #expect(DWAppTab.tasks.title == "Tasks")
        #expect(DWAppTab.tasks.systemImage == "checklist")

        #expect(DWAppTab.prepare.title == "Prepare")
        #expect(DWAppTab.prepare.systemImage == "bag")

        #expect(DWAppTab.reflect.title == "Reflect")
        #expect(DWAppTab.reflect.systemImage == "book.closed")
    }
}
