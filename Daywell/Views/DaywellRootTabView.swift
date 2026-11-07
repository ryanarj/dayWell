import DaywellCore
import SwiftUI

struct DaywellRootTabView: View {
    let viewModel: DaywellAppViewModel
    @State private var selectedTab: DWAppTab = .today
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
                                    ToolbarItemGroup(placement: .topBarTrailing) {
                                        Button {
                                            showingSettings = true
                                        } label: {
                                            Label("Settings", systemImage: "gearshape")
                                        }
                                        .accessibilityLabel("Open Settings")

                                        #if DEBUG
                                        Button {
                                            showingDesignGallery = true
                                        } label: {
                                            Label("Open Design Gallery", systemImage: "paintpalette")
                                        }
                                        .accessibilityLabel("Open Design Gallery")
                                        #endif
                                    }
                                }
                            }
                    }
                }
                .accessibilityLabel(tab.accessibilityLabel)
            }
        }
        .tint(Color.dwSageDeep)
        .sheet(isPresented: $showingSettings) {
            SettingsSheetView(viewModel: viewModel)
        }
        #if DEBUG
        .sheet(isPresented: $showingDesignGallery) {
            DesignGalleryView()
        }
        #endif
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            viewModel.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            viewModel.refresh()
        }
    }

    @ViewBuilder
    private func tabContent(for tab: DWAppTab) -> some View {
        switch tab {
        case .today:
            TodayView(viewModel: viewModel)
        case .tasks:
            TasksView(viewModel: viewModel)
        case .prepare, .reflect:
            ZStack {
                Color.dwCanvas.ignoresSafeArea()
                EmptyState(
                    symbolName: tab.systemImage,
                    title: tab.emptyTitle,
                    message: tab.emptyMessage
                )
                .padding(DWSpacing.screenMargin)
            }
        }
    }
}

#Preview {
    if let container = try? DaywellStore.make(inMemory: true) {
        DaywellRootTabView(viewModel: DaywellAppViewModel(container: container))
    }
}
