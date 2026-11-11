import Foundation
import SwiftData

public struct HelperRequestSnapshot: Equatable, Sendable, Identifiable, Codable {
    public let id: UUID
    public let title: String
    public let category: HelperCategory
    public let details: String?
    public let isDone: Bool
    public let createdAt: Date
    public let updatedAt: Date

    public init(
        id: UUID,
        title: String,
        category: HelperCategory,
        details: String?,
        isDone: Bool,
        createdAt: Date,
        updatedAt: Date
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.details = details
        self.isDone = isDone
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@MainActor
public protocol HelperRepositoryProtocol {
    func fetchAll() throws -> [HelperRequestSnapshot]
    func fetch(id: UUID) throws -> HelperRequestSnapshot?
    func create(
        title: String,
        category: HelperCategory,
        details: String?,
        now: Date
    ) throws -> HelperRequestSnapshot
    func update(
        id: UUID,
        title: String,
        category: HelperCategory,
        details: String?,
        updatedAt: Date
    ) throws -> HelperRequestSnapshot
    func setDone(
        id: UUID,
        isDone: Bool,
        updatedAt: Date
    ) throws -> HelperRequestSnapshot
    func delete(id: UUID) throws
}

@MainActor
public final class SwiftDataHelperRepository: HelperRepositoryProtocol {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func fetchAll() throws -> [HelperRequestSnapshot] {
        let descriptor = FetchDescriptor<HelperRequest>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        return try context.fetch(descriptor).map(snapshot(from:))
    }

    public func fetch(id: UUID) throws -> HelperRequestSnapshot? {
        guard let entity = try fetchEntity(id: id) else { return nil }
        return snapshot(from: entity)
    }

    public func create(
        title: String,
        category: HelperCategory,
        details: String?,
        now: Date
    ) throws -> HelperRequestSnapshot {
        let entity = HelperRequest(
            title: title,
            category: category,
            details: details,
            isDone: false,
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
        category: HelperCategory,
        details: String?,
        updatedAt: Date
    ) throws -> HelperRequestSnapshot {
        guard let entity = try fetchEntity(id: id) else {
            throw DaywellValidationError.helperRequestNotFound(id)
        }
        entity.title = title
        entity.category = category
        entity.details = details
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    public func setDone(
        id: UUID,
        isDone: Bool,
        updatedAt: Date
    ) throws -> HelperRequestSnapshot {
        guard let entity = try fetchEntity(id: id) else {
            throw DaywellValidationError.helperRequestNotFound(id)
        }
        entity.isDone = isDone
        entity.updatedAt = updatedAt
        try context.save()
        return snapshot(from: entity)
    }

    public func delete(id: UUID) throws {
        guard let entity = try fetchEntity(id: id) else { return }
        context.delete(entity)
        try context.save()
    }

    private func fetchEntity(id: UUID) throws -> HelperRequest? {
        let descriptor = FetchDescriptor<HelperRequest>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    private func snapshot(from entity: HelperRequest) -> HelperRequestSnapshot {
        HelperRequestSnapshot(
            id: entity.id,
            title: entity.title,
            category: entity.category,
            details: entity.details,
            isDone: entity.isDone,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }
}
