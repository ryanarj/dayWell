import Charts
import DaywellCore
import SwiftUI

struct EnergySheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var selectedLevel: Int?
    @State private var noteText: String
    @State private var validationMessage: String?

    init(viewModel: DaywellAppViewModel) {
        self.viewModel = viewModel
        switch viewModel.todaySnapshot.energyCard {
        case .checkInPrompt:
            _selectedLevel = State(initialValue: 3)
            _noteText = State(initialValue: "")
        case .recorded(let level, _, _, _, let note):
            _selectedLevel = State(initialValue: level)
            _noteText = State(initialValue: note ?? "")
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    DWCard(
                        title: "How much room do you have today?",
                        subtitle: "A personal planning preference — you can change this anytime."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            EnergySelector(selectedLevel: $selectedLevel)

                            if let level = selectedLevel,
                               let descriptor = EnergyLevelCopy.descriptor(for: level)
                            {
                                EnergySun(
                                    level: descriptor.level,
                                    label: descriptor.label,
                                    supportiveLine: descriptor.supportiveLine
                                )
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("Optional note")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                TextField(
                                    "A short note for yourself (optional)",
                                    text: $noteText
                                )
                                .font(.dwBody)
                                .padding(DWSpacing.sm)
                                .background(
                                    Color.dwSurfaceMuted,
                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                )
                                .accessibilityLabel("Energy note field")
                            }

                            if let validationMessage {
                                Text(validationMessage)
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwClay)
                            }

                            DWButton("Save energy", systemImage: "checkmark", style: .primary) {
                                saveEnergy()
                            }
                        }
                    }

                    DWCard(
                        title: "Personal energy history",
                        subtitle: "Your past 14 days."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            Chart(viewModel.energyHistory) { item in
                                if let level = item.level {
                                    BarMark(
                                        x: .value("Day", item.day.formattedShortMonthDay()),
                                        y: .value("Level", level)
                                    )
                                    .foregroundStyle(Color.dwSunlight)
                                    .cornerRadius(4)
                                }
                            }
                            .chartYScale(domain: 0...5)
                            .frame(height: 140)
                            .accessibilityLabel("Energy chart for the past 14 days")

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                ForEach(viewModel.energyHistory.reversed()) { item in
                                    HStack {
                                        Text(item.day.relativeOrMediumLabel(relativeTo: viewModel.currentDay))
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwInkSoft)

                                        Spacer()

                                        if let level = item.level,
                                           let descriptor = EnergyLevelCopy.descriptor(for: level)
                                        {
                                            Text("\(level) / 5 · \(descriptor.label)")
                                                .font(.dwBody)
                                                .foregroundStyle(Color.dwInk)
                                        } else {
                                            Text("No entry")
                                                .font(.dwCaption)
                                                .foregroundStyle(Color.dwInkSoft)
                                        }
                                    }
                                    .padding(.vertical, DWSpacing.xxs)
                                }
                            }
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("My Energy")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func saveEnergy() {
        guard let level = selectedLevel else { return }
        do {
            _ = try DaywellValidator.normalizeAndValidateEnergyNote(noteText)
            viewModel.setEnergy(level: level, note: noteText)
            dismiss()
        } catch let error as DaywellValidationError {
            validationMessage = error.gentleMessage
        } catch {
            validationMessage = "We couldn't save your energy entry right now."
        }
    }
}
