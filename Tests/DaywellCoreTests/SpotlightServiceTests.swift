import Foundation
import Testing
@testable import DaywellCore

@Suite("DW-SYS-006 On-device Spotlight indexing")
struct SpotlightServiceTests {

    private final class MockSpotlightIndexClient: SpotlightIndexClientProtocol, @unchecked Sendable {
        var indexedItems: [SpotlightItem] = []
        var deletedIdentifiers: [String] = []
        var didDeleteAll = false

        func index(items: [SpotlightItem]) throws {
            indexedItems.append(contentsOf: items)
        }

        func delete(identifiers: [String]) throws {
            deletedIdentifiers.append(contentsOf: identifiers)
            indexedItems.removeAll { deletedIdentifiers.contains($0.identifier) }
        }

        func deleteAll() throws {
            didDeleteAll = true
            indexedItems.removeAll()
        }

        func replace(domains: [String], with items: [SpotlightItem]) throws {
            let domainSet = Set(domains)
            indexedItems.removeAll { domainSet.contains($0.domainIdentifier) }
            indexedItems.append(contentsOf: items)
        }
    }

    @Test("DW-SYS-006 Indexing tasks and checklists produces searchable items with titles and identifiers")
    func indexTasksAndChecklistsWhenEnabled() throws {
        let client = MockSpotlightIndexClient()
        let service = SpotlightIndexingService(client: client)

        let taskID = UUID()
        let task = TaskItemSnapshot(
            id: taskID,
            title: "Pick up milk",
            notes: "Organic whole milk",
            priority: .essential,
            effort: 1,
            scheduledDay: nil,
            isCompleted: false,
            completedAt: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        let checklistID = UUID()
        let checklist = ChecklistSnapshot(
            id: checklistID,
            title: "Hospital bag",
            summary: nil,
            templateKind: nil,
            linkedDay: nil,
            linkedTaskID: nil,
            items: [],
            activeRun: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        try service.syncAll(
            tasks: [task],
            checklists: [checklist],
            isEnabled: true
        )

        #expect(client.indexedItems.count == 2)
        let indexedTask = client.indexedItems.first { $0.identifier.contains(taskID.uuidString) }
        #expect(indexedTask?.title == "Pick up milk")
        #expect(indexedTask?.domainIdentifier == SpotlightIndexingService.taskDomain)

        let indexedChecklist = client.indexedItems.first { $0.identifier.contains(checklistID.uuidString) }
        #expect(indexedChecklist?.title == "Hospital bag")
        #expect(indexedChecklist?.domainIdentifier == SpotlightIndexingService.checklistDomain)
    }

    @Test("DW-SYS-006 Turning Spotlight off deletes all indexed items")
    func turningSpotlightOffDeletesAllItems() throws {
        let client = MockSpotlightIndexClient()
        let service = SpotlightIndexingService(client: client)

        let task = TaskItemSnapshot(
            id: UUID(),
            title: "Buy stamp",
            notes: nil,
            priority: .optional,
            effort: 1,
            scheduledDay: nil,
            isCompleted: false,
            completedAt: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        try service.syncAll(tasks: [task], checklists: [], isEnabled: true)
        #expect(client.indexedItems.count == 1)

        // Turn off
        try service.syncAll(tasks: [task], checklists: [], isEnabled: false)
        #expect(client.didDeleteAll == true)
        #expect(client.indexedItems.isEmpty)
    }

    @Test("DW-SYS-006 Selecting a Spotlight result deep-links into task or checklist")
    func deepLinkParsing() {
        let taskID = UUID()
        let checklistID = UUID()

        // From identifier
        let taskLinkFromId = SpotlightDeepLink.parse(identifier: "daywell://task/\(taskID.uuidString)")
        #expect(taskLinkFromId == .task(taskID))

        let checklistLinkFromId = SpotlightDeepLink.parse(identifier: "daywell://checklist/\(checklistID.uuidString)")
        #expect(checklistLinkFromId == .checklist(checklistID))

        // From URL
        let taskURL = URL(string: "daywell://task/\(taskID.uuidString)")!
        #expect(SpotlightDeepLink.parse(url: taskURL) == .task(taskID))

        let checklistURL = URL(string: "daywell://checklist/\(checklistID.uuidString)")!
        #expect(SpotlightDeepLink.parse(url: checklistURL) == .checklist(checklistID))

        // Unknown
        #expect(SpotlightDeepLink.parse(identifier: "daywell://unknown/123") == nil)
    }

    @Test("DW-FIX-008 DaywellRoute parses task, checklist, and energy URLs and bridges pending routes")
    @MainActor
    func daywellRouteParsingAndBridge() {
        let taskID = UUID()
        let checklistID = UUID()

        let taskRoute = DaywellRoute.task(taskID)
        #expect(DaywellRoute.parse(url: taskRoute.url) == .task(taskID))
        #expect(DaywellRoute.parse(identifier: taskRoute.url.absoluteString) == .task(taskID))

        let checklistRoute = DaywellRoute.checklist(checklistID)
        #expect(DaywellRoute.parse(url: checklistRoute.url) == .checklist(checklistID))
        #expect(DaywellRoute.parse(identifier: checklistRoute.url.absoluteString) == .checklist(checklistID))

        let energyRoute = DaywellRoute.energy
        #expect(energyRoute.url.absoluteString == "daywell://energy")
        #expect(DaywellRoute.parse(url: energyRoute.url) == .energy)
        #expect(DaywellRoute.parse(identifier: "daywell://energy") == .energy)

        let bridge = DaywellRouteBridge()
        #expect(bridge.consumePendingRoute() == nil)
        bridge.enqueue(.energy)
        #expect(bridge.consumePendingRoute() == .energy)
        #expect(bridge.consumePendingRoute() == nil)
    }

    @Test("DW-FIX-007 Deleting task, skipping routine, or deleting checklist removes item from Spotlight")
    @MainActor
    func deletingEntitiesRemovesFromSpotlight() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let client = MockSpotlightIndexClient()
        let spotlight = SpotlightIndexingService(client: client)
        let today = try LocalDay(isoString: "2026-11-09") // Monday

        let taskRepo = SwiftDataTaskRepository(context: context)
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let routineRepo = SwiftDataRoutineRepository(context: context)
        let checklistRepo = SwiftDataChecklistRepository(context: context)

        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            spotlightService: spotlight
        )
        let routineService = RoutineService(
            routineRepository: routineRepo,
            taskRepository: taskRepo,
            spotlightService: spotlight
        )
        let checklistService = ChecklistService(
            repository: checklistRepo,
            spotlightService: spotlight
        )

        let createdTask = try taskService.createTask(title: "Water plants", scheduledDay: today)
        _ = try routineService.createRoutine(title: "Stretch", weekdays: [.monday])
        let routineInstances = try routineService.ensureInstances(for: today)
        let routineTask = try #require(routineInstances.first)
        let createdChecklist = try checklistService.createChecklist(title: "Groceries")

        try spotlight.syncAll(
            tasks: try taskRepo.fetchAll(),
            checklists: try checklistRepo.allChecklists(),
            isEnabled: true
        )
        #expect(client.indexedItems.count == 3)

        try taskService.deleteTask(id: createdTask.id)
        #expect(client.deletedIdentifiers.contains(DaywellRoute.task(createdTask.id).url.absoluteString))

        try routineService.skipInstance(taskID: routineTask.id, on: today)
        #expect(client.deletedIdentifiers.contains(DaywellRoute.task(routineTask.id).url.absoluteString))

        try checklistService.deleteChecklist(id: createdChecklist.id)
        #expect(client.deletedIdentifiers.contains(DaywellRoute.checklist(createdChecklist.id).url.absoluteString))
        #expect(client.indexedItems.isEmpty)
    }

    @Test("DW-FIX-007 syncAll replaces stale items in Daywell domains without triggering deleteAll")
    func syncAllReplacesStaleItemsWithoutDeleteAll() throws {
        let client = MockSpotlightIndexClient()
        let service = SpotlightIndexingService(client: client)

        let taskA = TaskItemSnapshot(
            id: UUID(),
            title: "First task",
            notes: nil,
            priority: .optional,
            effort: 2,
            scheduledDay: nil,
            isCompleted: false,
            completedAt: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
        let taskB = TaskItemSnapshot(
            id: UUID(),
            title: "Second task",
            notes: nil,
            priority: .optional,
            effort: 2,
            scheduledDay: nil,
            isCompleted: false,
            completedAt: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        try service.syncAll(tasks: [taskA, taskB], checklists: [], isEnabled: true)
        #expect(client.indexedItems.count == 2)
        #expect(client.didDeleteAll == false)

        // Sync again after taskA was removed: stale taskA should be gone, without calling deleteAll
        try service.syncAll(tasks: [taskB], checklists: [], isEnabled: true)
        #expect(client.indexedItems.count == 1)
        #expect(client.indexedItems.first?.title == "Second task")
        #expect(client.didDeleteAll == false)
    }
}
