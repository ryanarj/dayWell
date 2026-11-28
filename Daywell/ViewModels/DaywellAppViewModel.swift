import DaywellCore
import Foundation
import Observation
import SwiftData
#if canImport(UIKit)
import UIKit
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif

extension TaskPriority {
    var designStyle: DWPriorityStyle {
        switch self {
        case .essential: .essential
        case .optional: .optional
        case .canWait: .canWait
        }
    }
}

@Observable
@MainActor
final class DaywellAppViewModel {
    private let energyService: EnergyService
    private let taskService: TaskService
    private let todayService: TodayService
    private let reminderService: ReminderService
    private let routineService: RoutineService
    private let helperService: HelperService
    private let settingsRepository: (any SettingsRepositoryProtocol)?
    private let taskRepository: (any TaskRepositoryProtocol)?
    private let checklistRepository: (any ChecklistRepositoryProtocol)?
    private let spotlightService: SpotlightIndexingService
    private let backupService: DaywellBackupService?
    private let dataResetService: DataResetService?
    private let calendar: Calendar
    private let now: () -> Date
    private var hasPerformedLaunchLockCheck = false
    private var lastEnsuredRoutineDay: LocalDay?

    let appLockManager: AppLockManager
    var selectedTab: DWAppTab = .today
    private(set) var todaySnapshot: TodaySnapshot
    private(set) var taskSections: TaskScreenSections
    private(set) var energyHistory: [EnergyHistoryDay] = []
    private(set) var isEffortBudgetHintEnabled: Bool = true
    private(set) var isSpotlightEnabled: Bool = true
    private(set) var isWidgetRedactionEnabled: Bool = true
    private(set) var isAppLockEnabled: Bool = false
    private(set) var onboardingCompleted: Bool = false
    private(set) var reminderSettings: ReminderSettingsSnapshot = ReminderSettingsSnapshot(
        isEnergyReminderEnabled: false,
        energyReminderTime: nil,
        showDetailsInNotifications: false
    )
    private(set) var routines: [RoutineSnapshot] = []
    private(set) var helperSections: HelperRequestSections = HelperRequestSections()
    private(set) var pendingRoute: DaywellRoute?
    private var tabRefreshTracker = TabRefreshTracker()
    @ObservationIgnored private var inlineEnergyCheckIn: InlineEnergyCheckIn?
    var errorMessage: String?

    // DW-EASE-003 Undo Toast State
    struct ToastState: Equatable {
        let message: String
        let undoAction: UndoAction
    }
    private(set) var activeToast: ToastState?
    @ObservationIgnored private var toastDismissTask: Task<Void, Never>?

    init(
        energyService: EnergyService,
        taskService: TaskService,
        todayService: TodayService,
        reminderService: ReminderService,
        routineService: RoutineService,
        helperService: HelperService,
        settingsRepository: (any SettingsRepositoryProtocol)? = nil,
        taskRepository: (any TaskRepositoryProtocol)? = nil,
        checklistRepository: (any ChecklistRepositoryProtocol)? = nil,
        spotlightService: SpotlightIndexingService = SpotlightIndexingService(),
        backupService: DaywellBackupService? = nil,
        dataResetService: DataResetService? = nil,
        appLockManager: AppLockManager = AppLockManager(),
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.energyService = energyService
        self.taskService = taskService
        self.todayService = todayService
        self.reminderService = reminderService
        self.routineService = routineService
        self.helperService = helperService
        self.settingsRepository = settingsRepository
        self.taskRepository = taskRepository
        self.checklistRepository = checklistRepository
        self.spotlightService = spotlightService
        self.backupService = backupService
        self.dataResetService = dataResetService
        self.appLockManager = appLockManager
        self.calendar = calendar
        self.now = now

        let initialDay = LocalDay.today(calendar: calendar, now: now())
        self.todaySnapshot = TodaySnapshot(
            day: initialDay,
            greeting: TodayGreeting.resolve(for: now(), calendar: calendar),
            energyCard: .checkInPrompt(title: "How much room do you have today?"),
            priorities: PriorityGroupedTasks(),
            completedToday: [],
            progress: TodayProgressSummary(completedCount: 0, totalCount: 0),
            bringForwardBanner: nil,
            isGentleDayActive: false,
            hiddenByGentleDayCount: 0,
            effortBudgetHint: nil
        )
        self.taskSections = TaskScreenSections(
            today: PriorityGroupedTasks(),
            upcoming: PriorityGroupedTasks(),
            someday: PriorityGroupedTasks(),
            done: []
        )
        self.inlineEnergyCheckIn = InlineEnergyCheckIn { [weak self] level in
            self?.setEnergy(level: level, note: nil)
        }
        refresh()
        consumeRouteBridgeIfNeeded()
    }

    convenience init(
        container: ModelContainer,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        let context = container.mainContext
        let energyRepo = SwiftDataEnergyRepository(context: context)
        let taskRepo = SwiftDataTaskRepository(context: context)
        let settingsRepo = SwiftDataSettingsRepository(context: context)
        let routineRepo = SwiftDataRoutineRepository(context: context)
        let helperRepo = SwiftDataHelperRepository(context: context)

        let args = ProcessInfo.processInfo.arguments
        let isUITesting = args.contains("--uitesting-in-memory") || args.contains("-DaywellInMemoryStore")
        let scheduler: any NotificationSchedulerProtocol =
            isUITesting ? InMemoryNotificationScheduler() : UserNotificationScheduler(calendar: calendar)

        let reminderService = ReminderService(
            settingsRepository: settingsRepo,
            taskRepository: taskRepo,
            scheduler: scheduler,
            calendar: calendar
        )
        let spotlightService = SpotlightIndexingService()
        let energyService = EnergyService(repository: energyRepo, calendar: calendar, now: now)
        let taskService = TaskService(
            taskRepository: taskRepo,
            energyRepository: energyRepo,
            settingsRepository: settingsRepo,
            reminderService: reminderService,
            spotlightService: spotlightService,
            calendar: calendar,
            now: now
        )
        let todayService = TodayService(
            energyRepository: energyRepo,
            taskRepository: taskRepo,
            settingsRepository: settingsRepo,
            calendar: calendar,
            now: now
        )
        let routineService = RoutineService(
            routineRepository: routineRepo,
            taskRepository: taskRepo,
            reminderService: reminderService,
            spotlightService: spotlightService,
            calendar: calendar,
            now: now
        )
        let helperService = HelperService(
            repository: helperRepo,
            now: now
        )
        let checklistRepo = SwiftDataChecklistRepository(context: context)
        let backupService = DaywellBackupService(context: context)
        #if canImport(CoreSpotlight)
        let spotlightClient: (any SpotlightIndexClientProtocol)? = CoreSpotlightClient()
        #else
        let spotlightClient: (any SpotlightIndexClientProtocol)? = nil
        #endif
        let dataResetService = DataResetService(
            context: context,
            settingsRepository: settingsRepo,
            notificationScheduler: scheduler,
            spotlightClient: spotlightClient,
            onWidgetsReload: {
                #if canImport(WidgetKit)
                WidgetCenter.shared.reloadAllTimelines()
                #endif
            }
        )

        self.init(
            energyService: energyService,
            taskService: taskService,
            todayService: todayService,
            reminderService: reminderService,
            routineService: routineService,
            helperService: helperService,
            settingsRepository: settingsRepo,
            taskRepository: taskRepo,
            checklistRepository: checklistRepo,
            spotlightService: spotlightService,
            backupService: backupService,
            dataResetService: dataResetService,
            calendar: calendar,
            now: now
        )
    }

    var currentDay: LocalDay {
        LocalDay.today(calendar: calendar, now: now())
    }

    func refresh() {
        apply(.dayChanged)
    }

    func apply(_ mutation: DaywellMutation) {
        let scope = RefreshPolicy.scope(for: mutation)
        do {
            let today = currentDay
            if mutation == .reset {
                lastEnsuredRoutineDay = nil
            }
            if RefreshPolicy.ensuresRoutineInstances(
                for: mutation,
                lastEnsuredDay: lastEnsuredRoutineDay,
                currentDay: today
            ) {
                _ = try routineService.ensureInstances(for: today)
                lastEnsuredRoutineDay = today
            }
            if scope.contains(.today) {
                todaySnapshot = try todayService.snapshot(on: today)
            }
            if scope.contains(.tasks) {
                taskSections = try taskService.taskScreenSections(today: today)
            }
            if scope.contains(.energyHistory) {
                let startDay = today.adding(days: -13, calendar: calendar)
                energyHistory = try energyService.history(from: startDay, to: today)
            }
            if scope.contains(.routines) {
                routines = try routineService.allRoutines()
            }
            if scope.contains(.helpers) {
                helperSections = try helperService.requestSections()
            }
            if scope.contains(.settings) {
                isEffortBudgetHintEnabled = try taskService.isEffortBudgetHintEnabled()
                reminderSettings = try reminderService.reminderSettings()
                if let settingsRepo = settingsRepository {
                    let settings = try settingsRepo.settings()
                    isSpotlightEnabled = settings.spotlightEnabled
                    isWidgetRedactionEnabled = settings.widgetRedaction
                    isAppLockEnabled = settings.appLockEnabled
                    appLockManager.isAppLockEnabled = settings.appLockEnabled
                    if !hasPerformedLaunchLockCheck {
                        hasPerformedLaunchLockCheck = true
                        appLockManager.lockOnLaunchIfNeeded()
                    }
                    onboardingCompleted = settings.onboardingCompleted
                }
            }

            if RefreshPolicy.syncsSpotlight(for: mutation),
               let taskRepo = taskRepository,
               let checklistRepo = checklistRepository,
               settingsRepository != nil {
                let tasks = try taskRepo.fetchAll()
                let checklists = try checklistRepo.allChecklists()
                try? spotlightService.syncAll(tasks: tasks, checklists: checklists, isEnabled: isSpotlightEnabled)
            }

            if RefreshPolicy.reloadsWidgets(for: mutation) {
                #if canImport(WidgetKit)
                WidgetCenter.shared.reloadAllTimelines()
                #endif
            }

            tabRefreshTracker.recordMutation(
                mutation,
                activeTab: selectedTab,
                currentDay: today
            )
            if scope.contains(.today) {
                tabRefreshTracker.markLoaded(.today, on: today)
            }
            if scope.contains(.tasks) {
                tabRefreshTracker.markLoaded(.tasks, on: today)
            }

            errorMessage = nil
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "Something didn't save just now. Please try again."
        }
    }

    func notifyExternalMutation(_ mutation: DaywellMutation) {
        let today = currentDay
        tabRefreshTracker.recordMutation(
            mutation,
            activeTab: selectedTab,
            currentDay: today
        )
        if RefreshPolicy.syncsSpotlight(for: mutation),
           let taskRepo = taskRepository,
           let checklistRepo = checklistRepository,
           settingsRepository != nil {
            if let tasks = try? taskRepo.fetchAll(),
               let checklists = try? checklistRepo.allChecklists() {
                try? spotlightService.syncAll(
                    tasks: tasks,
                    checklists: checklists,
                    isEnabled: isSpotlightEnabled
                )
            }
        }
    }

    func consumeTabNeedsReload(_ tab: DWAppTab) -> Bool {
        tabRefreshTracker.consumeNeedsReload(for: tab, currentDay: currentDay)
    }

    func markTabLoaded(_ tab: DWAppTab) {
        tabRefreshTracker.markLoaded(tab, on: currentDay)
    }

    func setEnergy(level: Int, note: String?) {
        do {
            _ = try energyService.setEnergy(level: level, note: note, on: currentDay)
            apply(.energy)
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
        } catch {
            errorMessage = "We couldn't save your energy entry right now."
        }
    }

    /// DW-EASE-001: a tap on Today's inline selector saves at once;
    /// VoiceOver adjustments save after a short pause.
    func selectInlineEnergy(_ level: Int, source: EnergySelectionSource) {
        inlineEnergyCheckIn?.select(level, source: source)
    }

    func quickAddTask(
        title: String,
        priority: TaskPriority = .optional,
        when: QuickAddWhen = .today,
        effort: Int = 2
    ) -> Bool {
        do {
            if when == .today && effort == 2 {
                _ = try todayService.quickAddTask(title: title, priority: priority, on: currentDay, effort: effort)
            } else {
                let scheduledDay = when.targetDay(relativeTo: currentDay, calendar: calendar)
                _ = try taskService.createTask(
                    title: title,
                    notes: nil,
                    priority: priority,
                    effort: effort,
                    scheduledDay: scheduledDay,
                    reminderAt: nil
                )
            }
            apply(.task)
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that task right now."
            return false
        }
    }

    func saveTask(
        editingID: UUID?,
        title: String,
        notes: String?,
        priority: TaskPriority,
        effort: Int,
        scheduledDay: LocalDay?,
        reminderAt: Date? = nil
    ) -> Bool {
        do {
            if let editingID {
                _ = try taskService.updateTask(
                    id: editingID,
                    title: title,
                    notes: notes,
                    priority: priority,
                    effort: effort,
                    scheduledDay: scheduledDay,
                    reminderAt: reminderAt
                )
            } else {
                _ = try taskService.createTask(
                    title: title,
                    notes: notes,
                    priority: priority,
                    effort: effort,
                    scheduledDay: scheduledDay,
                    reminderAt: reminderAt
                )
            }
            apply(.task)
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that task right now."
            return false
        }
    }

    func toggleTaskCompleted(id: UUID, isCompleted: Bool) {
        do {
            _ = try taskService.setCompleted(id: id, isCompleted: !isCompleted)
            apply(.task)
        } catch {
            errorMessage = "We couldn't update that task right now."
        }
    }

    func moveTaskToTomorrow(id: UUID) {
        do {
            let previousDay = taskSnapshot(id: id)?.scheduledDay
            _ = try taskService.moveToTomorrow(id: id, today: currentDay)
            apply(.task)
            showToast(message: "Moved to tomorrow", undoAction: .reschedule(taskID: id, from: previousDay))
        } catch {
            errorMessage = "We couldn't move that task right now."
        }
    }

    func rescheduleTask(id: UUID, to day: LocalDay?) {
        do {
            _ = try taskService.reschedule(id: id, to: day)
            apply(.task)
        } catch {
            errorMessage = "We couldn't reschedule that task right now."
        }
    }

    func showToast(message: String, undoAction: UndoAction) {
        toastDismissTask?.cancel()
        activeToast = ToastState(message: message, undoAction: undoAction)
        #if canImport(UIKit)
        UIAccessibility.post(notification: .announcement, argument: message)
        let isVoiceOverRunning = UIAccessibility.isVoiceOverRunning
        #else
        let isVoiceOverRunning = false
        #endif
        let isUITesting = ProcessInfo.processInfo.arguments.contains("--uitesting-in-memory")
        let dismissDelay: Duration = isUITesting ? .seconds(12) : (isVoiceOverRunning ? .seconds(8) : .seconds(4))
        toastDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: dismissDelay)
            if !Task.isCancelled {
                self?.dismissToast()
            }
        }
    }

    func dismissToast() {
        toastDismissTask?.cancel()
        toastDismissTask = nil
        activeToast = nil
    }

    func performUndo() {
        guard let toast = activeToast else { return }
        dismissToast()
        switch toast.undoAction {
        case .reschedule(let taskID, let fromDay):
            rescheduleTask(id: taskID, to: fromDay)
        case .unskip(let routineID, let day):
            do {
                _ = try routineService.undoSkip(routineID: routineID, on: day)
                apply(.routine)
            } catch {
                errorMessage = "We couldn't undo that skip right now."
            }
        }
    }

    func deleteTask(id: UUID) {
        do {
            try taskService.deleteTask(id: id)
            apply(.task)
        } catch {
            errorMessage = "We couldn't remove that task right now."
        }
    }

    func bringUnfinishedTasksForward() {
        do {
            _ = try todayService.bringUnfinishedTasksForward(to: currentDay)
            apply(.task)
        } catch {
            errorMessage = "We couldn't move those tasks right now."
        }
    }

    func dismissBringForward() {
        do {
            try todayService.dismissBringForward(on: currentDay)
            apply(.setting(.gentleDay))
        } catch {
            errorMessage = "We couldn't dismiss that suggestion right now."
        }
    }

    func setGentleDay(_ enabled: Bool) {
        do {
            try todayService.setGentleDay(enabled, on: currentDay)
            apply(.setting(.gentleDay))
        } catch {
            errorMessage = "We couldn't update Gentle Day right now."
        }
    }

    func setEffortBudgetHintEnabled(_ enabled: Bool) {
        do {
            try taskService.setEffortBudgetHintEnabled(enabled)
            apply(.setting(.effortBudgetHint))
        } catch {
            errorMessage = "We couldn't update your setting right now."
        }
    }

    // MARK: - Phase 4: Reminders

    func setEnergyReminder(enabled: Bool, time: Date) {
        do {
            try reminderService.setEnergyReminder(enabled: enabled, time: time)
            apply(.setting(.energyReminder))
        } catch {
            errorMessage = "We couldn't update your reminder right now."
        }
    }

    func setShowDetailsInNotifications(_ showDetails: Bool) {
        do {
            try reminderService.setShowDetailsInNotifications(showDetails)
            apply(.setting(.notificationPrivacy))
        } catch {
            errorMessage = "We couldn't update notification privacy right now."
        }
    }

    // MARK: - Phase 4: Routines

    func createRoutine(
        title: String,
        priority: TaskPriority,
        effort: Int,
        weekdays: Set<RoutineWeekday>
    ) -> Bool {
        do {
            _ = try routineService.createRoutine(
                title: title,
                priority: priority,
                effort: effort,
                weekdays: weekdays
            )
            apply(.routine)
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that routine right now."
            return false
        }
    }

    func deleteRoutine(id: UUID) {
        do {
            try routineService.deleteRoutine(id: id)
            apply(.routine)
        } catch {
            errorMessage = "We couldn't remove that routine right now."
        }
    }

    func skipRoutineInstance(taskID: UUID) {
        do {
            let routineID = taskSnapshot(id: taskID)?.routineID
            try routineService.skipInstance(taskID: taskID, on: currentDay)
            apply(.routine)
            if let routineID {
                showToast(message: "Skipped for today", undoAction: .unskip(routineID: routineID, on: currentDay))
            }
        } catch {
            errorMessage = "We couldn't skip that routine right now."
        }
    }

    // MARK: - Phase 5: System Integrations (Spotlight, Widgets, Deep Links)

    func setSpotlightEnabled(_ enabled: Bool) {
        do {
            if let settingsRepo = settingsRepository {
                try settingsRepo.update { $0.spotlightEnabled = enabled }
            }
            apply(.setting(.spotlight))
        } catch {
            errorMessage = "We couldn't update Spotlight search right now."
        }
    }

    func setWidgetRedactionEnabled(_ enabled: Bool) {
        do {
            if let settingsRepo = settingsRepository {
                try settingsRepo.update { $0.widgetRedaction = enabled }
            }
            apply(.setting(.widgetRedaction))
        } catch {
            errorMessage = "We couldn't update widget privacy right now."
        }
    }

    func handleOpenURL(_ url: URL) {
        if let link = SpotlightDeepLink.parse(url: url) {
            handleDeepLink(link)
        }
    }

    func handleSpotlightIdentifier(_ identifier: String) {
        if let link = SpotlightDeepLink.parse(identifier: identifier) {
            handleDeepLink(link)
        }
    }

    func handleDeepLink(_ link: SpotlightDeepLink) {
        pendingRoute = link
        switch link {
        case .task:
            selectedTab = .tasks
        case .checklist:
            selectedTab = .prepare
        case .energy:
            selectedTab = .today
        }
    }

    func consumeRouteBridgeIfNeeded() {
        if let route = DaywellRouteBridge.shared.consumePendingRoute() {
            handleDeepLink(route)
        }
    }

    func refreshOnForeground() {
        consumeRouteBridgeIfNeeded()
        apply(.foreground)
    }

    func clearPendingRoute() {
        pendingRoute = nil
    }

    func taskSnapshot(id: UUID) -> TaskItemSnapshot? {
        if let found = try? taskRepository?.fetch(id: id) {
            return found
        }
        let allVisible =
            taskSections.today.allTasks.map(\.task)
            + taskSections.upcoming.allTasks.map(\.task)
            + taskSections.someday.allTasks.map(\.task)
            + taskSections.done
        return allVisible.first { $0.id == id }
    }

    // MARK: - Phase 4: Helpers

    func saveHelperRequest(
        editingID: UUID?,
        title: String,
        category: HelperCategory,
        details: String?
    ) -> Bool {
        do {
            if let editingID {
                _ = try helperService.updateRequest(
                    id: editingID,
                    title: title,
                    category: category,
                    details: details
                )
            } else {
                _ = try helperService.createRequest(
                    title: title,
                    category: category,
                    details: details
                )
            }
            apply(.helper)
            return true
        } catch let error as DaywellValidationError {
            errorMessage = error.gentleMessage
            return false
        } catch {
            errorMessage = "We couldn't save that request right now."
            return false
        }
    }

    func toggleHelperRequestDone(id: UUID, isDone: Bool) {
        do {
            _ = try helperService.setDone(id: id, isDone: !isDone)
            apply(.helper)
        } catch {
            errorMessage = "We couldn't update that request right now."
        }
    }

    func deleteHelperRequest(id: UUID) {
        do {
            try helperService.deleteRequest(id: id)
            apply(.helper)
        } catch {
            errorMessage = "We couldn't remove that request right now."
        }
    }

    func formatHelperShareMessage(selectedIDs: Set<UUID>) -> String? {
        try? helperService.formatShareMessage(for: Array(selectedIDs))
    }

    func seedEarlierUnfinishedTaskForUITesting() {
        let yesterday = currentDay.adding(days: -1, calendar: calendar)
        _ = try? taskService.createTask(
            title: "Call pharmacy",
            notes: "Ask about refill pickup",
            priority: .essential,
            effort: 2,
            scheduledDay: yesterday
        )
        apply(.task)
    }

    // MARK: - Phase 6: Privacy, Backup, App Lock, Onboarding

    func setAppLockEnabled(_ enabled: Bool) {
        do {
            try settingsRepository?.update { $0.appLockEnabled = enabled }
            appLockManager.isAppLockEnabled = enabled
            isAppLockEnabled = enabled
        } catch {
            errorMessage = "We couldn't update App Lock setting right now."
        }
    }

    func completeOnboarding() {
        do {
            try settingsRepository?.update { $0.onboardingCompleted = true }
            onboardingCompleted = true
        } catch {
            errorMessage = "We couldn't complete onboarding right now."
        }
    }

    func exportEncryptedBackup(password: String) throws -> Data {
        guard let backupService else {
            throw DaywellBackupError.invalidFormat
        }
        return try backupService.exportEncrypted(password: password)
    }

    func exportEncryptedBackupAsync(password: String) async throws -> Data {
        guard let backupService else {
            throw DaywellBackupError.invalidFormat
        }
        return try await backupService.exportEncryptedAsync(password: password)
    }

    func importEncryptedBackup(data: Data, password: String, mode: ImportMode) throws {
        guard let backupService else {
            throw DaywellBackupError.invalidFormat
        }
        try backupService.importEncrypted(data: data, password: password, mode: mode)
        apply(.imported)
    }

    func importEncryptedBackupAsync(data: Data, password: String, mode: ImportMode) async throws {
        guard let backupService else {
            throw DaywellBackupError.invalidFormat
        }
        try await backupService.importEncryptedAsync(data: data, password: password, mode: mode)
        apply(.imported)
    }

    func resetAllData() throws {
        try dataResetService?.resetAllData()
        apply(.reset)
    }

    func authenticateAppLock() async -> Bool {
        do {
            _ = try await appLockManager.authenticate()
            return true
        } catch {
            return false
        }
    }
}
