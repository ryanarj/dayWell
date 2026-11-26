import Foundation
import SwiftData

public struct RoutineSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let title: String
    public let priority: TaskPriority
    public let effort: Int
    public let weekdays: Set<RoutineWeekday>
    public let skippedDays: Set<LocalDay>
    public let isActive: Bool
    public let createdAt: Date
    public let updatedAt: Date

    public var recurrenceSummary: String {
        if weekdays == RoutineWeekday.everyDay {
            return "Every day"
        }
        if weekdays == RoutineWeekday.weekdays {
            return "Weekdays"
        }
        if weekdays == RoutineWeekday.weekends {
            return "Weekends"
        }
        return weekdays.sorted().map(\.shortLabel).joined(separator: ", ")
    }

    public init(
        id: UUID,
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>,
        skippedDays: Set<LocalDay> = [],
        isActive: Bool = true,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.title = title
        self.priority = priority
        self.effort = effort
        self.weekdays = weekdays
        self.skippedDays = skippedDays
        self.isActive = isActive
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@MainActor
public protocol RoutineRepositoryProtocol {
    func fetchAll() throws -> [RoutineSnapshot]
    func fetch(id: UUID) throws -> RoutineSnapshot?
    func create(
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>,
        now: Date
    ) throws -> RoutineSnapshot
    func update(
        id: UUID,
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>,
        isActive: Bool,
        updatedAt: Date
    ) throws -> RoutineSnapshot
    @discardableResult
    func recordSkippedDay(
        _ day: LocalDay,
        for routineID: UUID,
        updatedAt: Date
    ) throws -> RoutineSnapshot
    @discardableResult
    func removeSkippedDay(
        _ day: LocalDay,
        for routineID: UUID,
        updatedAt: Date
    ) throws -> RoutineSnapshot
    func delete(id: UUID) throws
}

@MainActor
public final class SwiftDataRoutineRepository: RoutineRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAll() throws -> [RoutineSnapshot] {
        let descriptor = FetchDescriptor<Routine>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        return try context.fetch(descriptor).map(snapshot(from:))
    }

    public func fetch(id: UUID) throws -> RoutineSnapshot? {
        guard let entity = try fetchEntity(id: id) else { return nil }
        return snapshot(from: entity)
    }

    public func create(
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>,
        now: Date
    ) throws -> RoutineSnapshot {
        let entity = Routine(
            title: title,
            priority: priority,
            effort: effort,
            weekdays: weekdays,
            skippedDays: [],
            isActive: true,
            createdAt: now,
            updatedAt: now
        )
        context.insert(entity)
        try context.save()
        return snapshot(from: entity)
    }

    public func update(
        id: UUID,
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>,
        isActive: Bool,
        updatedAt: Date
    ) throws -> RoutineSnapshot {
        guard let entity = try fetchEntity(id: id) else {
            throw DaywellValidationError.routineNotFound(id)
        }
        entity.title = title
        entity.priority = priority
        entity.effort = effort
        entity.weekdays = weekdays
        entity.isActive = isActive
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    @discardableResult
    public func recordSkippedDay(
        _ day: LocalDay,
        for routineID: UUID,
        updatedAt: Date
    ) throws -> RoutineSnapshot {
        guard let entity = try fetchEntity(id: routineID) else {
            throw DaywellValidationError.routineNotFound(routineID)
        }
        var skipped = entity.skippedLocalDays
        skipped.insert(day)
        entity.skippedLocalDays = skipped
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    @discardableResult
    public func removeSkippedDay(
        _ day: LocalDay,
        for routineID: UUID,
        updatedAt: Date
    ) throws -> RoutineSnapshot {
        guard let entity = try fetchEntity(id: routineID) else {
            throw DaywellValidationError.routineNotFound(routineID)
        }
        var skipped = entity.skippedLocalDays
        skipped.remove(day)
        entity.skippedLocalDays = skipped
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    public func delete(id: UUID) throws {
        guard let entity = try fetchEntity(id: id) else { return }
        context.delete(entity)
        try context.save()
    }

    private func fetchEntity(id: UUID) throws -> Routine? {
        let descriptor = FetchDescriptor<Routine>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    private func snapshot(from entity: Routine) -> RoutineSnapshot {
        RoutineSnapshot(
            id: entity.id,
            title: entity.title,
            priority: entity.priority,
            effort: entity.effort,
            weekdays: entity.weekdays,
            skippedDays: entity.skippedLocalDays,
            isActive: entity.isActive,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }
}
