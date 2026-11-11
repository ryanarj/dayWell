import Foundation
import SwiftData

public struct ChecklistItemSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let checklistID: UUID
    public let title: String
    public let sortOrder: Int

    public init(
        id: UUID,
        checklistID: UUID,
        title: String,
        sortOrder: Int
    ) {
        self.id = id
        self.checklistID = checklistID
        self.title = title
        self.sortOrder = sortOrder
    }
}

public struct ChecklistRunSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let checklistID: UUID
    public let day: LocalDay?
    public let linkedTaskID: UUID?
    public let checkedItemIDs: [UUID]
    public let startedAt: Date
    public let finishedAt: Date?

    public init(
        id: UUID,
        checklistID: UUID,
        day: LocalDay?,
        linkedTaskID: UUID?,
        checkedItemIDs: [UUID],
        startedAt: Date,
        finishedAt: Date?
    ) {
        self.id = id
        self.checklistID = checklistID
        self.day = day
        self.linkedTaskID = linkedTaskID
        self.checkedItemIDs = checkedItemIDs
        self.startedAt = startedAt
        self.finishedAt = finishedAt
    }
}

public struct ChecklistSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let title: String
    public let summary: String?
    public let templateKind: ChecklistTemplateKind?
    public let linkedDay: LocalDay?
    public let linkedTaskID: UUID?
    public let items: [ChecklistItemSnapshot]
    public let activeRun: ChecklistRunSnapshot?
    public let createdAt: Date
    public let updatedAt: Date

    public init(
        id: UUID,
        title: String,
        summary: String?,
        templateKind: ChecklistTemplateKind?,
        linkedDay: LocalDay?,
        linkedTaskID: UUID?,
        items: [ChecklistItemSnapshot],
        activeRun: ChecklistRunSnapshot?,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.templateKind = templateKind
        self.linkedDay = linkedDay
        self.linkedTaskID = linkedTaskID
        self.items = items
        self.activeRun = activeRun
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct LinkedTaskOption: Equatable, Sendable, Identifiable {
    public let id: UUID
    public let title: String
    public let scheduledDay: LocalDay?

    public init(id: UUID, title: String, scheduledDay: LocalDay?) {
        self.id = id
        self.title = title
        self.scheduledDay = scheduledDay
    }
}

@MainActor
public protocol ChecklistRepositoryProtocol {
    func allChecklists() throws -> [ChecklistSnapshot]
    func checklist(id: UUID) throws -> ChecklistSnapshot?
    func createChecklist(
        title: String,
        summary: String?,
        templateKind: ChecklistTemplateKind?,
        itemTitles: [String],
        linkedDay: LocalDay?,
        linkedTaskID: UUID?,
        now: Date
    ) throws -> ChecklistSnapshot
    func updateChecklist(
        id: UUID,
        title: String,
        summary: String?,
        updatedAt: Date
    ) throws -> ChecklistSnapshot
    func deleteChecklist(id: UUID) throws
    func addItem(
        to checklistID: UUID,
        title: String,
        now: Date
    ) throws -> ChecklistItemSnapshot
    func updateItem(
        id: UUID,
        title: String,
        now: Date
    ) throws -> ChecklistItemSnapshot
    func reorderItems(
        in checklistID: UUID,
        orderedItemIDs: [UUID],
        now: Date
    ) throws -> ChecklistSnapshot
    func deleteItem(
        id: UUID,
        in checklistID: UUID,
        now: Date
    ) throws -> ChecklistSnapshot
    func startOrActiveRun(
        for checklistID: UUID,
        day: LocalDay?,
        linkedTaskID: UUID?,
        now: Date
    ) throws -> ChecklistRunSnapshot
    func toggleItemInRun(
        runID: UUID,
        itemID: UUID,
        now: Date
    ) throws -> ChecklistRunSnapshot
    func resetRun(
        runID: UUID,
        now: Date
    ) throws -> ChecklistRunSnapshot
    func linkChecklist(
        id: UUID,
        toDay day: LocalDay?,
        taskID: UUID?,
        now: Date
    ) throws -> ChecklistSnapshot
    func checklistsLinked(to day: LocalDay) throws -> [ChecklistSnapshot]
    func availableTasksForLinking() throws -> [LinkedTaskOption]
}

@MainActor
public final class SwiftDataChecklistRepository: ChecklistRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func allChecklists() throws -> [ChecklistSnapshot] {
        let descriptor = FetchDescriptor<Checklist>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        let fetched = try context.fetch(descriptor)
        return fetched.map(snapshot(from:))
    }

    public func checklist(id: UUID) throws -> ChecklistSnapshot? {
        guard let found = try fetchChecklist(id: id) else { return nil }
        return snapshot(from: found)
    }

    public func createChecklist(
        title: String,
        summary: String?,
        templateKind: ChecklistTemplateKind?,
        itemTitles: [String],
        linkedDay: LocalDay?,
        linkedTaskID: UUID?,
        now: Date
    ) throws -> ChecklistSnapshot {
        let checklist = Checklist(
            title: title,
            summary: summary,
            templateKind: templateKind,
            linkedDay: linkedDay,
            linkedTaskID: linkedTaskID,
            createdAt: now,
            updatedAt: now
        )
        context.insert(checklist)

        for (index, itemTitle) in itemTitles.enumerated() {
            let item = ChecklistItem(
                checklist: checklist,
                title: itemTitle,
                sortOrder: index
            )
            context.insert(item)
            checklist.items.append(item)
        }

        try context.save()
        return snapshot(from: checklist)
    }

    public func updateChecklist(
        id: UUID,
        title: String,
        summary: String?,
        updatedAt: Date
    ) throws -> ChecklistSnapshot {
        guard let existing = try fetchChecklist(id: id) else {
            throw DaywellValidationError.checklistNotFound(id)
        }
        existing.title = title
        existing.summary = summary
        existing.updatedAt = updatedAt
        try context.save()
        return snapshot(from: existing)
    }

    public func deleteChecklist(id: UUID) throws {
        guard let existing = try fetchChecklist(id: id) else {
            throw DaywellValidationError.checklistNotFound(id)
        }
        context.delete(existing)
        try context.save()
    }

    public func addItem(
        to checklistID: UUID,
        title: String,
        now: Date
    ) throws -> ChecklistItemSnapshot {
        guard let checklist = try fetchChecklist(id: checklistID) else {
            throw DaywellValidationError.checklistNotFound(checklistID)
        }
        let nextOrder = (checklist.items.map(\.sortOrder).max() ?? -1) + 1
        let item = ChecklistItem(
            checklist: checklist,
            title: title,
            sortOrder: nextOrder
        )
        context.insert(item)
        checklist.items.append(item)
        checklist.updatedAt = now
        try context.save()
        return itemSnapshot(from: item, fallbackChecklistID: checklist.id)
    }

    public func updateItem(
        id: UUID,
        title: String,
        now: Date
    ) throws -> ChecklistItemSnapshot {
        let targetID = id
        let descriptor = FetchDescriptor<ChecklistItem>(
            predicate: #Predicate { $0.id == targetID }
        )
        guard let item = try context.fetch(descriptor).first else {
            throw DaywellValidationError.checklistItemNotFound(id)
        }
        item.title = title
        item.checklist?.updatedAt = now
        try context.save()
        return itemSnapshot(from: item, fallbackChecklistID: item.checklist?.id ?? UUID())
    }

    public func reorderItems(
        in checklistID: UUID,
        orderedItemIDs: [UUID],
        now: Date
    ) throws -> ChecklistSnapshot {
        guard let checklist = try fetchChecklist(id: checklistID) else {
            throw DaywellValidationError.checklistNotFound(checklistID)
        }
        let currentItems = checklist.items.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.id.uuidString < $1.id.uuidString
        }
        var byID: [UUID: ChecklistItem] = [:]
        for item in currentItems {
            byID[item.id] = item
        }

        var ordered: [ChecklistItem] = []
        var seen: Set<UUID> = []
        for id in orderedItemIDs {
            if let item = byID[id], !seen.contains(id) {
                ordered.append(item)
                seen.insert(id)
            }
        }
        for item in currentItems where !seen.contains(item.id) {
            ordered.append(item)
        }

        for (index, item) in ordered.enumerated() {
            item.sortOrder = index
        }
        checklist.updatedAt = now
        try context.save()
        return snapshot(from: checklist)
    }

    public func deleteItem(
        id: UUID,
        in checklistID: UUID,
        now: Date
    ) throws -> ChecklistSnapshot {
        guard let checklist = try fetchChecklist(id: checklistID) else {
            throw DaywellValidationError.checklistNotFound(checklistID)
        }
        guard let item = checklist.items.first(where: { $0.id == id }) else {
            throw DaywellValidationError.checklistItemNotFound(id)
        }
        checklist.items.removeAll { $0.id == id }
        context.delete(item)

        let remaining = checklist.items.sorted {
            if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
            return $0.id.uuidString < $1.id.uuidString
        }
        for (index, entry) in remaining.enumerated() {
            entry.sortOrder = index
        }
        for run in checklist.runs {
            run.checkedItemIDs.removeAll { $0 == id }
        }
        checklist.updatedAt = now
        try context.save()
        return snapshot(from: checklist)
    }

    public func startOrActiveRun(
        for checklistID: UUID,
        day: LocalDay?,
        linkedTaskID: UUID?,
        now: Date
    ) throws -> ChecklistRunSnapshot {
        guard let checklist = try fetchChecklist(id: checklistID) else {
            throw DaywellValidationError.checklistNotFound(checklistID)
        }
        let sortedRuns = checklist.runs.sorted { $0.startedAt > $1.startedAt }
        if let active = sortedRuns.first(where: { $0.finishedAt == nil }) {
            return runSnapshot(from: active, fallbackChecklistID: checklist.id)
        }
        let created = ChecklistRun(
            checklist: checklist,
            day: day ?? checklist.linkedLocalDay,
            linkedTaskID: linkedTaskID ?? checklist.linkedTaskID,
            checkedItemIDs: [],
            startedAt: now,
            finishedAt: nil
        )
        context.insert(created)
        checklist.runs.append(created)
        try context.save()
        return runSnapshot(from: created, fallbackChecklistID: checklist.id)
    }

    public func toggleItemInRun(
        runID: UUID,
        itemID: UUID,
        now: Date
    ) throws -> ChecklistRunSnapshot {
        guard let run = try fetchRun(id: runID) else {
            throw DaywellValidationError.checklistRunNotFound(runID)
        }
        if let index = run.checkedItemIDs.firstIndex(of: itemID) {
            run.checkedItemIDs.remove(at: index)
        } else {
            run.checkedItemIDs.append(itemID)
        }
        run.checklist?.updatedAt = now
        try context.save()
        return runSnapshot(from: run, fallbackChecklistID: run.checklist?.id ?? UUID())
    }

    public func resetRun(
        runID: UUID,
        now: Date
    ) throws -> ChecklistRunSnapshot {
        guard let run = try fetchRun(id: runID) else {
            throw DaywellValidationError.checklistRunNotFound(runID)
        }
        run.checkedItemIDs = []
        run.finishedAt = nil
        run.checklist?.updatedAt = now
        try context.save()
        return runSnapshot(from: run, fallbackChecklistID: run.checklist?.id ?? UUID())
    }

    public func linkChecklist(
        id: UUID,
        toDay day: LocalDay?,
        taskID: UUID?,
        now: Date
    ) throws -> ChecklistSnapshot {
        guard let checklist = try fetchChecklist(id: id) else {
            throw DaywellValidationError.checklistNotFound(id)
        }
        checklist.linkedLocalDay = day
        checklist.linkedTaskID = taskID
        checklist.updatedAt = now
        try context.save()
        return snapshot(from: checklist)
    }

    public func checklistsLinked(to day: LocalDay) throws -> [ChecklistSnapshot] {
        let dayString = day.rawValue
        let tasksDescriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate { $0.scheduledDay == dayString }
        )
        let matchingTaskIDs = Set(try context.fetch(tasksDescriptor).map(\.id))

        let all = try context.fetch(
            FetchDescriptor<Checklist>(
                sortBy: [SortDescriptor(\.createdAt, order: .forward)]
            )
        )
        let filtered = all.filter { checklist in
            if checklist.linkedDay == dayString {
                return true
            }
            if let linkedTaskID = checklist.linkedTaskID, matchingTaskIDs.contains(linkedTaskID) {
                return true
            }
            if checklist.runs.contains(where: { run in
                run.day == dayString || (run.linkedTaskID != nil && matchingTaskIDs.contains(run.linkedTaskID!))
            }) {
                return true
            }
            return false
        }
        return filtered.map(snapshot(from:))
    }

    public func availableTasksForLinking() throws -> [LinkedTaskOption] {
        let descriptor = FetchDescriptor<TaskItem>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        let tasks = try context.fetch(descriptor)
        return tasks.map {
            LinkedTaskOption(
                id: $0.id,
                title: $0.title,
                scheduledDay: $0.scheduledLocalDay
            )
        }
    }

    private func fetchChecklist(id: UUID) throws -> Checklist? {
        let targetID = id
        let descriptor = FetchDescriptor<Checklist>(
            predicate: #Predicate { $0.id == targetID }
        )
        return try context.fetch(descriptor).first
    }

    private func fetchRun(id: UUID) throws -> ChecklistRun? {
        let targetID = id
        let descriptor = FetchDescriptor<ChecklistRun>(
            predicate: #Predicate { $0.id == targetID }
        )
        return try context.fetch(descriptor).first
    }

    private func snapshot(from checklist: Checklist) -> ChecklistSnapshot {
        let sortedItems = checklist.items
            .sorted {
                if $0.sortOrder != $1.sortOrder { return $0.sortOrder < $1.sortOrder }
                return $0.id.uuidString < $1.id.uuidString
            }
            .map { itemSnapshot(from: $0, fallbackChecklistID: checklist.id) }

        let activeRun = checklist.runs
            .sorted { $0.startedAt > $1.startedAt }
            .first { $0.finishedAt == nil }
            .map { runSnapshot(from: $0, fallbackChecklistID: checklist.id) }

        return ChecklistSnapshot(
            id: checklist.id,
            title: checklist.title,
            summary: checklist.summary,
            templateKind: checklist.templateKind,
            linkedDay: checklist.linkedLocalDay,
            linkedTaskID: checklist.linkedTaskID,
            items: sortedItems,
            activeRun: activeRun,
            createdAt: checklist.createdAt,
            updatedAt: checklist.updatedAt
        )
    }

    private func itemSnapshot(
        from item: ChecklistItem,
        fallbackChecklistID: UUID
    ) -> ChecklistItemSnapshot {
        ChecklistItemSnapshot(
            id: item.id,
            checklistID: item.checklist?.id ?? fallbackChecklistID,
            title: item.title,
            sortOrder: item.sortOrder
        )
    }

    private func runSnapshot(
        from run: ChecklistRun,
        fallbackChecklistID: UUID
    ) -> ChecklistRunSnapshot {
        ChecklistRunSnapshot(
            id: run.id,
            checklistID: run.checklist?.id ?? fallbackChecklistID,
            day: run.localDay,
            linkedTaskID: run.linkedTaskID,
            checkedItemIDs: run.checkedItemIDs,
            startedAt: run.startedAt,
            finishedAt: run.finishedAt
        )
    }
}
