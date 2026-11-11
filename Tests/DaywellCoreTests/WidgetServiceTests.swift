import Foundation
import SwiftData
import Testing
@testable import DaywellCore

@Suite("DW-SYS-001 & DW-SYS-003 & DW-SYS-007 Widget services and snapshots")
struct WidgetServiceTests {

    @Test("DW-SYS-001 Given shared store unavailable, widget snapshot indicates store unavailable with fallback message")
    @MainActor
    func storeUnavailableFallback() throws {
        let env = DaywellStoreEnvironment(
            appGroupURL: { nil }, // Simulate unavailable App Group (free signing)
            applicationSupportURL: { URL(fileURLWithPath: "/tmp/daywell-test-\(UUID().uuidString)") }
        )

        let loader = DaywellWidgetDataLoader(environment: env)
        let entry = loader.loadSnapshot(now: Date())

        #expect(entry.storeAvailable == false)
        #expect(entry.fallbackMessage == "Open Daywell to see your day.")
    }

    @Test("DW-SYS-001 Small and Medium widget snapshots load energy and up to 3 priorities when store available")
    @MainActor
    func storeAvailableLoadsEnergyAndPriorities() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let fixedDate = Date(timeIntervalSince1970: 1700000000)
        let localDay = LocalDay.today(calendar: .current, now: fixedDate)

        // Seed energy = 4
        let energyEntry = EnergyEntry(day: localDay, level: 4, note: "Good morning")
        context.insert(energyEntry)

        // Seed 4 tasks
        for i in 1...4 {
            let task = TaskItem(
                title: "Task \(i)",
                priority: .essential,
                effort: 1,
                scheduledDay: localDay
            )
            context.insert(task)
        }
        try context.save()

        let loader = DaywellWidgetDataLoader(
            contextProvider: { context },
            isAppGroupAvailable: { true }
        )

        let entry = loader.loadSnapshot(now: fixedDate)
        #expect(entry.storeAvailable == true)
        #expect(entry.energy == 4)
        #expect(entry.energyLabel == "Good")
        #expect(entry.priorities.count == 3) // Capped at 3 priorities
        #expect(entry.priorities[0].title == "Task 1")
        #expect(entry.priorities[1].title == "Task 2")
        #expect(entry.priorities[2].title == "Task 3")
    }

    @Test("DW-SYS-003 Lock Screen accessory circular and rectangular snapshots have energy and next priority")
    @MainActor
    func lockScreenAccessoryData() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let fixedDate = Date(timeIntervalSince1970: 1700000000)
        let localDay = LocalDay.today(calendar: .current, now: fixedDate)

        let energyEntry = EnergyEntry(day: localDay, level: 3)
        context.insert(energyEntry)

        let task = TaskItem(
            title: "Urgent call",
            priority: .essential,
            effort: 1,
            scheduledDay: localDay
        )
        context.insert(task)
        try context.save()

        let loader = DaywellWidgetDataLoader(
            contextProvider: { context },
            isAppGroupAvailable: { true }
        )

        let entry = loader.loadSnapshot(now: fixedDate)
        #expect(entry.energy == 3)
        #expect(entry.nextPriorityTitle == "Urgent call")
    }

    @Test("DW-SYS-007 Widget redaction respects AppSettings widgetRedaction toggle")
    @MainActor
    func widgetRedactionSetting() throws {
        let container = try DaywellStore.make(inMemory: true)
        let context = container.mainContext
        let settingsRepo = SwiftDataSettingsRepository(context: context)

        let loader = DaywellWidgetDataLoader(
            contextProvider: { context },
            isAppGroupAvailable: { true }
        )

        // Default is true
        var entry = loader.loadSnapshot(now: Date())
        #expect(entry.widgetRedactionEnabled == true)

        // Update to false
        try settingsRepo.update { $0.widgetRedaction = false }
        entry = loader.loadSnapshot(now: Date())
        #expect(entry.widgetRedactionEnabled == false)
    }
}
