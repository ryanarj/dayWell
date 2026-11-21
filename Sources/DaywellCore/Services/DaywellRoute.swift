import Foundation

public enum DaywellRoute: Equatable, Sendable {
    case task(UUID)
    case checklist(UUID)
    case energy

    public static func parse(identifier: String) -> DaywellRoute? {
        if let url = URL(string: identifier) {
            return parse(url: url)
        }
        return nil
    }

    public static func parse(url: URL) -> DaywellRoute? {
        guard url.scheme == "daywell" else { return nil }
        let host = url.host()
        let pathComponents = url.pathComponents.filter { $0 != "/" }

        if host == "task", let idString = pathComponents.first, let id = UUID(uuidString: idString) {
            return .task(id)
        }
        if host == "checklist", let idString = pathComponents.first, let id = UUID(uuidString: idString) {
            return .checklist(id)
        }
        if host == "energy" {
            return .energy
        }
        return nil
    }

    public var url: URL {
        switch self {
        case .task(let id):
            return URL(string: "daywell://task/\(id.uuidString)")!
        case .checklist(let id):
            return URL(string: "daywell://checklist/\(id.uuidString)")!
        case .energy:
            return URL(string: "daywell://energy")!
        }
    }
}

public extension Notification.Name {
    static let daywellRouteEnqueued = Notification.Name("app.daywell.routeEnqueued")
}

@MainActor
public final class DaywellRouteBridge {
    public static let shared = DaywellRouteBridge()

    private var pendingRoute: DaywellRoute?

    public init() {}

    public func enqueue(_ route: DaywellRoute) {
        pendingRoute = route
        NotificationCenter.default.post(name: .daywellRouteEnqueued, object: nil)
    }

    public func consumePendingRoute() -> DaywellRoute? {
        defer { pendingRoute = nil }
        return pendingRoute
    }
}
