import Foundation

public enum LocalDayError: Error, Equatable, Sendable {
    case invalidFormat(String)
    case invalidCalendarDate(year: Int, month: Int, day: Int)
}

/// A calendar date (`YYYY-MM-DD`) in the user's local time zone.
/// Never caches "today" across midnight; always compute via `LocalDay.today(calendar:now:)`.
public struct LocalDay: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int
    public let rawValue: String

    public var description: String { rawValue }

    public init(year: Int, month: Int, day: Int) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .gmt
        let components = DateComponents(year: year, month: month, day: day)
        guard
            let date = calendar.date(from: components),
            calendar.component(.year, from: date) == year,
            calendar.component(.month, from: date) == month,
            calendar.component(.day, from: date) == day
        else {
            throw LocalDayError.invalidCalendarDate(year: year, month: month, day: day)
        }
        self.year = year
        self.month = month
        self.day = day
        self.rawValue = String(format: "%04d-%02d-%02d", year, month, day)
    }

    public init(isoString: String) throws {
        let parts = isoString.split(separator: "-", omittingEmptySubsequences: false)
        guard
            parts.count == 3,
            parts[0].count == 4,
            parts[1].count == 2,
            parts[2].count == 2,
            let year = Int(parts[0]),
            let month = Int(parts[1]),
            let day = Int(parts[2])
        else {
            throw LocalDayError.invalidFormat(isoString)
        }
        try self.init(year: year, month: month, day: day)
    }

    public static func today(
        calendar: Calendar = .current,
        now: Date = Date()
    ) -> LocalDay {
        let components = calendar.dateComponents([.year, .month, .day], from: now)
        let year = components.year ?? 1970
        let month = components.month ?? 1
        let day = components.day ?? 1
        // Components extracted by Calendar from a valid Date are always a valid calendar date.
        return (try? LocalDay(year: year, month: month, day: day))
            ?? LocalDay(uncheckedYear: year, month: month, day: day)
    }

    private init(uncheckedYear year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
        self.rawValue = String(format: "%04d-%02d-%02d", year, month, day)
    }

    public func startDate(in calendar: Calendar = .current) -> Date {
        let components = DateComponents(year: year, month: month, day: day)
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }

    public func adding(days offset: Int, calendar: Calendar = .current) -> LocalDay {
        // Anchor at noon on the target date to avoid any midnight DST ambiguity,
        // and let Calendar perform date arithmetic.
        let noonComponents = DateComponents(year: year, month: month, day: day, hour: 12)
        guard
            let anchor = calendar.date(from: noonComponents),
            let shifted = calendar.date(byAdding: .day, value: offset, to: anchor)
        else {
            return self
        }
        return LocalDay.today(calendar: calendar, now: shifted)
    }

    public static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }

    public func formattedMedium(
        in calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: startDate(in: calendar))
    }

    public func formattedShortMonthDay(
        in calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate("MMM d")
        return formatter.string(from: startDate(in: calendar))
    }

    public func relativeOrMediumLabel(
        relativeTo today: LocalDay,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        if self == today {
            return "Today"
        } else if self == today.adding(days: -1, calendar: calendar) {
            return "Yesterday"
        } else if self == today.adding(days: 1, calendar: calendar) {
            return "Tomorrow"
        } else {
            return formattedMedium(in: calendar, locale: locale)
        }
    }
}

extension LocalDay: Codable {
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        try self.init(isoString: string)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
