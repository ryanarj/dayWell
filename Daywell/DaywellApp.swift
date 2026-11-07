import DaywellCore
import SwiftData
import SwiftUI

@main
struct DaywellApp: App {
    private let storeState: DaywellStoreOpenState

    init() {
        let useInMemory = ProcessInfo.processInfo.arguments.contains("-DaywellInMemoryStore")
        self.storeState = DaywellStore.openWithRecovery(inMemory: useInMemory)
    }

    var body: some Scene {
        WindowGroup {
            switch storeState {
            case .ready(let container):
                DaywellRootTabView()
                    .modelContainer(container)
            case .recoveryRequired(let message):
                ZStack {
                    Color.dwCanvas.ignoresSafeArea()
                    EmptyState(
                        symbolName: "leaf",
                        title: "Your data is safe on this iPhone.",
                        message: message
                    )
                    .padding(DWSpacing.screenMargin)
                }
            }
        }
    }
}
