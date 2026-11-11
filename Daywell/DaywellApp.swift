import DaywellCore
import SwiftData
import SwiftUI

@main
struct DaywellApp: App {
    @Environment(\.scenePhase) private var scenePhase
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
            if (args.contains("--uitesting-in-memory") || args.contains("-DaywellInMemoryStore"))
                && !args.contains("--uitesting-show-onboarding") {
                vm.completeOnboarding()
            }
            if args.contains("--uitesting-app-lock") {
                vm.setAppLockEnabled(true)
            }
            _appViewModel = State(initialValue: vm)
        }
    }

    var body: some Scene {
        WindowGroup {
            switch storeState {
            case .ready(let container):
                if let appViewModel {
                    ZStack {
                        DaywellRootTabView(viewModel: appViewModel)
                            .modelContainer(container)

                        if !appViewModel.onboardingCompleted {
                            OnboardingView(onComplete: {
                                appViewModel.completeOnboarding()
                            })
                            .transition(.opacity)
                        } else if appViewModel.appLockManager.isLocked {
                            AppLockCoverView(onUnlockRequested: {
                                Task {
                                    await appViewModel.authenticateAppLock()
                                }
                            })
                            .transition(.opacity)
                        }

                        if scenePhase == .inactive {
                            PrivacyCoverView()
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.2), value: appViewModel.onboardingCompleted)
                    .animation(.easeInOut(duration: 0.2), value: appViewModel.appLockManager.isLocked)
                    .animation(.easeInOut(duration: 0.2), value: scenePhase)
                    .onChange(of: scenePhase) { _, newPhase in
                        if newPhase == .background {
                            appViewModel.appLockManager.sceneDidEnterBackground()
                        } else if newPhase == .active {
                            if appViewModel.appLockManager.sceneWillEnterForeground() {
                                Task {
                                    await appViewModel.authenticateAppLock()
                                }
                            }
                        }
                    }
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
