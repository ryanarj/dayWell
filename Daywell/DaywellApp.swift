import DaywellCore
import SwiftData
import SwiftUI

@main
struct DaywellApp: App {
    @State private var appViewModel: DaywellAppViewModel?
    private let storeState: DaywellStoreOpenState

    init() {
        let args = ProcessInfo.processInfo.arguments
        let useInMemory = args.contains("--uitesting-in-memory") || args.contains("-DaywellInMemoryStore")
        let openedState = DaywellStore.openWithRecovery(inMemory: useInMemory)
        self.storeState = openedState

        if case .ready(let container) = openedState {
            let vm = DaywellAppViewModel(
                container: container,
                now: DaywellRootTabView.makeClock()
            )
            if args.contains("--uitesting-seed-earlier-task") {
                vm.seedEarlierUnfinishedTaskForUITesting()
            }
            _appViewModel = State(initialValue: vm)
        }
    }

    var body: some Scene {
        WindowGroup {
            switch storeState {
            case .ready(let container):
                if let appViewModel {
                    DaywellRootTabView(viewModel: appViewModel)
                        .modelContainer(container)
                }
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
