import Foundation
import SwiftData

public struct ReflectionSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let day: LocalDay
    public let wentWell: String?
    public let wasDifficult: String?
    public let tomorrowNote: String?
    public let createdAt: Date
    public let updatedAt: Date

    public init(
        id: UUID,
        day: LocalDay,
        wentWell: String?,
        wasDifficult: String?,
        tomorrowNote: String?,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.day = day
        self.wentWell = wentWell
        self.wasDifficult = wasDifficult
        self.tomorrowNote = tomorrowNote
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct EveningPromptPreferences: Equatable, Sendable {
    public let isEnabled: Bool
    public let dismissedDay: LocalDay?

    public init(isEnabled: Bool, dismissedDay: LocalDay?) {
        self.isEnabled = isEnabled
        self.dismissedDay = dismissedDay
    }
}

@MainActor
public protocol ReflectionRepositoryProtocol {
    func reflection(on day: LocalDay) throws -> ReflectionSnapshot?
    func upsert(
        day: LocalDay,
        wentWell: String?,
        wasDifficult: String?,
        tomorrowNote: String?,
        now: Date
    ) throws -> ReflectionSnapshot
    func reflections(from startDay: LocalDay, to endDay: LocalDay) throws -> [ReflectionSnapshot]
    func allReflections() throws -> [ReflectionSnapshot]
    func eveningPromptPreferences() throws -> EveningPromptPreferences
    func setEveningPromptEnabled(_ isEnabled: Bool) throws
    func setEveningPromptDismissed(for day: LocalDay?) throws
}

@MainActor
public final class SwiftDataReflectionRepository: ReflectionRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func reflection(on day: LocalDay) throws -> ReflectionSnapshot? {
        let dayString = day.rawValue
        let descriptor = FetchDescriptor<Reflection>(
            predicate: #Predicate { $0.day == dayString }
        )
        guard let existing = try context.fetch(descriptor).first else {
            return nil
        }
        return snapshot(from: existing, fallbackDay: day)
    }

    public func upsert(
        day: LocalDay,
        wentWell: String?,
        wasDifficult: String?,
        tomorrowNote: String?,
        now: Date
    ) throws -> ReflectionSnapshot {
        let dayString = day.rawValue
        let descriptor = FetchDescriptor<Reflection>(
            predicate: #Predicate { $0.day == dayString }
        )
        if let existing = try context.fetch(descriptor).first {
            existing.wentWell = wentWell
            existing.wasDifficult = wasDifficult
            existing.tomorrowNote = tomorrowNote
            existing.updatedAt = now
            try context.save()
            return snapshot(from: existing, fallbackDay: day)
        } else {
            let created = Reflection(
                day: day,
                wentWell: wentWell,
                wasDifficult: wasDifficult,
                tomorrowNote: tomorrowNote,
                createdAt: now,
                updatedAt: now
            )
            context.insert(created)
            try context.save()
            return snapshot(from: created, fallbackDay: day)
        }
    }

    public func reflections(from startDay: LocalDay, to endDay: LocalDay) throws -> [ReflectionSnapshot] {
        let startRaw = startDay.rawValue
        let endRaw = endDay.rawValue
        let descriptor = FetchDescriptor<Reflection>(
            predicate: #Predicate { $0.day >= startRaw && $0.day <= endRaw },
            sortBy: [SortDescriptor(\.day, order: .forward)]
        )
        let fetched = try context.fetch(descriptor)
        return fetched.compactMap { entry in
            guard let localDay = entry.localDay else { return nil }
            return snapshot(from: entry, fallbackDay: localDay)
        }
    }

    public func allReflections() throws -> [ReflectionSnapshot] {
        let descriptor = FetchDescriptor<Reflection>(
            sortBy: [SortDescriptor(\.day, order: .reverse)]
        )
        let fetched = try context.fetch(descriptor)
        return fetched.compactMap { entry in
            guard let localDay = entry.localDay else { return nil }
            return snapshot(from: entry, fallbackDay: localDay)
        }
    }

    public func eveningPromptPreferences() throws -> EveningPromptPreferences {
        let settings = try fetchOrCreateSettings()
        return EveningPromptPreferences(
            isEnabled: settings.eveningReflectionPromptEnabled,
            dismissedDay: settings.eveningReflectionDismissedLocalDay
        )
    }

    public func setEveningPromptEnabled(_ isEnabled: Bool) throws {
        let settings = try fetchOrCreateSettings()
        settings.eveningReflectionPromptEnabled = isEnabled
        try context.save()
    }

    public func setEveningPromptDismissed(for day: LocalDay?) throws {
        let settings = try fetchOrCreateSettings()
        settings.eveningReflectionDismissedLocalDay = day
        try context.save()
    }

    private func fetchOrCreateSettings() throws -> AppSettings {
        let descriptor = FetchDescriptor<AppSettings>()
        if let existing = try context.fetch(descriptor).first {
            return existing
        }
        let created = AppSettings()
        context.insert(created)
        try context.save()
        return created
    }

    private func snapshot(from reflection: Reflection, fallbackDay: LocalDay) -> ReflectionSnapshot {
        ReflectionSnapshot(
            id: reflection.id,
            day: reflection.localDay ?? fallbackDay,
            wentWell: reflection.wentWell,
            wasDifficult: reflection.wasDifficult,
            tomorrowNote: reflection.tomorrowNote,
            createdAt: reflection.createdAt,
            updatedAt: reflection.updatedAt
        )
    }
}
