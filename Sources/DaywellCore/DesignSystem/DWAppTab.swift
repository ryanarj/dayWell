import Foundation

public enum DWAppTab: String, CaseIterable, Identifiable, Sendable {
    case today
    case tasks
    case prepare
    case reflect

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: "Today"
        case .tasks: "Tasks"
        case .prepare: "Prepare"
        case .reflect: "Reflect"
        }
    }

    public var systemImage: String {
        switch self {
        case .today: "sun.horizon"
        case .tasks: "checklist"
        case .prepare: "bag"
        case .reflect: "book.closed"
        }
    }

    public var accessibilityLabel: String {
        switch self {
        case .today: "Today tab"
        case .tasks: "Tasks tab"
        case .prepare: "Prepare tab"
        case .reflect: "Reflect tab"
        }
    }

    public var emptyTitle: String {
        switch self {
        case .today: "Make today manageable."
        case .tasks: "Nothing planned yet."
        case .prepare: "Reusable checklists for recurring days."
        case .reflect: "A quiet place to look back."
        }
    }

    public var emptyMessage: String {
        switch self {
        case .today: "Nothing planned. That's allowed."
        case .tasks: "When you're ready, add a small step for today or someday."
        case .prepare: "Create a checklist for treatment days, appointments, groceries, or rest days."
        case .reflect: "Optional daily reflection when you want a moment with yourself."
        }
    }
}
