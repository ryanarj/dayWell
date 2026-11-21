import Foundation

@MainActor
public final class ChecklistService {
    private let repository: any ChecklistRepositoryProtocol
    private let spotlightService: SpotlightIndexingService?
    private let calendar: Calendar
    private let now: () -> Date

    public init(
        repository: any ChecklistRepositoryProtocol,
        spotlightService: SpotlightIndexingService? = nil,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.repository = repository
        self.spotlightService = spotlightService
        self.calendar = calendar
        self.now = now
    }

    public func allChecklists() throws -> [ChecklistSnapshot] {
        try repository.allChecklists()
    }

    public func checklist(id: UUID) throws -> ChecklistSnapshot? {
        try repository.checklist(id: id)
    }

    public func createChecklist(
        title: String,
        summary: String? = nil,
        itemTitles: [String] = [],
        linkedDay: LocalDay? = nil,
        linkedTaskID: UUID? = nil
    ) throws -> ChecklistSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateChecklistTitle(title)
        let normalizedSummary = DaywellValidator.normalizeOptionalText(summary)
        let normalizedItems = try itemTitles.map {
            try DaywellValidator.normalizeAndValidateChecklistItemTitle($0)
        }
        return try repository.createChecklist(
            title: normalizedTitle,
            summary: normalizedSummary,
            templateKind: nil,
            itemTitles: normalizedItems,
            linkedDay: linkedDay,
            linkedTaskID: linkedTaskID,
            now: now()
        )
    }

    public func addStarterTemplate(_ template: ChecklistTemplateKind) throws -> ChecklistSnapshot {
        try repository.createChecklist(
            title: template.displayTitle,
            summary: template.defaultSummary,
            templateKind: template,
            itemTitles: template.defaultItems,
            linkedDay: nil,
            linkedTaskID: nil,
            now: now()
        )
    }

    public func renameChecklist(
        id: UUID,
        title: String,
        summary: String? = nil
    ) throws -> ChecklistSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateChecklistTitle(title)
        let normalizedSummary = DaywellValidator.normalizeOptionalText(summary)
        return try repository.updateChecklist(
            id: id,
            title: normalizedTitle,
            summary: normalizedSummary,
            updatedAt: now()
        )
    }

    public func deleteChecklist(id: UUID) throws {
        try? spotlightService?.removeChecklist(id: id)
        try repository.deleteChecklist(id: id)
    }

    public func addItem(
        to checklistID: UUID,
        title: String
    ) throws -> ChecklistItemSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateChecklistItemTitle(title)
        return try repository.addItem(
            to: checklistID,
            title: normalizedTitle,
            now: now()
        )
    }

    public func updateItem(
        id: UUID,
        title: String
    ) throws -> ChecklistItemSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateChecklistItemTitle(title)
        return try repository.updateItem(
            id: id,
            title: normalizedTitle,
            now: now()
        )
    }

    public func reorderItems(
        in checklistID: UUID,
        orderedItemIDs: [UUID]
    ) throws -> ChecklistSnapshot {
        try repository.reorderItems(
            in: checklistID,
            orderedItemIDs: orderedItemIDs,
            now: now()
        )
    }

    public func deleteItem(
        id: UUID,
        in checklistID: UUID
    ) throws -> ChecklistSnapshot {
        try repository.deleteItem(
            id: id,
            in: checklistID,
            now: now()
        )
    }

    public func startOrActiveRun(
        for checklistID: UUID,
        day: LocalDay? = nil,
        linkedTaskID: UUID? = nil
    ) throws -> ChecklistRunSnapshot {
        let targetDay = day ?? LocalDay.today(calendar: calendar, now: now())
        return try repository.startOrActiveRun(
            for: checklistID,
            day: targetDay,
            linkedTaskID: linkedTaskID,
            now: now()
        )
    }

    public func toggleItemInRun(
        runID: UUID,
        itemID: UUID
    ) throws -> ChecklistRunSnapshot {
        try repository.toggleItemInRun(
            runID: runID,
            itemID: itemID,
            now: now()
        )
    }

    public func resetRun(runID: UUID) throws -> ChecklistRunSnapshot {
        try repository.resetRun(
            runID: runID,
            now: now()
        )
    }

    public func linkChecklist(
        id: UUID,
        toDay day: LocalDay?,
        taskID: UUID?
    ) throws -> ChecklistSnapshot {
        try repository.linkChecklist(
            id: id,
            toDay: day,
            taskID: taskID,
            now: now()
        )
    }

    public func checklistsForDay(_ day: LocalDay? = nil) throws -> [ChecklistSnapshot] {
        let targetDay = day ?? LocalDay.today(calendar: calendar, now: now())
        return try repository.checklistsLinked(to: targetDay)
    }

    public func availableTasksForLinking() throws -> [LinkedTaskOption] {
        try repository.availableTasksForLinking()
    }
}
