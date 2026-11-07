import Foundation

public enum DaywellValidationError: Error, Equatable, Sendable {
    case energyLevelOutOfRange(Int)
    case energyNoteTooLong(Int)
    case emptyTaskTitle
    case taskTitleTooLong(Int)
    case taskEffortOutOfRange(Int)
    case taskNotFound(UUID)

    public var gentleMessage: String {
        switch self {
        case .energyLevelOutOfRange:
            "Choose an energy level from 1 to 5."
        case .energyNoteTooLong:
            "Let's keep this note under 500 characters."
        case .emptyTaskTitle:
            "Let's add a short title first."
        case .taskTitleTooLong:
            "Let's keep the title under 200 characters."
        case .taskEffortOutOfRange:
            "Choose an effort level from 1 to 5."
        case .taskNotFound:
            "We couldn't find that task anymore."
        }
    }
}

public enum DaywellValidator {
    public static let energyRange = 1...5
    public static let maxEnergyNoteLength = 500
    public static let maxTaskTitleLength = 200
    public static let effortRange = 1...5

    public static func validateEnergyLevel(_ level: Int) throws {
        guard energyRange.contains(level) else {
            throw DaywellValidationError.energyLevelOutOfRange(level)
        }
    }

    public static func normalizeAndValidateEnergyNote(_ note: String?) throws -> String? {
        guard let raw = note else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard trimmed.count <= maxEnergyNoteLength else {
            throw DaywellValidationError.energyNoteTooLong(trimmed.count)
        }
        return trimmed
    }

    public static func normalizeAndValidateTaskTitle(_ title: String) throws -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DaywellValidationError.emptyTaskTitle
        }
        guard trimmed.count <= maxTaskTitleLength else {
            throw DaywellValidationError.taskTitleTooLong(trimmed.count)
        }
        return trimmed
    }

    public static func normalizeTaskNotes(_ notes: String?) -> String? {
        guard let raw = notes else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public static func validateTaskEffort(_ effort: Int) throws {
        guard effortRange.contains(effort) else {
            throw DaywellValidationError.taskEffortOutOfRange(effort)
        }
    }
}
