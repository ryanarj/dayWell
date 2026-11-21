import DaywellCore
import SwiftData
import SwiftUI

@main
struct DaywellApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var appViewModel: DaywellAppViewModel?
    @State private var storeState: DaywellStoreOpenState
    @State private var showingRecoveryResetAlert = false

    init() {
        #if canImport(UIKit)
        DWNavigationBarAppearance.configure()
        #endif
        let args = ProcessInfo.processInfo.arguments
        let useInMemory = args.contains("--uitesting-in-memory") || args.contains("-DaywellInMemoryStore")
        let openedState = DaywellStore.openWithRecovery(inMemory: useInMemory)
        _storeState = State(initialValue: openedState)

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
                vm.appLockManager.lockOnLaunchIfNeeded()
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
                            appViewModel.refreshOnForeground()
                            if appViewModel.appLockManager.sceneWillEnterForeground() {
                                Task {
                                    await appViewModel.authenticateAppLock()
                                }
                            }
                        }
                    }
                    .task {
                        let args = ProcessInfo.processInfo.arguments
                        if !args.contains("--uitesting-app-lock"),
                           appViewModel.onboardingCompleted,
                           appViewModel.appLockManager.isLocked {
                            _ = await appViewModel.authenticateAppLock()
                        }
                    }
                }
            case .recoveryRequired(let message):
                ZStack {
                    Color.dwCanvas.ignoresSafeArea()
                    VStack(spacing: DWSpacing.lg) {
                        EmptyState(
                            symbolName: "leaf",
                            title: "Your data is safe on this iPhone.",
                            message: message
                        )

                        Button(role: .destructive) {
                            showingRecoveryResetAlert = true
                        } label: {
                            Text("Reset and Start Fresh")
                                .font(.dwBody)
                                .foregroundStyle(Color.dwClay)
                        }
                        .padding(.top, DWSpacing.md)
                    }
                    .padding(DWSpacing.screenMargin)
                }
                .alert("Reset all data and start fresh?", isPresented: $showingRecoveryResetAlert) {
                    Button("Reset Everything", role: .destructive) {
                        do {
                            try DaywellStore.purgeStore()
                            let newState = DaywellStore.openWithRecovery(inMemory: false)
                            if case .ready(let container) = newState {
                                let vm = DaywellAppViewModel(
                                    container: container,
                                    now: DaywellRootTabView.makeClock()
                                )
                                appViewModel = vm
                                storeState = newState
                            } else {
                                storeState = newState
                            }
                        } catch {
                            storeState = .recoveryRequired(
                                message: "We couldn't reset the local database files right now. Please try restarting Daywell."
                            )
                        }
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This will remove any damaged local database files and let you start fresh.")
                }
            }
        }
    }
}
