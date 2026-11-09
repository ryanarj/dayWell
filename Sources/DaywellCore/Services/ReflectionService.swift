import Foundation

public struct ReflectionCalendarDay: Equatable, Sendable, Identifiable {
    public var id: String { day.rawValue }
    public let day: LocalDay
    public let reflection: ReflectionSnapshot?

    public var hasReflection: Bool {
        reflection != nil
    }

    public init(day: LocalDay, reflection: ReflectionSnapshot?) {
        self.day = day
        self.reflection = reflection
    }
}

@MainActor
public final class ReflectionService {
    public static let eveningPromptStartHour = 17

    private let repository: any ReflectionRepositoryProtocol
    private let calendar: Calendar
    private let now: () -> Date

    public init(
        repository: any ReflectionRepositoryProtocol,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.repository = repository
        self.calendar = calendar
        self.now = now
    }

    public func saveReflection(
        wentWell: String?,
        wasDifficult: String?,
        tomorrowNote: String?,
        on day: LocalDay? = nil
    ) throws -> ReflectionSnapshot {
        let normalized = try DaywellValidator.normalizeAndValidateReflectionFields(
            wentWell: wentWell,
            wasDifficult: wasDifficult,
            tomorrowNote: tomorrowNote
        )
        let targetDay = day ?? LocalDay.today(calendar: calendar, now: now())
        return try repository.upsert(
            day: targetDay,
            wentWell: normalized.wentWell,
            wasDifficult: normalized.wasDifficult,
            tomorrowNote: normalized.tomorrowNote,
            now: now()
        )
    }

    public func reflection(on day: LocalDay? = nil) throws -> ReflectionSnapshot? {
        let targetDay = day ?? LocalDay.today(calendar: calendar, now: now())
        return try repository.reflection(on: targetDay)
    }

    public func allReflections() throws -> [ReflectionSnapshot] {
        try repository.allReflections()
    }

    public func calendarDays(
        from startDay: LocalDay,
        to endDay: LocalDay
    ) throws -> [ReflectionCalendarDay] {
        guard startDay <= endDay else { return [] }
        let entries = try repository.reflections(from: startDay, to: endDay)
        var byDay: [LocalDay: ReflectionSnapshot] = [:]
        for item in entries {
            byDay[item.day] = item
        }

        var result: [ReflectionCalendarDay] = []
        var cursor = startDay
        while cursor <= endDay {
            result.append(
                ReflectionCalendarDay(
                    day: cursor,
                    reflection: byDay[cursor]
                )
            )
            let next = cursor.adding(days: 1, calendar: calendar)
            if next <= cursor { break }
            cursor = next
        }
        return result
    }

    public func isEveningPromptEnabled() throws -> Bool {
        try repository.eveningPromptPreferences().isEnabled
    }

    public func setEveningPromptEnabled(_ isEnabled: Bool) throws {
        try repository.setEveningPromptEnabled(isEnabled)
    }

    public func dismissEveningPromptForToday() throws {
        let today = LocalDay.today(calendar: calendar, now: now())
        try repository.setEveningPromptDismissed(for: today)
    }

    public func shouldShowEveningPrompt() throws -> Bool {
        let currentInstant = now()
        let hour = calendar.component(.hour, from: currentInstant)
        guard hour >= Self.eveningPromptStartHour else {
            return false
        }

        let prefs = try repository.eveningPromptPreferences()
        guard prefs.isEnabled else {
            return false
        }

        let today = LocalDay.today(calendar: calendar, now: currentInstant)
        if prefs.dismissedDay == today {
            return false
        }

        let existingToday = try repository.reflection(on: today)
        return existingToday == nil
    }
}
