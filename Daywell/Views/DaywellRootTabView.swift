import DaywellCore
import SwiftUI

struct DaywellRootTabView: View {
    @State private var selectedTab: DWAppTab = .today
    #if DEBUG
    @State private var showingDesignGallery = false
    #endif

    var body: some View {
        TabView(selection: $selectedTab) {
            ForEach(DWAppTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.systemImage, value: tab) {
                    NavigationStack {
                        ZStack {
                            Color.dwCanvas.ignoresSafeArea()
                            EmptyState(
                                symbolName: tab.systemImage,
                                title: tab.emptyTitle,
                                message: tab.emptyMessage
                            )
                            .padding(DWSpacing.screenMargin)
                        }
                        .navigationTitle(tab.title)
                        #if DEBUG
                        .toolbar {
                            if tab == .today {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button {
                                        showingDesignGallery = true
                                    } label: {
                                        Label("Open Design Gallery", systemImage: "paintpalette")
                                    }
                                    .accessibilityLabel("Open Design Gallery")
                                }
                            }
                        }
                        #endif
                    }
                }
                .accessibilityLabel(tab.accessibilityLabel)
            }
        }
        .tint(Color.dwSageDeep)
        #if DEBUG
        .sheet(isPresented: $showingDesignGallery) {
            DesignGalleryView()
        }
        #endif
    }
}

#Preview {
    DaywellRootTabView()
}
