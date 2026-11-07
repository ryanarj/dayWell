import DaywellCore
import SwiftUI

struct SettingsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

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
