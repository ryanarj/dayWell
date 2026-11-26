import Foundation

/// Represents a reversible action in Daywell (DW-EASE-003).
public enum UndoAction: Equatable, Sendable {
    case reschedule(taskID: UUID, from: LocalDay?)
    case unskip(routineID: UUID, on: LocalDay)
}
