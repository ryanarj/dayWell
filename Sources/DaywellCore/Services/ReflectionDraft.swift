import Foundation

public struct ReflectionDraft: Equatable, Sendable {
    public var wentWell: String
    public var wasDifficult: String
    public var tomorrowNote: String

    public init(
        wentWell: String = "",
        wasDifficult: String = "",
        tomorrowNote: String = ""
    ) {
        self.wentWell = wentWell
        self.wasDifficult = wasDifficult
        self.tomorrowNote = tomorrowNote
    }

    public init(from snapshot: ReflectionSnapshot?) {
        self.wentWell = snapshot?.wentWell ?? ""
        self.wasDifficult = snapshot?.wasDifficult ?? ""
        self.tomorrowNote = snapshot?.tomorrowNote ?? ""
    }

    public var canSave: Bool {
        !wentWell.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !wasDifficult.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !tomorrowNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func isDirty(comparedTo saved: ReflectionSnapshot?) -> Bool {
        let baseline = ReflectionDraft(from: saved)
        return self != baseline
    }

    public func reconcilingReload(
        previousSaved: ReflectionSnapshot?,
        newSaved: ReflectionSnapshot?,
        dayChanged: Bool
    ) -> ReflectionDraft {
        if dayChanged || !isDirty(comparedTo: previousSaved) {
            return ReflectionDraft(from: newSaved)
        }
        return self
    }
}
