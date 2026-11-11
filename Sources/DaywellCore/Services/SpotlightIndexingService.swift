import Foundation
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
}

#if canImport(CoreSpotlight)
public final class CoreSpotlightClient: SpotlightIndexClientProtocol, @unchecked Sendable {
    private let index: CSSearchableIndex

    public init(index: CSSearchableIndex = .default()) {
        self.index = index
    }

    public func index(items: [SpotlightItem]) throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let searchableItems = items.map { item -> CSSearchableItem in
            let attributeSet = CSSearchableItemAttributeSet(contentType: .content)
            attributeSet.title = item.title
            attributeSet.contentDescription = item.contentDescription
            return CSSearchableItem(
                uniqueIdentifier: item.identifier,
                domainIdentifier: item.domainIdentifier,
                attributeSet: attributeSet
            )
        }
        index.indexSearchableItems(searchableItems) { _ in }
    }

    public func delete(identifiers: [String]) throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        index.deleteSearchableItems(withIdentifiers: identifiers) { _ in }
    }

    public func deleteAll() throws {
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        index.deleteAllSearchableItems { _ in }
    }
}
#endif

public enum SpotlightDeepLink: Equatable, Sendable {
    case task(UUID)
    case checklist(UUID)

    public static func parse(identifier: String) -> SpotlightDeepLink? {
        if let url = URL(string: identifier) {
            return parse(url: url)
        }
        return nil
    }

    public static func parse(url: URL) -> SpotlightDeepLink? {
        guard url.scheme == "daywell" else { return nil }
        let host = url.host()
        let pathComponents = url.pathComponents.filter { $0 != "/" }

        if host == "task", let idString = pathComponents.first, let id = UUID(uuidString: idString) {
            return .task(id)
        }
        if host == "checklist", let idString = pathComponents.first, let id = UUID(uuidString: idString) {
            return .checklist(id)
        }
        return nil
    }

    public var url: URL {
        switch self {
        case .task(let id):
            return URL(string: "daywell://task/\(id.uuidString)")!
        case .checklist(let id):
            return URL(string: "daywell://checklist/\(id.uuidString)")!
        }
    }
}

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

        try client.index(items: items)
    }

    public func deleteAll() throws {
        try client.deleteAll()
    }
}
