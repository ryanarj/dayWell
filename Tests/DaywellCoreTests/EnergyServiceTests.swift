import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-ENERGY-001..004 Energy service and repository")
struct EnergyServiceTests {
    @Test("DW-ENERGY-001 Setting energy to 3 saves today's entry; levels 1 and 5 are accepted")
    @MainActor
    func setEnergyValidLevelsAccepted() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repository = SwiftDataEnergyRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let service = EnergyService(
            repository: repository,
            calendar: .current,
            now: { Date(timeIntervalSince1970: 1_794_050_000) }
        )

        let entry3 = try service.setEnergy(level: 3, on: today)
        #expect(entry3.day == today)
        #expect(entry3.level == 3)

        let day1 = today.adding(days: -1)
        let entry1 = try service.setEnergy(level: 1, on: day1)
        #expect(entry1.level == 1)

        let day5 = today.adding(days: 1)
        let entry5 = try service.setEnergy(level: 5, on: day5)
        #expect(entry5.level == 5)
    }

    @Test("DW-ENERGY-001 Levels 0 and 6 throw validation error and nothing is saved", arguments: [0, 6, -1, 10])
    @MainActor
    func setEnergyInvalidLevelsRejected(invalidLevel: Int) throws {
        let container = try DaywellStore.make(inMemory: true)
        let repository = SwiftDataEnergyRepository(context: container.mainContext)
        let today = try LocalDay(isoString: "2026-11-07")
        let service = EnergyService(repository: repository)

        #expect(throws: DaywellValidationError.energyLevelOutOfRange(invalidLevel)) {
            _ = try service.setEnergy(level: invalidLevel, on: today)
        }

        let stored = try service.energy(on: today)
        #expect(stored == nil)
        let allEntries = try repository.allEntries()
        #expect(allEntries.isEmpty)
    }

    @Test("DW-ENERGY-002 Changing today's energy from 2 to 4 keeps a single entry and persists across container re-creation")
    @MainActor
    func oneEntryPerDayUpsertsAndPersistsAcrossRestart() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appending(path: "DaywellEnergyRestartTest-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let env = DaywellStoreEnvironment(
            appGroupURL: { nil },
            applicationSupportURL: { tempDir }
        )
        let today = try LocalDay(isoString: "2026-11-07")

        let firstID: UUID
        do {
            let container = try DaywellStore.make(inMemory: false, environment: env)
            let repo = SwiftDataEnergyRepository(context: container.mainContext)
            let service = EnergyService(repository: repo)

            let initial = try service.setEnergy(level: 2, on: today)
            firstID = initial.id
            #expect(initial.level == 2)

            let updated = try service.setEnergy(level: 4, on: today)
            #expect(updated.id == firstID)
            #expect(updated.level == 4)

            let allForToday = try repo.allEntries().filter { $0.day == today }
            #expect(allForToday.count == 1)
        }

        // Re-create container ("app restart")
        let reopenedContainer = try DaywellStore.make(inMemory: false, environment: env)
        let reopenedRepo = SwiftDataEnergyRepository(context: reopenedContainer.mainContext)
        let reopenedService = EnergyService(repository: reopenedRepo)

        let persisted = try #require(try reopenedService.energy(on: today))
        #expect(persisted.id == firstID)
        #expect(persisted.level == 4)
        #expect(try reopenedRepo.allEntries().count == 1)
    }

    @Test("DW-ENERGY-003 User can add, edit, or clear optional note (<= 500 chars); whitespace-only stored as nil")
    @MainActor
    func energyNoteAddEditClearAndValidateLength() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataEnergyRepository(context: container.mainContext)
        let service = EnergyService(repository: repo)
        let today = try LocalDay(isoString: "2026-11-07")

        let created = try service.setEnergy(level: 3, note: "  Slept peacefully  ", on: today)
        #expect(created.note == "Slept peacefully")

        let edited = try service.updateNote("Quiet morning walk", on: today)
        #expect(edited?.note == "Quiet morning walk")

        // Whitespace-only clears to nil
        let cleared = try service.updateNote("   \n\t  ", on: today)
        #expect(cleared?.note == nil)
        #expect(try service.energy(on: today)?.note == nil)

        // Boundary: 500 chars accepted
        let maxNote = String(repeating: "a", count: 500)
        let atBoundary = try service.updateNote(maxNote, on: today)
        #expect(atBoundary?.note?.count == 500)

        // 501 chars rejected
        let tooLongNote = String(repeating: "a", count: 501)
        #expect(throws: DaywellValidationError.energyNoteTooLong(501)) {
            _ = try service.updateNote(tooLongNote, on: today)
        }
        // Previous 500-char note remains intact
        #expect(try service.energy(on: today)?.note?.count == 500)
    }

    @Test("DW-ENERGY-004 History returns recorded levels per day, empty for unrecorded days, and no clinical labels")
    @MainActor
    func energyHistoryReturnsRecordedAndEmptyDaysWithoutClinicalCopy() throws {
        let container = try DaywellStore.make(inMemory: true)
        let repo = SwiftDataEnergyRepository(context: container.mainContext)
        let service = EnergyService(repository: repo)

        let day1 = try LocalDay(isoString: "2026-11-04")
        let day2 = try LocalDay(isoString: "2026-11-05")
        let day3 = try LocalDay(isoString: "2026-11-06")
        let day4 = try LocalDay(isoString: "2026-11-07")

        _ = try service.setEnergy(level: 2, note: "Quiet day", on: day1)
        _ = try service.setEnergy(level: 4, on: day3)
        _ = try service.setEnergy(level: 5, on: day4)

        let history = try service.history(from: day1, to: day4)
        #expect(history.count == 4)
        #expect(history[0].day == day1)
        #expect(history[0].level == 2)
        #expect(history[0].note == "Quiet day")
        #expect(history[1].day == day2)
        #expect(history[1].level == nil)
        #expect(history[2].day == day3)
        #expect(history[2].level == 4)
        #expect(history[3].day == day4)
        #expect(history[3].level == 5)

        // Direct lookup for previous day returns historical value
        let previous = try #require(try service.energy(on: day1))
        #expect(previous.level == 2)

        // Verify DESIGN.md energy copy has no clinical/medical terms
        let forbiddenWords = ["symptom", "fatigue", "diagnosis", "score", "trend", "clinical", "medical", "patient"]
        for level in 1...5 {
            let descriptor = try #require(EnergyLevelCopy.descriptor(for: level))
            let combined = "\(descriptor.label) \(descriptor.supportiveLine)".lowercased()
            for word in forbiddenWords {
                #expect(!combined.contains(word))
            }
        }
    }
}
