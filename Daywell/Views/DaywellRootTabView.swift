import DaywellCore
import SwiftData
import SwiftUI
#if canImport(CoreSpotlight)
import CoreSpotlight
#endif

struct DaywellRootTabView: View {
    @Bindable var viewModel: DaywellAppViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var prepareViewModel: PrepareViewModel?
    @State private var reflectViewModel: ReflectViewModel?
    @State private var showingSettings = false
    #if DEBUG
    @State private var showingDesignGallery = false
    #endif

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            ForEach(DWAppTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.systemImage, value: tab) {
                    NavigationStack {
                        tabContent(for: tab)
                            .navigationTitle(tab.title)
                            .toolbar {
                                if tab == .today {
                                    ToolbarItem(placement: .topBarLeading) {
                                        Button {
                                            showingSettings = true
                                        } label: {
                                            Label("Settings", systemImage: "gearshape")
                                        }
                                        .accessibilityLabel("Settings")
                                    }
                                    #if DEBUG
                                    ToolbarItem(placement: .topBarTrailing) {
                                        Button {
                                            showingDesignGallery = true
                                        } label: {
                                            Label("Open Design Gallery", systemImage: "paintpalette")
                                        }
                                        .accessibilityLabel("Open Design Gallery")
                                    }
                                    #endif
                                }
                            }
                    }
                }
                .accessibilityLabel(tab.accessibilityLabel)
            }
        }
        .tint(Color.dwSageDeep)
        .onAppear {
            ensureViewModelsInitialized()
            reloadAllTabs()
        }
        .onChange(of: viewModel.selectedTab) { _, newTab in
            reloadTabIfNeeded(newTab)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                prepareViewModel?.reload()
                reflectViewModel?.reload()
                viewModel.markTabLoaded(.prepare)
                viewModel.markTabLoaded(.reflect)
            }
        }
        .onOpenURL { url in
            viewModel.handleOpenURL(url)
        }
        .onReceive(NotificationCenter.default.publisher(for: .daywellRouteEnqueued)) { _ in
            viewModel.consumeRouteBridgeIfNeeded()
        }
        #if canImport(CoreSpotlight)
        .onContinueUserActivity(CSSearchableItemActionType) { activity in
            if let identifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String {
                viewModel.handleSpotlightIdentifier(identifier)
            }
        }
        #endif
        .sheet(isPresented: $showingSettings) {
            SettingsSheetView(
                viewModel: viewModel,
                reflectViewModel: reflectViewModel
            )
        }
        #if DEBUG
        .sheet(isPresented: $showingDesignGallery) {
            DesignGalleryView()
        }
        #endif
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            reloadAllTabs()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            reloadAllTabs()
        }
    }

    private func reloadAllTabs() {
        viewModel.refresh()
        prepareViewModel?.reload()
        reflectViewModel?.reload()
        for tab in DWAppTab.allCases {
            viewModel.markTabLoaded(tab)
        }
    }

    private func reloadTabIfNeeded(_ tab: DWAppTab) {
        guard viewModel.consumeTabNeedsReload(tab) else { return }
        switch tab {
        case .today:
            viewModel.apply(.foreground)
            prepareViewModel?.reload()
            reflectViewModel?.reload()
        case .tasks:
            viewModel.apply(.foreground)
        case .prepare:
            prepareViewModel?.reload()
        case .reflect:
            reflectViewModel?.reload()
        }
    }

    @ViewBuilder
    private func tabContent(for tab: DWAppTab) -> some View {
        switch tab {
        case .today:
            TodayView(
                viewModel: viewModel,
                prepareViewModel: prepareViewModel,
                reflectViewModel: reflectViewModel,
                onSelectReflectTab: {
                    viewModel.selectedTab = .reflect
                }
            )
        case .tasks:
            TasksView(viewModel: viewModel)
        case .prepare:
            if let prepareViewModel {
                PrepareView(
                    viewModel: prepareViewModel,
                    appViewModel: viewModel
                )
            } else {
                Color.dwCanvas.ignoresSafeArea()
            }
        case .reflect:
            if let reflectViewModel {
                ReflectView(viewModel: reflectViewModel)
            } else {
                Color.dwCanvas.ignoresSafeArea()
            }
        }
    }

    private func ensureViewModelsInitialized() {
        guard prepareViewModel == nil || reflectViewModel == nil else { return }
        let clock = Self.makeClock()
        let checklistRepo = SwiftDataChecklistRepository(context: modelContext)
        let checklistService = ChecklistService(
            repository: checklistRepo,
            spotlightService: SpotlightIndexingService(),
            calendar: .current,
            now: clock
        )
        let prepared = PrepareViewModel(
            service: checklistService,
            calendar: .current,
            now: clock
        )
        prepared.onMutation = { [weak viewModel] in
            viewModel?.notifyExternalMutation(.checklist)
        }
        prepareViewModel = prepared

        let reflectionRepo = SwiftDataReflectionRepository(context: modelContext)
        let reflectionService = ReflectionService(
            repository: reflectionRepo,
            calendar: .current,
            now: clock
        )
        let reflected = ReflectViewModel(
            service: reflectionService,
            calendar: .current,
            now: clock
        )
        reflected.onMutation = { [weak viewModel] in
            viewModel?.notifyExternalMutation(.reflection)
        }
        reflectViewModel = reflected
    }

    static func makeClock() -> () -> Date {
        let args = ProcessInfo.processInfo.arguments
        if let index = args.firstIndex(of: "-DaywellTestHour"),
           index + 1 < args.count,
           let forcedHour = Int(args[index + 1]) {
            return {
                let calendar = Calendar.current
                var comps = calendar.dateComponents([.year, .month, .day], from: Date())
                comps.hour = forcedHour
                comps.minute = 0
                comps.second = 0
                return calendar.date(from: comps) ?? Date()
            }
        }
        return { Date() }
    }
}

#Preview {
    if let container = try? DaywellStore.make(inMemory: true) {
        DaywellRootTabView(viewModel: DaywellAppViewModel(container: container))
    }
}
