import Foundation

public struct HelperRequestSections: Equatable, Sendable {
    public let open: [HelperRequestSnapshot]
    public let done: [HelperRequestSnapshot]

    public var isEmpty: Bool {
        open.isEmpty && done.isEmpty
    }

    public init(
        open: [HelperRequestSnapshot] = [],
        done: [HelperRequestSnapshot] = []
    ) {
        self.open = open
        self.done = done
    }
}

@MainActor
public final class HelperService {
    public static let shareIntroLine = "Hi! A few things that would really help me this week:"
    public static let shareClosingLine = "Thank you for thinking of me — no pressure at all if timing doesn't work."
    public static let deleteConfirmationMessage = "Remove this request? You can't undo this."

    private let repository: any HelperRepositoryProtocol
    private let now: () -> Date

    public init(
        repository: any HelperRepositoryProtocol,
        now: @escaping () -> Date = { Date() }
    ) {
        self.repository = repository
        self.now = now
    }

    public func allRequests() throws -> [HelperRequestSnapshot] {
        try repository.fetchAll()
    }

    public func requestSections() throws -> HelperRequestSections {
        let all = try repository.fetchAll()
        let open = all.filter { !$0.isDone }
        let done = all
            .filter(\.isDone)
            .sorted { $0.updatedAt > $1.updatedAt }
        return HelperRequestSections(open: open, done: done)
    }

    public func createRequest(
        title: String,
        category: HelperCategory,
        details: String? = nil
    ) throws -> HelperRequestSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateHelperRequestTitle(title)
        let normalizedDetails = DaywellValidator.normalizeOptionalText(details)
        return try repository.create(
            title: normalizedTitle,
            category: category,
            details: normalizedDetails,
            now: now()
        )
    }

    public func updateRequest(
        id: UUID,
        title: String,
        category: HelperCategory,
        details: String? = nil
    ) throws -> HelperRequestSnapshot {
        let normalizedTitle = try DaywellValidator.normalizeAndValidateHelperRequestTitle(title)
        let normalizedDetails = DaywellValidator.normalizeOptionalText(details)
        return try repository.update(
            id: id,
            title: normalizedTitle,
            category: category,
            details: normalizedDetails,
            updatedAt: now()
        )
    }

    public func setDone(
        id: UUID,
        isDone: Bool
    ) throws -> HelperRequestSnapshot {
        try repository.setDone(
            id: id,
            isDone: isDone,
            updatedAt: now()
        )
    }

    public func deleteRequest(id: UUID) throws {
        try repository.delete(id: id)
    }

    public func formatShareMessage(for selectedIDs: [UUID]) throws -> String {
        let idSet = Set(selectedIDs)
        guard !idSet.isEmpty else {
            throw DaywellValidationError.noHelperRequestsSelected
        }
        let matching = try repository.fetchAll().filter { idSet.contains($0.id) }
        return try Self.formatShareMessage(requests: matching)
    }

    public static func formatShareMessage(requests: [HelperRequestSnapshot]) throws -> String {
        guard !requests.isEmpty else {
            throw DaywellValidationError.noHelperRequestsSelected
        }
        let bulletLines = requests.map { request -> String in
            if let details = request.details, !details.isEmpty {
                return "• \(request.title) (\(request.category.displayTitle)) — \(details)"
            } else {
                return "• \(request.title) (\(request.category.displayTitle))"
            }
        }
        return ([shareIntroLine] + bulletLines + ["", shareClosingLine]).joined(separator: "\n")
    }
}
