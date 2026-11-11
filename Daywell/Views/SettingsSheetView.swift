import DaywellCore
import SwiftUI

struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel
    var reflectViewModel: ReflectViewModel? = nil

    @State private var reminderTime: Date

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
