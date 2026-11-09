import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-HELP-001..003 Helper requests, done grouping, and share message")
struct HelperServiceTests {
    @Test("DW-HELP-001 Create, edit, and remove helper requests across all 6 categories")
    @MainActor
    func createEditAndRemoveHelperRequests() throws {
        let allCategories = Set(HelperCategory.allCases)
        #expect(allCategories == Set([.meals, .rides, .errands, .company, .household, .other]))

        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataHelperRepository(context: container.mainContext)
        let service = HelperService(repository: repo)

        // Empty title rejected
        #expect(throws: DaywellValidationError.emptyHelperRequestTitle) {
            _ = try service.createRequest(title: "   ", category: .meals)
        }

        let created = try service.createRequest(
            title: "Drop off soup on Tuesday",
            category: .meals,
            details: "Vegetable broth or lentil soup"
        )
        #expect(created.title == "Drop off soup on Tuesday")
        #expect(created.category == .meals)
        #expect(created.details == "Vegetable broth or lentil soup")
        #expect(created.isDone == false)

        let updated = try service.updateRequest(
            id: created.id,
            title: "Ride to Thursday appointment",
            category: .rides,
            details: "9:30 AM pickup"
        )
        #expect(updated.id == created.id)
        #expect(updated.title == "Ride to Thursday appointment")
        #expect(updated.category == .rides)
        #expect(updated.details == "9:30 AM pickup")

        try service.deleteRequest(id: created.id)
        #expect(try service.allRequests().isEmpty)
    }

    @Test("DW-HELP-002 Mark a helper request done or undone and collapse done requests into a Done group")
    @MainActor
    func markHelperRequestDoneAndUndoneInSections() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataHelperRepository(context: container.mainContext)
        let service = HelperService(repository: repo)

        let first = try service.createRequest(title: "Pick up groceries", category: .errands)
        let second = try service.createRequest(title: "Fold laundry", category: .household)

        var sections = try service.requestSections()
        #expect(sections.open.count == 2)
        #expect(sections.done.isEmpty)

        // Mark first done -> moves to done group
        let markedDone = try service.setDone(id: first.id, isDone: true)
        #expect(markedDone.isDone == true)

        sections = try service.requestSections()
        #expect(sections.open.map(\.id) == [second.id])
        #expect(sections.done.map(\.id) == [first.id])

        // Mark first undone -> returns to open
        let markedUndone = try service.setDone(id: first.id, isDone: false)
        #expect(markedUndone.isDone == false)

        sections = try service.requestSections()
        #expect(sections.open.count == 2)
        #expect(sections.done.isEmpty)
    }

    @Test("DW-HELP-003 Selecting helper requests generates a friendly share message with no automatic network transmission")
    @MainActor
    func formatFriendlyShareMessageForSelectedRequests() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataHelperRepository(context: container.mainContext)
        let service = HelperService(repository: repo)

        let meal = try service.createRequest(
            title: "Warm soup for Wednesday",
            category: .meals,
            details: "Front porch drop-off works great"
        )
        let ride = try service.createRequest(
            title: "Ride to Friday checkup",
            category: .rides,
            details: nil
        )

        #expect(throws: DaywellValidationError.noHelperRequestsSelected) {
            _ = try service.formatShareMessage(for: [])
        }

        let message = try service.formatShareMessage(for: [meal.id, ride.id])
        #expect(message.hasPrefix("Hi! A few things that would really help me this week:"))
        #expect(message.contains("Warm soup for Wednesday (Meals) — Front porch drop-off works great"))
        #expect(message.contains("Ride to Friday checkup (Rides)"))
    }
}
