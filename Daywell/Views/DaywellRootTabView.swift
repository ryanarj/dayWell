import DaywellCore
import SwiftData
import SwiftUI

struct DaywellRootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab: DWAppTab = .today
    @State private var prepareViewModel: PrepareViewModel?
    @State private var reflectViewModel: ReflectViewModel?
    @State private var showingSettings = false
    #if DEBUG
    @State private var showingDesignGallery = false
    #endif

    var body: some View {
        TabView(selection: $selectedTab) {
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
            prepareViewModel?.reload()
            reflectViewModel?.reload()
        }
        .onChange(of: selectedTab) { _, _ in
            prepareViewModel?.reload()
            reflectViewModel?.reload()
        }
        .sheet(isPresented: $showingSettings) {
            if let reflectViewModel {
                Phase3SettingsSheet(reflectViewModel: reflectViewModel)
            }
        }
        #if DEBUG
        .sheet(isPresented: $showingDesignGallery) {
            DesignGalleryView()
        }
        #endif
    }

    @ViewBuilder
    private func tabContent(for tab: DWAppTab) -> some View {
        switch tab {
        case .today:
            todayTabContent
        case .tasks:
            ZStack {
                Color.dwCanvas.ignoresSafeArea()
                EmptyState(
                    symbolName: tab.systemImage,
                    title: tab.emptyTitle,
                    message: tab.emptyMessage
                )
                .padding(DWSpacing.screenMargin)
            }
        case .prepare:
            if let prepareViewModel {
                PrepareView(viewModel: prepareViewModel)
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

    private var todayTabContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DWSpacing.xl) {
                if let reflectViewModel, reflectViewModel.shouldShowEveningPrompt {
                    GentleBanner(
                        symbolName: DWAppTab.reflect.systemImage,
                        title: "A moment to reflect?",
                        message: "Whenever you're ready, jot down a quiet note about today.",
                        actionTitle: "Reflect",
                        onAction: {
                            selectedTab = .reflect
                        },
                        onDismiss: {
                            reflectViewModel.dismissEveningPrompt()
                        }
                    )
                }

                if let prepareViewModel, !prepareViewModel.todayChecklists.isEmpty {
                    DWCard(
                        title: "Linked checklists for today",
                        subtitle: "Lists attached to today or today's tasks."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.sm) {
                            ForEach(prepareViewModel.todayChecklists) { checklist in
                                NavigationLink {
                                    ChecklistDetailView(
                                        checklistID: checklist.id,
                                        viewModel: prepareViewModel
                                    )
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                            Text(checklist.title)
                                                .font(.dwHeadline)
                                                .foregroundStyle(Color.dwInk)
                                            let checked = checklist.activeRun?.checkedItemIDs.count ?? 0
                                            Text("\(checked) of \(checklist.items.count) checked")
                                                .font(.dwCaption)
                                                .foregroundStyle(Color.dwInkSoft)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwInkSoft)
                                    }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Open linked checklist \(checklist.title)")
                            }
                        }
                    }
                }

                EmptyState(
                    symbolName: DWAppTab.today.systemImage,
                    title: DWAppTab.today.emptyTitle,
                    message: DWAppTab.today.emptyMessage
                )
            }
            .padding(DWSpacing.screenMargin)
        }
        .background(Color.dwCanvas.ignoresSafeArea())
    }

    private func ensureViewModelsInitialized() {
        guard prepareViewModel == nil || reflectViewModel == nil else { return }
        let clock = Self.makeClock()
        let checklistRepo = SwiftDataChecklistRepository(context: modelContext)
        let checklistService = ChecklistService(
            repository: checklistRepo,
            calendar: .current,
            now: clock
        )
        prepareViewModel = PrepareViewModel(
            service: checklistService,
            calendar: .current,
            now: clock
        )

        let reflectionRepo = SwiftDataReflectionRepository(context: modelContext)
        let reflectionService = ReflectionService(
            repository: reflectionRepo,
            calendar: .current,
            now: clock
        )
        reflectViewModel = ReflectViewModel(
            service: reflectionService,
            calendar: .current,
            now: clock
        )
    }

    private static func makeClock() -> () -> Date {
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

private struct Phase3SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var reflectViewModel: ReflectViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.md) {
                    DWCard(
                        title: "Reflect",
                        subtitle: "Gentle evening suggestion on Today after 5:00 PM."
                    ) {
                        Toggle(
                            "Evening reflection prompt",
                            isOn: Binding(
                                get: { reflectViewModel.isEveningPromptEnabled },
                                set: { reflectViewModel.setEveningPromptEnabled($0) }
                            )
                        )
                        .font(.dwBody)
                        .foregroundStyle(Color.dwInk)
                        .tint(Color.dwSageDeep)
                        .accessibilityLabel("Evening reflection prompt toggle")
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    DaywellRootTabView()
}
