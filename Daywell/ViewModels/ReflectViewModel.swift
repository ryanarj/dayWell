import DaywellCore
import Foundation
import Observation

@MainActor
@Observable
final class ReflectViewModel {
    private let service: ReflectionService
    private let calendar: Calendar
    private let now: () -> Date
    private var lastLoadedDay: LocalDay?
    var onMutation: (() -> Void)?

    var selectedDay: LocalDay
    var draft: ReflectionDraft = ReflectionDraft()
    var wentWellDraft: String {
        get { draft.wentWell }
        set { draft.wentWell = newValue }
    }
    var wasDifficultDraft: String {
        get { draft.wasDifficult }
        set { draft.wasDifficult = newValue }
    }
    var tomorrowNoteDraft: String {
        get { draft.tomorrowNote }
        set { draft.tomorrowNote = newValue }
    }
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
        draft.canSave
    }

    func reloadIfNeeded() {
        if lastLoadedDay != today {
            reload()
        }
    }

    func reload() {
        do {
            let currentToday = today
            let startDay = currentToday.adding(days: -13, calendar: calendar)
            calendarDays = try service.calendarDays(from: startDay, to: currentToday)
            let previousSaved = selectedReflection
            let latestSaved = try service.reflection(on: selectedDay)
            selectedReflection = latestSaved
            draft = draft.reconcilingReload(
                previousSaved: previousSaved,
                newSaved: latestSaved,
                dayChanged: false
            )
            shouldShowEveningPrompt = try service.shouldShowEveningPrompt()
            isEveningPromptEnabled = try service.isEveningPromptEnabled()
            lastLoadedDay = currentToday
            errorMessage = nil
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't load your reflections right now."
        }
    }

    func selectDay(_ day: LocalDay) {
        let dayChanged = selectedDay != day
        selectedDay = day
        do {
            let previousSaved = selectedReflection
            let entry = try service.reflection(on: day)
            selectedReflection = entry
            draft = draft.reconcilingReload(
                previousSaved: previousSaved,
                newSaved: entry,
                dayChanged: dayChanged || !draft.isDirty(comparedTo: previousSaved)
            )
            savedConfirmationVisible = false
            errorMessage = nil
        } catch {
            errorMessage = "We couldn't load that day's reflection."
        }
    }

    func saveReflection() -> Bool {
        do {
            let saved = try service.saveReflection(
                wentWell: draft.wentWell,
                wasDifficult: draft.wasDifficult,
                tomorrowNote: draft.tomorrowNote,
                on: selectedDay
            )
            selectedReflection = saved
            draft = ReflectionDraft(from: saved)
            savedConfirmationVisible = true
            reload()
            onMutation?()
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
            onMutation?()
        } catch {
            shouldShowEveningPrompt = false
        }
    }

    func setEveningPromptEnabled(_ enabled: Bool) {
        do {
            try service.setEveningPromptEnabled(enabled)
            isEveningPromptEnabled = try service.isEveningPromptEnabled()
            shouldShowEveningPrompt = try service.shouldShowEveningPrompt()
            onMutation?()
        } catch {
            errorMessage = "We couldn't update that setting right now."
        }
    }
}
