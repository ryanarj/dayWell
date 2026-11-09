import DaywellCore
import Foundation
import Observation

@MainActor
@Observable
final class ReflectViewModel {
    private let service: ReflectionService
    private let calendar: Calendar
    private let now: () -> Date

    var selectedDay: LocalDay
    var wentWellDraft: String = ""
    var wasDifficultDraft: String = ""
    var tomorrowNoteDraft: String = ""
    var calendarDays: [ReflectionCalendarDay] = []
    var selectedReflection: ReflectionSnapshot?
    var shouldShowEveningPrompt: Bool = false
    var isEveningPromptEnabled: Bool = true
    var errorMessage: String?
    var savedConfirmationVisible: Bool = false

    init(
        service: ReflectionService,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.service = service
        self.calendar = calendar
        self.now = now
        self.selectedDay = LocalDay.today(calendar: calendar, now: now())
    }

    var today: LocalDay {
        LocalDay.today(calendar: calendar, now: now())
    }

    var canSaveCurrentDraft: Bool {
        !wentWellDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !wasDifficultDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !tomorrowNoteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func reload() {
        do {
            let currentToday = today
            let startDay = currentToday.adding(days: -13, calendar: calendar)
            calendarDays = try service.calendarDays(from: startDay, to: currentToday)
            selectedReflection = try service.reflection(on: selectedDay)
            if selectedDay == currentToday {
                let todayEntry = selectedReflection
                wentWellDraft = todayEntry?.wentWell ?? ""
                wasDifficultDraft = todayEntry?.wasDifficult ?? ""
                tomorrowNoteDraft = todayEntry?.tomorrowNote ?? ""
            }
            shouldShowEveningPrompt = try service.shouldShowEveningPrompt()
            isEveningPromptEnabled = try service.isEveningPromptEnabled()
            errorMessage = nil
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't load your reflections right now."
        }
    }

    func selectDay(_ day: LocalDay) {
        selectedDay = day
        do {
            let entry = try service.reflection(on: day)
            selectedReflection = entry
            wentWellDraft = entry?.wentWell ?? ""
            wasDifficultDraft = entry?.wasDifficult ?? ""
            tomorrowNoteDraft = entry?.tomorrowNote ?? ""
            savedConfirmationVisible = false
            errorMessage = nil
        } catch {
            errorMessage = "We couldn't load that day's reflection."
        }
    }

    func saveReflection() -> Bool {
        do {
            let saved = try service.saveReflection(
                wentWell: wentWellDraft,
                wasDifficult: wasDifficultDraft,
                tomorrowNote: tomorrowNoteDraft,
                on: selectedDay
            )
            selectedReflection = saved
            savedConfirmationVisible = true
            reload()
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            savedConfirmationVisible = false
            return false
        } catch {
            errorMessage = "We couldn't save your reflection right now."
            savedConfirmationVisible = false
            return false
        }
    }

    func dismissEveningPrompt() {
        do {
            try service.dismissEveningPromptForToday()
            shouldShowEveningPrompt = try service.shouldShowEveningPrompt()
        } catch {
            shouldShowEveningPrompt = false
        }
    }

    func setEveningPromptEnabled(_ enabled: Bool) {
        do {
            try service.setEveningPromptEnabled(enabled)
            isEveningPromptEnabled = try service.isEveningPromptEnabled()
            shouldShowEveningPrompt = try service.shouldShowEveningPrompt()
        } catch {
            errorMessage = "We couldn't update that setting right now."
        }
    }
}
