import Foundation
import SwiftData

public struct TaskItemSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let title: String
    public let notes: String?
    public let priority: TaskPriority
    public let effort: Int
    public let scheduledDay: LocalDay?
    public let isCompleted: Bool
    public let completedAt: Date?
    public let reminderAt: Date?
    public let routineID: UUID?
    public let createdAt: Date
    public let updatedAt: Date

    public init(
        id: UUID,
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        isCompleted: Bool,
        completedAt: Date?,
        reminderAt: Date? = nil,
        routineID: UUID? = nil,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.priority = priority
        self.effort = effort
        self.scheduledDay = scheduledDay
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.reminderAt = reminderAt
        self.routineID = routineID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@MainActor
public protocol TaskRepositoryProtocol {
    func fetchAll() throws -> [TaskItemSnapshot]
    func fetch(id: UUID) throws -> TaskItemSnapshot?
    func create(
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        reminderAt: Date?,
        routineID: UUID?,
        now: Date
    ) throws -> TaskItemSnapshot
    func update(
        id: UUID,
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        reminderAt: Date?,
        updatedAt: Date
    ) throws -> TaskItemSnapshot
    func reschedule(
        id: UUID,
        to day: LocalDay?,
        updatedAt: Date
    ) throws -> TaskItemSnapshot
    func rescheduleMany(
        ids: [UUID],
        to day: LocalDay,
        updatedAt: Date
    ) throws -> Int
    func setCompleted(
        id: UUID,
        isCompleted: Bool,
        completedAt: Date?,
        updatedAt: Date
    ) throws -> TaskItemSnapshot
    func delete(id: UUID) throws
}

extension TaskRepositoryProtocol {
    public func create(
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        now: Date
    ) throws -> TaskItemSnapshot {
        try create(
            title: title,
            notes: notes,
            priority: priority,
            effort: effort,
            scheduledDay: scheduledDay,
            reminderAt: nil,
            routineID: nil,
            now: now
        )
    }

    public func update(
        id: UUID,
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        updatedAt: Date
    ) throws -> TaskItemSnapshot {
        try update(
            id: id,
            title: title,
            notes: notes,
            priority: priority,
            effort: effort,
            scheduledDay: scheduledDay,
            reminderAt: nil,
            updatedAt: updatedAt
        )
    }
}

@MainActor
public final class SwiftDataTaskRepository: TaskRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAll() throws -> [TaskItemSnapshot] {
        let descriptor = FetchDescriptor<TaskItem>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        return try context.fetch(descriptor).map(snapshot(from:))
    }

    public func fetch(id: UUID) throws -> TaskItemSnapshot? {
        guard let entity = try fetchEntity(id: id) else { return nil }
        return snapshot(from: entity)
    }

    public func create(
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        reminderAt: Date? = nil,
        routineID: UUID? = nil,
        now: Date
    ) throws -> TaskItemSnapshot {
        let entity = TaskItem(
            title: title,
            notes: notes,
            priority: priority,
            effort: effort,
            scheduledDay: scheduledDay,
            isCompleted: false,
            completedAt: nil,
            reminderAt: reminderAt,
            routineID: routineID,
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
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        reminderAt: Date? = nil,
        updatedAt: Date
    ) throws -> TaskItemSnapshot {
        guard let entity = try fetchEntity(id: id) else {
            throw DaywellValidationError.taskNotFound(id)
        }
        entity.title = title
        entity.notes = notes
        entity.priority = priority
        entity.effort = effort
        entity.scheduledLocalDay = scheduledDay
        entity.reminderAt = reminderAt
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    public func reschedule(
        id: UUID,
        to day: LocalDay?,
        updatedAt: Date
    ) throws -> TaskItemSnapshot {
        guard let entity = try fetchEntity(id: id) else {
            throw DaywellValidationError.taskNotFound(id)
        }
        entity.scheduledLocalDay = day
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    public func rescheduleMany(
        ids: [UUID],
        to day: LocalDay,
        updatedAt: Date
    ) throws -> Int {
        guard !ids.isEmpty else { return 0 }
        let idSet = Set(ids)
        let descriptor = FetchDescriptor<TaskItem>()
        let all = try context.fetch(descriptor)
        var movedCount = 0
        for entity in all where idSet.contains(entity.id) && !entity.isCompleted {
            entity.scheduledLocalDay = day
            entity.updatedAt = updatedAt
            movedCount += 1
        }
        if movedCount > 0 {
            try context.save()
        }
        return movedCount
    }

    public func setCompleted(
        id: UUID,
        isCompleted: Bool,
        completedAt: Date?,
        updatedAt: Date
    ) throws -> TaskItemSnapshot {
        guard let entity = try fetchEntity(id: id) else {
            throw DaywellValidationError.taskNotFound(id)
        }
        entity.isCompleted = isCompleted
        entity.completedAt = completedAt
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    public func delete(id: UUID) throws {
        guard let entity = try fetchEntity(id: id) else {
            return
        }
        context.delete(entity)
        try context.save()
    }

    private func fetchEntity(id: UUID) throws -> TaskItem? {
        let descriptor = FetchDescriptor<TaskItem>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    private func snapshot(from entity: TaskItem) -> TaskItemSnapshot {
        TaskItemSnapshot(
            id: entity.id,
            title: entity.title,
            notes: entity.notes,
            priority: entity.priority,
            effort: entity.effort,
            scheduledDay: entity.scheduledLocalDay,
            isCompleted: entity.isCompleted,
            completedAt: entity.completedAt,
            reminderAt: entity.reminderAt,
            routineID: entity.routineID,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }
}
