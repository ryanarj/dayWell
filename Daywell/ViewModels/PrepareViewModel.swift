import DaywellCore
import Foundation
import Observation

@MainActor
@Observable
final class PrepareViewModel {
    private let service: ChecklistService
    private let calendar: Calendar
    private let now: () -> Date

    var checklists: [ChecklistSnapshot] = []
    var todayChecklists: [ChecklistSnapshot] = []
    var availableTasks: [LinkedTaskOption] = []
    var errorMessage: String?

    init(
        service: ChecklistService,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.service = service
        self.calendar = calendar
        self.now = now
    }

    var today: LocalDay {
        LocalDay.today(calendar: calendar, now: now())
    }

    func reload() {
        do {
            checklists = try service.allChecklists()
            todayChecklists = try service.checklistsForDay(today)
            availableTasks = try service.availableTasksForLinking()
            errorMessage = nil
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't load your checklists right now."
        }
    }

    func checklist(id: UUID) -> ChecklistSnapshot? {
        checklists.first { $0.id == id }
    }

    func addStarterTemplate(_ template: ChecklistTemplateKind) {
        do {
            _ = try service.addStarterTemplate(template)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't add that template right now."
        }
    }

    func createChecklist(title: String, summary: String?) -> Bool {
        do {
            _ = try service.createChecklist(title: title, summary: summary)
            reload()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that checklist right now."
            return false
        }
    }

    func renameChecklist(id: UUID, title: String, summary: String?) -> Bool {
        do {
            _ = try service.renameChecklist(id: id, title: title, summary: summary)
            reload()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't update that checklist right now."
            return false
        }
    }

    func deleteChecklist(id: UUID) {
        do {
            try service.deleteChecklist(id: id)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't remove that checklist right now."
        }
    }

    func addItem(to checklistID: UUID, title: String) -> Bool {
        do {
            _ = try service.addItem(to: checklistID, title: title)
            reload()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't add that item right now."
            return false
        }
    }

    func updateItem(id: UUID, title: String) -> Bool {
        do {
            _ = try service.updateItem(id: id, title: title)
            reload()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't update that item right now."
            return false
        }
    }

    func moveItems(in checklistID: UUID, from source: IndexSet, to destination: Int) {
        guard let current = checklist(id: checklistID) else { return }
        var ids = current.items.map(\.id)
        let moving = source.sorted().map { ids[$0] }
        for index in source.sorted(by: >) {
            ids.remove(at: index)
        }
        let adjustedDestination = destination - source.filter { $0 < destination }.count
        let boundedDestination = max(0, min(adjustedDestination, ids.count))
        ids.insert(contentsOf: moving, at: boundedDestination)

        do {
            _ = try service.reorderItems(in: checklistID, orderedItemIDs: ids)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't reorder those items right now."
        }
    }

    func deleteItem(id: UUID, in checklistID: UUID) {
        do {
            _ = try service.deleteItem(id: id, in: checklistID)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't remove that item right now."
        }
    }

    func toggleItem(in checklistID: UUID, itemID: UUID) {
        do {
            let run = try service.startOrActiveRun(for: checklistID)
            _ = try service.toggleItemInRun(runID: run.id, itemID: itemID)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't update that item right now."
        }
    }

    func resetChecklistRun(for checklistID: UUID) {
        do {
            let run = try service.startOrActiveRun(for: checklistID)
            _ = try service.resetRun(runID: run.id)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't reset that checklist right now."
        }
    }

    func linkChecklist(id: UUID, toDay day: LocalDay?, taskID: UUID?) {
        do {
            _ = try service.linkChecklist(id: id, toDay: day, taskID: taskID)
            reload()
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't link that checklist right now."
        }
    }
}
