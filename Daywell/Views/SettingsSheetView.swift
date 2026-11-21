import DaywellCore
import SwiftUI

struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel
    var reflectViewModel: ReflectViewModel? = nil

    @State private var reminderTime: Date
    @State private var showingExportSheet = false
    @State private var showingImportSheet = false
    @State private var showingFirstDeleteConfirm = false
    @State private var showingSecondDeleteConfirm = false
    @State private var showingOnboardingReview = false

    init(
        viewModel: DaywellAppViewModel,
        reflectViewModel: ReflectViewModel? = nil
    ) {
        self.viewModel = viewModel
        self.reflectViewModel = reflectViewModel
        let defaultTime =
            Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
        _reminderTime = State(
            initialValue: viewModel.reminderSettings.energyReminderTime ?? defaultTime
        )
    }

    private var notificationPreviewText: String {
        viewModel.reminderSettings.showDetailsInNotifications
            ? ReminderService.detailedEnergyNotificationBody
            : ReminderService.genericNotificationBody
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    if let errorMessage = viewModel.errorMessage {
                        GentleBanner(
                            title: errorMessage,
                            dismissTitle: "Dismiss",
                            onDismiss: {
                                viewModel.errorMessage = nil
                            }
                        )
                    }

                    DWCard(
                        title: "Your day preferences",
                        subtitle: "Everything stays privately on this iPhone."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.todaySnapshot.isGentleDayActive },
                                    set: { viewModel.setGentleDay($0) }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("Gentle Day mode")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("Hides Optional and Can-wait tasks for today only. Resets at midnight.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("Gentle Day mode setting")

                            Divider()

                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.isEffortBudgetHintEnabled },
                                    set: { viewModel.setEffortBudgetHintEnabled($0) }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("Effort budget hint")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("Shows a gentle note comparing planned effort with today's energy.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("Effort budget hint setting")
                        }
                    }

                    DWCard(
                        title: "Gentle reminders",
                        subtitle: "Local notifications on this iPhone, off by default."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.reminderSettings.isEnergyReminderEnabled },
                                    set: { enabled in
                                        viewModel.setEnergyReminder(
                                            enabled: enabled,
                                            time: reminderTime
                                        )
                                    }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("Energy check-in reminder")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("A daily local reminder at a time you choose.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("Energy check-in reminder toggle")

                            if viewModel.reminderSettings.isEnergyReminderEnabled {
                                DatePicker(
                                    "Reminder time",
                                    selection: Binding(
                                        get: { reminderTime },
                                        set: { newTime in
                                            reminderTime = newTime
                                            viewModel.setEnergyReminder(
                                                enabled: true,
                                                time: newTime
                                            )
                                        }
                                    ),
                                    displayedComponents: .hourAndMinute
                                )
                                .font(.dwBody)
                                .foregroundStyle(Color.dwInk)
                                .accessibilityLabel("Energy reminder time picker")

                                Text("Notification preview: \(notificationPreviewText)")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)
                            }

                            Divider()

                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.reminderSettings.showDetailsInNotifications },
                                    set: { viewModel.setShowDetailsInNotifications($0) }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("Show details in notifications")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("Off by default: notifications say \"A gentle reminder from Daywell.\" Turn on to include task titles.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("Show details in notifications toggle")
                        }
                    }

                    if let reflectViewModel {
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

                    DWCard(
                        title: "Spotlight & Widgets",
                        subtitle: "On-device search and Lock Screen widgets."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.isSpotlightEnabled },
                                    set: { viewModel.setSpotlightEnabled($0) }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("On-device Spotlight search")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("Search tasks and checklists from Spotlight. Turning this off removes them from the search index.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("On-device Spotlight search toggle")

                            Divider()

                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.isWidgetRedactionEnabled },
                                    set: { viewModel.setWidgetRedactionEnabled($0) }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("Hide details when locked")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("Redacts task titles and details on Lock Screen widgets when your iPhone is locked.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("Hide details when locked toggle")
                        }
                    }

                    // DW-PRIV-004 & DW-PRIV-005 Privacy & Backup
                    DWCard(
                        title: "Privacy & Backup",
                        subtitle: "Your data stays on this iPhone. No cloud accounts, ever."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            Toggle(
                                isOn: Binding(
                                    get: { viewModel.isAppLockEnabled },
                                    set: { viewModel.setAppLockEnabled($0) }
                                )
                            ) {
                                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                    Text("App lock")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInk)
                                    Text("Require Face ID, Touch ID, or passcode when returning after 1 minute in the background.")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }
                            .tint(Color.dwSageDeep)
                            .accessibilityLabel("App lock toggle")

                            Divider()

                            Button {
                                showingExportSheet = true
                            } label: {
                                HStack {
                                    Image(systemName: "square.and.arrow.up")
                                    Text("Export encrypted backup")
                                        .font(.dwBody)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                                .foregroundStyle(Color.dwInk)
                            }
                            .accessibilityLabel("Export encrypted backup button")

                            Divider()

                            Button {
                                showingImportSheet = true
                            } label: {
                                HStack {
                                    Image(systemName: "square.and.arrow.down")
                                    Text("Import encrypted backup")
                                        .font(.dwBody)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                                .foregroundStyle(Color.dwInk)
                            }
                            .accessibilityLabel("Import encrypted backup button")
                        }
                    }

                    // DW-UX-001 About Daywell
                    DWCard(
                        title: "About Daywell",
                        subtitle: "Designed for gentle, steady days."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            Button {
                                showingOnboardingReview = true
                            } label: {
                                HStack {
                                    Image(systemName: "info.circle")
                                    Text("View onboarding guide")
                                        .font(.dwBody)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                                .foregroundStyle(Color.dwInk)
                            }
                            .accessibilityLabel("View onboarding guide button")

                            Divider()

                            VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                Text("Privacy guarantee")
                                    .font(.dwHeadline)
                                    .foregroundStyle(Color.dwInk)
                                Text("No third-party trackers, no advertising, and zero network calls. Everything is encrypted on device using Apple Data Protection.")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)
                            }
                        }
                    }

                    // DW-PRIV-006 Delete All Data
                    DWCard(
                        title: "Reset",
                        subtitle: "Permanently erase Daywell data from this iPhone."
                    ) {
                        Button(role: .destructive) {
                            showingFirstDeleteConfirm = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Delete all my data")
                                    .font(.dwBody)
                                Spacer()
                            }
                            .foregroundStyle(Color.dwClay)
                        }
                        .accessibilityLabel("Delete all my data button")
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Settings")
            .sheet(isPresented: $showingExportSheet) {
                BackupExportSheetView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingImportSheet) {
                BackupImportSheetView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingOnboardingReview) {
                OnboardingView(isReviewMode: true)
            }
            .alert("Delete all my data?", isPresented: $showingFirstDeleteConfirm) {
                Button("Delete all data", role: .destructive) {
                    showingSecondDeleteConfirm = true
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will remove all tasks, reflections, routines, and checklists from this iPhone.")
            }
            .alert("Are you completely sure?", isPresented: $showingSecondDeleteConfirm) {
                Button("Permanently delete everything", role: .destructive) {
                    do {
                        try viewModel.resetAllData()
                        dismiss()
                    } catch {
                        viewModel.errorMessage = "We couldn't erase your data just now. Please try again."
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This action cannot be undone. All Daywell data will be permanently cleared and onboarding will be reset.")
            }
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
