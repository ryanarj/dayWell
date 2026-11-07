import Foundation

public struct EnergyLevelDescriptor: Equatable, Sendable {
    public let level: Int
    public let label: String
    public let supportiveLine: String

    public init(level: Int, label: String, supportiveLine: String) {
        self.level = level
        self.label = label
        self.supportiveLine = supportiveLine
    }
}

public enum EnergyLevelCopy {
    public static let all: [EnergyLevelDescriptor] = [
        EnergyLevelDescriptor(
            level: 1,
            label: "Resting",
            supportiveLine: "Today is for rest. That counts."
        ),
        EnergyLevelDescriptor(
            level: 2,
            label: "Low",
            supportiveLine: "Just one small thing, if anything."
        ),
        EnergyLevelDescriptor(
            level: 3,
            label: "Some",
            supportiveLine: "A little room for a few things."
        ),
        EnergyLevelDescriptor(
            level: 4,
            label: "Good",
            supportiveLine: "A good amount of room today."
        ),
        EnergyLevelDescriptor(
            level: 5,
            label: "Bright",
            supportiveLine: "Lots of room — pace yourself kindly."
        ),
    ]

    public static func descriptor(for level: Int) -> EnergyLevelDescriptor? {
        all.first { $0.level == level }
    }
}

public struct EnergyHistoryDay: Equatable, Sendable, Identifiable {
    public var id: String { day.rawValue }
    public let day: LocalDay
    public let level: Int?
    public let note: String?

    public init(day: LocalDay, level: Int?, note: String?) {
        self.day = day
        self.level = level
        self.note = note
    }
}

@MainActor
public final class EnergyService {
    private let repository: any EnergyRepositoryProtocol
    private let calendar: Calendar
    private let now: @Sendable () -> Date

    public init(
        repository: any EnergyRepositoryProtocol,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.repository = repository
        self.calendar = calendar
        self.now = now
    }

    public func setEnergy(
        level: Int,
        note: String? = nil,
        on day: LocalDay? = nil
    ) throws -> EnergyEntrySnapshot {
        try DaywellValidator.validateEnergyLevel(level)
        let normalizedNote = try DaywellValidator.normalizeAndValidateEnergyNote(note)
        let targetDay = day ?? LocalDay.today(calendar: calendar, now: now())
        return try repository.upsert(
            day: targetDay,
            level: level,
            note: normalizedNote,
            updatedAt: now()
        )
    }

    public func updateNote(
        _ note: String?,
        on day: LocalDay? = nil
    ) throws -> EnergyEntrySnapshot? {
        let normalizedNote = try DaywellValidator.normalizeAndValidateEnergyNote(note)
        let targetDay = day ?? LocalDay.today(calendar: calendar, now: now())
        return try repository.updateNote(
            day: targetDay,
            note: normalizedNote,
            updatedAt: now()
        )
    }

    public func energy(on day: LocalDay) throws -> EnergyEntrySnapshot? {
        try repository.entry(for: day)
    }

    public func todayEnergy() throws -> EnergyEntrySnapshot? {
        let today = LocalDay.today(calendar: calendar, now: now())
        return try repository.entry(for: today)
    }

    public func history(
        from startDay: LocalDay,
        to endDay: LocalDay
    ) throws -> [EnergyHistoryDay] {
        guard startDay <= endDay else { return [] }
        let recorded = try repository.entries(from: startDay, to: endDay)
        var byDay: [LocalDay: EnergyEntrySnapshot] = [:]
        for item in recorded {
            byDay[item.day] = item
        }

        var days: [EnergyHistoryDay] = []
        var cursor = startDay
        while cursor <= endDay {
            let entry = byDay[cursor]
            days.append(
                EnergyHistoryDay(
                    day: cursor,
                    level: entry?.level,
                    note: entry?.note
                )
            )
            let next = cursor.adding(days: 1, calendar: calendar)
            if next <= cursor { break }
            cursor = next
        }
        return days
    }
}
