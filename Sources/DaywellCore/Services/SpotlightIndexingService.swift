import Foundation
import os
#if canImport(CoreSpotlight)
import CoreSpotlight
#endif

public struct SpotlightItem: Sendable, Equatable {
    public let identifier: String
    public let title: String
    public let contentDescription: String?
    public let domainIdentifier: String

    public init(
        identifier: String,
        title: String,
        contentDescription: String? = nil,
        domainIdentifier: String
    ) {
        self.identifier = identifier
        self.title = title
        self.contentDescription = contentDescription
        self.domainIdentifier = domainIdentifier
    }
}

public protocol SpotlightIndexClientProtocol: Sendable {
    func index(items: [SpotlightItem]) throws
    func delete(identifiers: [String]) throws
    func deleteAll() throws
    func replace(domains: [String], with items: [SpotlightItem]) throws
}

public extension SpotlightIndexClientProtocol {
    func replace(domains: [String], with items: [SpotlightItem]) throws {
        try index(items: items)
    }
}

#if canImport(CoreSpotlight)
public final class CoreSpotlightClient: SpotlightIndexClientProtocol, @unchecked Sendable {
    private static let logger = Logger(subsystem: "app.daywell", category: "spotlight")
    private let index: CSSearchableIndex

    public init(index: CSSearchableIndex = .default()) {
        self.index = index
    }

    public func index(items: [SpotlightItem]) throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let searchableItems = makeSearchableItems(from: items)
        index.indexSearchableItems(searchableItems) { error in
            if let error {
                Self.logger.error("Spotlight index failed: \(error.localizedDescription, privacy: .private)")
            }
        }
    }

    public func replace(domains: [String], with items: [SpotlightItem]) throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        index.deleteSearchableItems(withDomainIdentifiers: domains) { [self] error in
            if let error {
                Self.logger.error("Spotlight domain purge failed: \(error.localizedDescription, privacy: .private)")
            }
            guard !items.isEmpty else { return }
            try? self.index(items: items)
        }
    }

    public func delete(identifiers: [String]) throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        index.deleteSearchableItems(withIdentifiers: identifiers) { error in
            if let error {
                Self.logger.error("Spotlight delete failed: \(error.localizedDescription, privacy: .private)")
            }
        }
    }

    public func deleteAll() throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        index.deleteAllSearchableItems { error in
            if let error {
                Self.logger.error("Spotlight deleteAll failed: \(error.localizedDescription, privacy: .private)")
            }
        }
    }

    private func makeSearchableItems(from items: [SpotlightItem]) -> [CSSearchableItem] {
        items.map { item -> CSSearchableItem in
            let attributeSet = CSSearchableItemAttributeSet(contentType: .content)
            attributeSet.title = item.title
            attributeSet.contentDescription = item.contentDescription
            return CSSearchableItem(
                uniqueIdentifier: item.identifier,
                domainIdentifier: item.domainIdentifier,
                attributeSet: attributeSet
            )
        }
    }
}
#endif

public typealias SpotlightDeepLink = DaywellRoute

public final class SpotlightIndexingService: Sendable {
    public static let taskDomain = "app.daywell.task"
    public static let checklistDomain = "app.daywell.checklist"

    private let client: any SpotlightIndexClientProtocol

    #if canImport(CoreSpotlight)
    public init(client: any SpotlightIndexClientProtocol = CoreSpotlightClient()) {
        self.client = client
    }
    #else
    public init(client: any SpotlightIndexClientProtocol) {
        self.client = client
    }
    #endif

    public func syncAll(
        tasks: [TaskItemSnapshot],
        checklists: [ChecklistSnapshot],
        isEnabled: Bool
    ) throws {
        guard isEnabled else {
            try client.deleteAll()
            return
        }

        var items: [SpotlightItem] = []

        for task in tasks {
            let identifier = SpotlightDeepLink.task(task.id).url.absoluteString
            items.append(
                SpotlightItem(
                    identifier: identifier,
                    title: task.title,
                    contentDescription: task.notes,
                    domainIdentifier: Self.taskDomain
                )
            )
        }

        for checklist in checklists {
            let identifier = SpotlightDeepLink.checklist(checklist.id).url.absoluteString
            items.append(
                SpotlightItem(
                    identifier: identifier,
                    title: checklist.title,
                    contentDescription: "\(checklist.items.count) items",
                    domainIdentifier: Self.checklistDomain
                )
            )
        }

        try client.replace(
            domains: [Self.taskDomain, Self.checklistDomain],
            with: items
        )
    }

    public func removeTask(id: UUID) throws {
        let identifier = SpotlightDeepLink.task(id).url.absoluteString
        try client.delete(identifiers: [identifier])
    }

    public func removeChecklist(id: UUID) throws {
        let identifier = SpotlightDeepLink.checklist(id).url.absoluteString
        try client.delete(identifiers: [identifier])
    }

    public func deleteAll() throws {
        try client.deleteAll()
    }
}
