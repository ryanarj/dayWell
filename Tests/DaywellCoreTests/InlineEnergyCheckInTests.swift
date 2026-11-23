import Foundation
import SwiftUI
import Testing
@testable import DaywellCore

@Suite("DW-EASE-001 One-tap inline energy check-in")
@MainActor
struct InlineEnergyCheckInTests {
    @MainActor
    final class Recorder {
        var values: [Int] = []
    }

    private func makeCheckIn(
        commits: @escaping @MainActor (Int) -> Void
    ) -> InlineEnergyCheckIn {
        InlineEnergyCheckIn(
            debounce: .milliseconds(600),
            sleep: { _ in await Task.yield() },
            onCommit: commits
        )
    }

    @Test("DW-EASE-001 a tap saves the selected level immediately")
    func tapCommitsImmediately() {
        let committed = Recorder()
        let checkIn = makeCheckIn { committed.values.append($0) }

        checkIn.select(4, source: .tap)

        #expect(committed.values == [4])
        #expect(checkIn.hasPendingCommit == false)
    }

    @Test("DW-EASE-001 VoiceOver adjustments coalesce into one save of the last level")
    func adjustmentsAreDebounced() async {
        let committed = Recorder()
        let checkIn = makeCheckIn { committed.values.append($0) }

        checkIn.select(3, source: .adjustment)
        checkIn.select(4, source: .adjustment)
        checkIn.select(5, source: .adjustment)

        #expect(committed.values.isEmpty)
        #expect(checkIn.hasPendingCommit)

        await checkIn.waitForPendingCommit()

        #expect(committed.values == [5])
        #expect(checkIn.hasPendingCommit == false)
    }

    @Test("DW-EASE-001 a tap after an adjustment cancels the pending save")
    func tapCancelsPendingAdjustment() async {
        let committed = Recorder()
        let checkIn = makeCheckIn { committed.values.append($0) }

        checkIn.select(2, source: .adjustment)
        checkIn.select(4, source: .tap)
        await checkIn.waitForPendingCommit()

        #expect(committed.values == [4])
    }

    @Test("DW-EASE-001 out-of-range levels never save")
    func outOfRangeLevelsAreIgnored() async {
        let committed = Recorder()
        let checkIn = makeCheckIn { committed.values.append($0) }

        checkIn.select(0, source: .tap)
        checkIn.select(6, source: .adjustment)
        await checkIn.waitForPendingCommit()

        #expect(committed.values.isEmpty)
    }

    @Test("DW-EASE-001 EnergySelector reports the selection source to its callback")
    func energySelectorExposesSelectionCallback() {
        var selected: Int? = nil
        var reported: [(Int, EnergySelectionSource)] = []
        let selector = EnergySelector(
            selectedLevel: Binding(get: { selected }, set: { selected = $0 }),
            onSelect: { level, source in reported.append((level, source)) }
        )

        selector.select(2, source: .tap)
        selector.select(3, source: .adjustment)

        #expect(selected == 3)
        #expect(reported.map(\.0) == [2, 3])
        #expect(reported.map(\.1) == [.tap, .adjustment])
    }
}
