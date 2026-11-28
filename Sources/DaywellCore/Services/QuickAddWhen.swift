import Foundation

public enum QuickAddWhen: String, CaseIterable, Identifiable, Sendable {
    case today = "Today"
    case tomorrow = "Tomorrow"
    case someday = "Someday"

    public var id: String { rawValue }

    public func targetDay(relativeTo today: LocalDay, calendar: Calendar = .current) -> LocalDay? {
        switch self {
        case .today:
            return today
        case .tomorrow:
            return today.adding(days: 1, calendar: calendar)
        case .someday:
            return nil
        }
    }
}
