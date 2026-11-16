import Foundation
import Testing
@testable import DaywellCore

@Suite("DW-FND-005 LocalDay")
struct LocalDayTests {
    @Test("DW-FND-005 LocalDay stores as YYYY-MM-DD and round-trips through Codable")
    func codableRoundTrip() throws {
        let day = try LocalDay(isoString: "2026-11-07")
        #expect(day.rawValue == "2026-11-07")
        #expect(day.year == 2026)
        #expect(day.month == 11)
        #expect(day.day == 7)

        let data = try JSONEncoder().encode(day)
        let encodedString = try #require(String(data: data, encoding: .utf8))
        #expect(encodedString == #""2026-11-07""#)

        let decoded = try JSONDecoder().decode(LocalDay.self, from: data)
        #expect(decoded == day)

        #expect(throws: LocalDayError.self) {
            _ = try LocalDay(isoString: "2026-02-30")
        }
        #expect(throws: LocalDayError.self) {
            _ = try LocalDay(isoString: "not-a-date")
        }
    }

    @Test("DW-FND-005 LocalDay rolls over at local midnight (23:59:59 to 00:00:00)")
    func midnightRollover() throws {
        let nyTimeZone = try #require(TimeZone(identifier: "America/New_York"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = nyTimeZone

        let beforeMidnight = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 23, minute: 59, second: 59))
        )
        let atMidnight = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 6, day: 16, hour: 0, minute: 0, second: 0))
        )

        #expect(LocalDay.today(calendar: calendar, now: beforeMidnight).rawValue == "2026-06-15")
        #expect(LocalDay.today(calendar: calendar, now: atMidnight).rawValue == "2026-06-16")
    }

    @Test("DW-FND-005 LocalDay adding(days:) handles DST spring-forward and fall-back")
    func dstTransitions() throws {
        let nyTimeZone = try #require(TimeZone(identifier: "America/New_York"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = nyTimeZone

        // 2026 US DST spring forward: 2026-03-08
        let springForward = try LocalDay(isoString: "2026-03-08")
        #expect(springForward.adding(days: 1, calendar: calendar).rawValue == "2026-03-09")
        #expect(springForward.adding(days: -1, calendar: calendar).rawValue == "2026-03-07")

        // 2026 US DST fall back: 2026-11-01
        let fallBack = try LocalDay(isoString: "2026-11-01")
        #expect(fallBack.adding(days: 1, calendar: calendar).rawValue == "2026-11-02")
        #expect(fallBack.adding(days: -1, calendar: calendar).rawValue == "2026-10-31")
    }

    @Test("DW-FND-005 LocalDay recomputes today when time zone changes from New York to Tokyo")
    func timeZoneChange() throws {
        let nyTimeZone = try #require(TimeZone(identifier: "America/New_York"))
        let tokyoTimeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))

        var nyCalendar = Calendar(identifier: .gregorian)
        nyCalendar.timeZone = nyTimeZone

        var tokyoCalendar = Calendar(identifier: .gregorian)
        tokyoCalendar.timeZone = tokyoTimeZone

        // 2026-11-07 20:00 in New York is 2026-11-08 10:00 in Tokyo
        let instant = try #require(
            nyCalendar.date(from: DateComponents(year: 2026, month: 11, day: 7, hour: 20, minute: 0, second: 0))
        )

        #expect(LocalDay.today(calendar: nyCalendar, now: instant).rawValue == "2026-11-07")
        #expect(LocalDay.today(calendar: tokyoCalendar, now: instant).rawValue == "2026-11-08")
    }

    @Test("DW-FND-005 LocalDay compares chronologically")
    func chronologicalComparison() throws {
        let earlier = try LocalDay(isoString: "2026-01-09")
        let middle = try LocalDay(isoString: "2026-01-10")
        let later = try LocalDay(isoString: "2027-01-01")

        #expect(earlier < middle)
        #expect(middle < later)
        #expect([later, earlier, middle].sorted() == [earlier, middle, later])
    }

    @Test("DW-FND-005 LocalDay formats human-readable dates and relative labels")
    func humanReadableFormatting() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        let locale = Locale(identifier: "en_US")

        let today = try LocalDay(isoString: "2026-11-16")
        let yesterday = try LocalDay(isoString: "2026-11-15")
        let tomorrow = try LocalDay(isoString: "2026-11-17")
        let earlier = try LocalDay(isoString: "2026-11-07")

        #expect(today.formattedMedium(in: calendar, locale: locale) == "Nov 16, 2026")
        #expect(today.formattedShortMonthDay(in: calendar, locale: locale) == "Nov 16")
        #expect(today.relativeOrMediumLabel(relativeTo: today, calendar: calendar, locale: locale) == "Today")
        #expect(yesterday.relativeOrMediumLabel(relativeTo: today, calendar: calendar, locale: locale) == "Yesterday")
        #expect(tomorrow.relativeOrMediumLabel(relativeTo: today, calendar: calendar, locale: locale) == "Tomorrow")
        #expect(earlier.relativeOrMediumLabel(relativeTo: today, calendar: calendar, locale: locale) == "Nov 7, 2026")
    }
}
