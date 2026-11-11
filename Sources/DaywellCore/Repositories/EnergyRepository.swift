import Foundation
import SwiftData

public struct EnergyEntrySnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let day: LocalDay
    public let level: Int
    public let note: String?
    public let updatedAt: Date

    public init(
        id: UUID,
        day: LocalDay,
        level: Int,
        note: String?,
        updatedAt: Date
    ) {
        self.id = id
        self.day = day
        self.level = level
        self.note = note
        self.updatedAt = updatedAt
    }
}

@MainActor
public protocol EnergyRepositoryProtocol {
    func entry(for day: LocalDay) throws -> EnergyEntrySnapshot?
    func upsert(
        day: LocalDay,
        level: Int,
        note: String?,
        updatedAt: Date
    ) throws -> EnergyEntrySnapshot
    func updateNote(
        day: LocalDay,
        note: String?,
        updatedAt: Date
    ) throws -> EnergyEntrySnapshot?
    func entries(from startDay: LocalDay, to endDay: LocalDay) throws -> [EnergyEntrySnapshot]
    func allEntries() throws -> [EnergyEntrySnapshot]
}

@MainActor
public final class SwiftDataEnergyRepository: EnergyRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func entry(for day: LocalDay) throws -> EnergyEntrySnapshot? {
        let dayString = day.rawValue
        let descriptor = FetchDescriptor<EnergyEntry>(
            predicate: #Predicate { $0.day == dayString }
        )
        guard let existing = try context.fetch(descriptor).first else {
            return nil
        }
        return snapshot(from: existing, fallbackDay: day)
    }

    public func upsert(
        day: LocalDay,
        level: Int,
        note: String?,
        updatedAt: Date
    ) throws -> EnergyEntrySnapshot {
        let dayString = day.rawValue
        let descriptor = FetchDescriptor<EnergyEntry>(
            predicate: #Predicate { $0.day == dayString }
        )
        if let existing = try context.fetch(descriptor).first {
            existing.level = level
            if let note {
                existing.note = note
            }
            existing.updatedAt = updatedAt
            try context.save()
            return snapshot(from: existing, fallbackDay: day)
        } else {
            let created = EnergyEntry(
                day: day,
                level: level,
                note: note,
                updatedAt: updatedAt
            )
            context.insert(created)
            try context.save()
            return snapshot(from: created, fallbackDay: day)
        }
    }

    public func updateNote(
        day: LocalDay,
        note: String?,
        updatedAt: Date
    ) throws -> EnergyEntrySnapshot? {
        let dayString = day.rawValue
        let descriptor = FetchDescriptor<EnergyEntry>(
            predicate: #Predicate { $0.day == dayString }
        )
        guard let existing = try context.fetch(descriptor).first else {
            return nil
        }
        existing.note = note
        existing.updatedAt = updatedAt
        try context.save()
        return snapshot(from: existing, fallbackDay: day)
    }

    public func entries(from startDay: LocalDay, to endDay: LocalDay) throws -> [EnergyEntrySnapshot] {
        let startRaw = startDay.rawValue
        let endRaw = endDay.rawValue
        let descriptor = FetchDescriptor<EnergyEntry>(
            predicate: #Predicate { $0.day >= startRaw && $0.day <= endRaw },
            sortBy: [SortDescriptor(\.day, order: .forward)]
        )
        let fetched = try context.fetch(descriptor)
        return fetched.compactMap { entry in
            guard let localDay = entry.localDay else { return nil }
            return snapshot(from: entry, fallbackDay: localDay)
        }
    }

    public func allEntries() throws -> [EnergyEntrySnapshot] {
        let descriptor = FetchDescriptor<EnergyEntry>(
            sortBy: [SortDescriptor(\.day, order: .forward)]
        )
        let fetched = try context.fetch(descriptor)
        return fetched.compactMap { entry in
            guard let localDay = entry.localDay else { return nil }
            return snapshot(from: entry, fallbackDay: localDay)
        }
    }

    private func snapshot(from entry: EnergyEntry, fallbackDay: LocalDay) -> EnergyEntrySnapshot {
        EnergyEntrySnapshot(
            id: entry.id,
            day: entry.localDay ?? fallbackDay,
            level: entry.level,
            note: entry.note,
            updatedAt: entry.updatedAt
        )
    }
}
