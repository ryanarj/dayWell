import Foundation

public enum DaywellValidationError: Error, Equatable, Sendable {
    case energyLevelOutOfRange(Int)
    case energyNoteTooLong(Int)
    case emptyTaskTitle
    case taskTitleTooLong(Int)
    case taskEffortOutOfRange(Int)
    case taskNotFound(UUID)
    case emptyChecklistTitle
    case checklistTitleTooLong(Int)
    case emptyChecklistItemTitle
    case checklistItemTitleTooLong(Int)
    case checklistNotFound(UUID)
    case checklistItemNotFound(UUID)
    case checklistRunNotFound(UUID)
    case emptyReflection
    case emptyRoutineTitle
    case routineTitleTooLong(Int)
    case emptyRoutineWeekdays
    case routineNotFound(UUID)
    case emptyHelperRequestTitle
    case helperRequestTitleTooLong(Int)
    case helperRequestNotFound(UUID)
    case noHelperRequestsSelected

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
        case .emptyChecklistTitle:
            "Let's add a short title first."
        case .checklistTitleTooLong:
            "Let's keep the title under 200 characters."
        case .emptyChecklistItemTitle:
            "Let's add a short item title first."
        case .checklistItemTitleTooLong:
            "Let's keep the item under 200 characters."
        case .checklistNotFound:
            "We couldn't find that checklist anymore."
        case .checklistItemNotFound:
            "We couldn't find that checklist item anymore."
        case .checklistRunNotFound:
            "We couldn't find that checklist session anymore."
        case .emptyReflection:
            "Write a few words in at least one prompt before saving."
        case .emptyRoutineTitle:
            "Let's add a short title first."
        case .routineTitleTooLong:
            "Let's keep the title under 200 characters."
        case .emptyRoutineWeekdays:
            "Pick at least one day of the week."
        case .routineNotFound:
            "We couldn't find that routine anymore."
        case .emptyHelperRequestTitle:
            "Let's add a short title first."
        case .helperRequestTitleTooLong:
            "Let's keep the title under 200 characters."
        case .helperRequestNotFound:
            "We couldn't find that request anymore."
        case .noHelperRequestsSelected:
            "Select at least one request to share."
        }
    }
}

public enum DaywellValidator {
    public static let energyRange = 1...5
    public static let maxEnergyNoteLength = 500
    public static let maxTaskTitleLength = 200
    public static let maxChecklistTitleLength = 200
    public static let maxChecklistItemTitleLength = 200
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

    public static func normalizeAndValidateChecklistTitle(_ title: String) throws -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DaywellValidationError.emptyChecklistTitle
        }
        guard trimmed.count <= maxChecklistTitleLength else {
            throw DaywellValidationError.checklistTitleTooLong(trimmed.count)
        }
        return trimmed
    }

    public static func normalizeOptionalText(_ text: String?) -> String? {
        guard let raw = text else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public static func normalizeAndValidateChecklistItemTitle(_ title: String) throws -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DaywellValidationError.emptyChecklistItemTitle
        }
        guard trimmed.count <= maxChecklistItemTitleLength else {
            throw DaywellValidationError.checklistItemTitleTooLong(trimmed.count)
        }
        return trimmed
    }

    public static func normalizeAndValidateReflectionFields(
        wentWell: String?,
        wasDifficult: String?,
        tomorrowNote: String?
    ) throws -> (wentWell: String?, wasDifficult: String?, tomorrowNote: String?) {
        let normalizedWentWell = normalizeOptionalText(wentWell)
        let normalizedWasDifficult = normalizeOptionalText(wasDifficult)
        let normalizedTomorrowNote = normalizeOptionalText(tomorrowNote)

        guard normalizedWentWell != nil || normalizedWasDifficult != nil || normalizedTomorrowNote != nil else {
            throw DaywellValidationError.emptyReflection
        }
        return (normalizedWentWell, normalizedWasDifficult, normalizedTomorrowNote)
    }

    public static func normalizeAndValidateRoutineTitle(_ title: String) throws -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DaywellValidationError.emptyRoutineTitle
        }
        guard trimmed.count <= maxTaskTitleLength else {
            throw DaywellValidationError.routineTitleTooLong(trimmed.count)
        }
        return trimmed
    }

    public static func validateRoutineWeekdays(_ weekdays: Set<RoutineWeekday>) throws {
        guard !weekdays.isEmpty else {
            throw DaywellValidationError.emptyRoutineWeekdays
        }
    }

    public static func normalizeAndValidateHelperRequestTitle(_ title: String) throws -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw DaywellValidationError.emptyHelperRequestTitle
        }
        guard trimmed.count <= maxTaskTitleLength else {
            throw DaywellValidationError.helperRequestTitleTooLong(trimmed.count)
        }
        return trimmed
    }
}
