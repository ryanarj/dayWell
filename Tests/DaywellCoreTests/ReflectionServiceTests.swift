import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-REFL-001 to DW-REFL-003 Reflection Service & Repository")
struct ReflectionServiceTests {
    @Test("DW-REFL-001 Save daily reflection requiring at least one non-empty prompt and upsert one per day")
    @MainActor
    func saveAndUpsertDailyReflection() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellReflectionPersist-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempDir }
        )

        let today = try LocalDay(isoString: "2026-11-07")
        let initialID: UUID

        do {
            let container = try DaywellStore.make(inMemory: false, environment: env)
            let repo = SwiftDataReflectionRepository(context: container.mainContext)
            let service = ReflectionService(repository: repo)

            // Rejects saving when all three prompts are empty or whitespace
            #expect(throws: DaywellValidationError.emptyReflection) {
                _ = try service.saveReflection(
                    wentWell: nil,
                    wasDifficult: "   ",
                    tomorrowNote: "\n",
                    on: today
                )
            }

            // Accepts saving when at least one prompt is non-empty
            let first = try service.saveReflection(
                wentWell: "  Short walk in the sun  ",
                wasDifficult: "   ",
                tomorrowNote: nil,
                on: today
            )
            initialID = first.id
            #expect(first.day == today)
            #expect(first.wentWell == "Short walk in the sun")
            #expect(first.wasDifficult == nil)
            #expect(first.tomorrowNote == nil)

            // Editing updates that day's entry without duplicating
            let updated = try service.saveReflection(
                wentWell: "Short walk in the sun",
                wasDifficult: "Waiting room was loud",
                tomorrowNote: "Bring headphones tomorrow",
                on: today
            )
            #expect(updated.id == initialID)
            #expect(updated.wentWell == "Short walk in the sun")
            #expect(updated.wasDifficult == "Waiting room was loud")
            #expect(updated.tomorrowNote == "Bring headphones tomorrow")

            let all = try service.allReflections()
            #expect(all.count == 1)
        }

        // Reopen container ("app restart") and verify entry persisted
        do {
            let reopened = try DaywellStore.make(inMemory: false, environment: env)
            let repo = SwiftDataReflectionRepository(context: reopened.mainContext)
            let service = ReflectionService(repository: repo)

            let loaded = try #require(try service.reflection(on: today))
            #expect(loaded.id == initialID)
            #expect(loaded.wentWell == "Short walk in the sun")
            #expect(loaded.wasDifficult == "Waiting room was loud")
            #expect(loaded.tomorrowNote == "Bring headphones tomorrow")
        }
    }

    @Test("DW-REFL-002 Calendar of past reflections marks days with entries and retrieves selected day")
    @MainActor
    func calendarMarksDaysWithReflectionsAndFetchesEntry() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataReflectionRepository(context: container.mainContext)
        let service = ReflectionService(repository: repo)

        let day1 = try LocalDay(isoString: "2026-11-05")
        let day2 = try LocalDay(isoString: "2026-11-06")
        let day3 = try LocalDay(isoString: "2026-11-07")

        _ = try service.saveReflection(
            wentWell: "Good cup of tea",
            wasDifficult: nil,
            tomorrowNote: nil,
            on: day1
        )
        _ = try service.saveReflection(
            wentWell: nil,
            wasDifficult: nil,
            tomorrowNote: "Rest in the morning",
            on: day3
        )

        let calendarDays = try service.calendarDays(from: day1, to: day3)
        #expect(calendarDays.count == 3)
        #expect(calendarDays[0].day == day1)
        #expect(calendarDays[0].hasReflection == true)
        #expect(calendarDays[0].reflection?.wentWell == "Good cup of tea")

        #expect(calendarDays[1].day == day2)
        #expect(calendarDays[1].hasReflection == false)
        #expect(calendarDays[1].reflection == nil)

        #expect(calendarDays[2].day == day3)
        #expect(calendarDays[2].hasReflection == true)
        #expect(calendarDays[2].reflection?.tomorrowNote == "Rest in the morning")
    }

    @Test("DW-REFL-003 Evening reflection prompt shows after 17:00 when no reflection today, can be dismissed or disabled in Settings")
    @MainActor
    func eveningReflectionPromptBehavior() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataReflectionRepository(context: container.mainContext)

        let nyTimeZone = try #require(TimeZone(identifier: "America/New_York"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = nyTimeZone

        let afternoon = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 7, hour: 16, minute: 59))
        )
        let eveningAtFive = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 7, hour: 17, minute: 0))
        )
        let nextEvening = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 8, hour: 18, minute: 30))
        )

        var currentNow = afternoon
        let service = ReflectionService(
            repository: repo,
            calendar: calendar,
            now: { currentNow }
        )

        // Before 17:00 -> hidden
        #expect(try service.shouldShowEveningPrompt() == false)

        // At 17:00 with no reflection -> shown
        currentNow = eveningAtFive
        #expect(try service.shouldShowEveningPrompt() == true)

        // Dismissing hides it for the rest of today
        try service.dismissEveningPromptForToday()
        #expect(try service.shouldShowEveningPrompt() == false)

        // Next day after 17:00 -> shown again
        currentNow = nextEvening
        #expect(try service.shouldShowEveningPrompt() == true)

        // Turning off in Settings hides it even on new evening
        try service.setEveningPromptEnabled(false)
        #expect(try service.isEveningPromptEnabled() == false)
        #expect(try service.shouldShowEveningPrompt() == false)

        // Re-enabling in Settings shows it again if no reflection exists for that day
        try service.setEveningPromptEnabled(true)
        #expect(try service.isEveningPromptEnabled() == true)
        #expect(try service.shouldShowEveningPrompt() == true)

        // Saving a reflection for that day hides the prompt automatically
        _ = try service.saveReflection(
            wentWell: "Quiet Sunday evening",
            wasDifficult: nil,
            tomorrowNote: nil
        )
        #expect(try service.shouldShowEveningPrompt() == false)
    }

    @Test("DW-FIX-005 ReflectionDraft detects unsaved edits and preserves dirty draft on reload")
    func reflectionDraftPreservesDirtyEditsOnReload() throws {
        let day = try LocalDay(isoString: "2026-11-10")
        let saved = ReflectionSnapshot(
            id: UUID(),
            day: day,
            wentWell: "Warm soup",
            wasDifficult: nil,
            tomorrowNote: "Sleep in",
            createdAt: Date(),
            updatedAt: Date()
        )

        // Clean draft matches saved entry
        var draft = ReflectionDraft(from: saved)
        #expect(draft.isDirty(comparedTo: saved) == false)
        #expect(draft.canSave == true)

        // When clean, a reload with updated saved data replaces the draft
        let updatedSaved = ReflectionSnapshot(
            id: saved.id,
            day: day,
            wentWell: "Warm soup and a movie",
            wasDifficult: nil,
            tomorrowNote: "Sleep in",
            createdAt: saved.createdAt,
            updatedAt: Date()
        )
        let reloadedClean = draft.reconcilingReload(
            previousSaved: saved,
            newSaved: updatedSaved,
            dayChanged: false
        )
        #expect(reloadedClean.wentWell == "Warm soup and a movie")

        // When user edits the draft (dirty), reload on the same day preserves user's unsaved text
        draft.wasDifficult = "Long phone call"
        #expect(draft.isDirty(comparedTo: saved) == true)
        let reloadedDirty = draft.reconcilingReload(
            previousSaved: saved,
            newSaved: saved,
            dayChanged: false
        )
        #expect(reloadedDirty.wasDifficult == "Long phone call")
        #expect(reloadedDirty.wentWell == "Warm soup")

        // Switching to another day always loads the newly selected day's saved entry
        let switchedDayDraft = draft.reconcilingReload(
            previousSaved: saved,
            newSaved: nil,
            dayChanged: true
        )
        #expect(switchedDayDraft == ReflectionDraft(from: nil))
        #expect(switchedDayDraft.canSave == false)
    }
}
