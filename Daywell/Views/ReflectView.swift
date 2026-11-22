import DaywellCore
import SwiftUI

struct ReflectView: View {
    @Bindable var viewModel: ReflectViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DWSpacing.xl) {
                EmptyState(
                    symbolName: DWAppTab.reflect.systemImage,
                    title: DWAppTab.reflect.emptyTitle,
                    message: DWAppTab.reflect.emptyMessage
                )

                promptsCard

                calendarCard

                if let selectedReflection = viewModel.selectedReflection {
                    selectedDayEntryCard(reflection: selectedReflection)
                }
            }
            .padding(DWSpacing.screenMargin)
        }
        .background(Color.dwCanvas.ignoresSafeArea())
        .navigationTitle(DWAppTab.reflect.title)
        .onAppear {
            viewModel.reloadIfNeeded()
        }
    }

    private var promptsCard: some View {
        DWCard(
            title: viewModel.selectedDay == viewModel.today
                ? "Today's reflection"
                : "Reflection for \(viewModel.selectedDay.relativeOrMediumLabel(relativeTo: viewModel.today))",
            subtitle: "Answer any prompt that feels helpful today."
        ) {
            VStack(alignment: .leading, spacing: DWSpacing.md) {
                promptField(
                    label: "What went well?",
                    accessibilityLabel: "What went well prompt field",
                    text: $viewModel.wentWellDraft
                )

                promptField(
                    label: "What was difficult?",
                    accessibilityLabel: "What was difficult prompt field",
                    text: $viewModel.wasDifficultDraft
                )

                promptField(
                    label: "What would make tomorrow easier?",
                    accessibilityLabel: "What would make tomorrow easier prompt field",
                    text: $viewModel.tomorrowNoteDraft
                )

                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)
                }

                if viewModel.savedConfirmationVisible {
                    Text("Saved quietly on this iPhone.")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwSageDeep)
                }

                DWButton("Save reflection", style: .primary) {
                    _ = viewModel.saveReflection()
                }
                .disabled(!viewModel.canSaveCurrentDraft)
                .accessibilityLabel("Save reflection")
            }
        }
    }

    private func promptField(
        label: String,
        accessibilityLabel: String,
        text: Binding<String>
    ) -> some View {
        VStack(alignment: .leading, spacing: DWSpacing.xs) {
            Text(label)
                .font(.dwHeadline)
                .foregroundStyle(Color.dwInk)

            TextField("Optional note", text: text)
                .font(.dwBody)
                .padding(DWSpacing.sm)
                .background(
                    Color.dwSurfaceMuted,
                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                )
                .accessibilityLabel(accessibilityLabel)
        }
    }

    private var calendarCard: some View {
        DWCard(
            title: "Past reflections",
            subtitle: "Tap a day to read or edit its note."
        ) {
            let columns = Array(repeating: GridItem(.flexible(), spacing: DWSpacing.xs), count: 7)
            LazyVGrid(columns: columns, spacing: DWSpacing.xs) {
                ForEach(viewModel.calendarDays) { dayItem in
                    let isSelected = dayItem.day == viewModel.selectedDay
                    Button {
                        viewModel.selectDay(dayItem.day)
                    } label: {
                        VStack(spacing: DWSpacing.xxs) {
                            Text("\(dayItem.day.day)")
                                .font(.dwCaption)
                                .foregroundStyle(isSelected ? Color.dwCanvas : Color.dwInk)
                            Circle()
                                .fill(dayItem.hasReflection ? Color.dwLavender : Color.clear)
                                .frame(width: 6, height: 6)
                        }
                        .frame(minWidth: 36, minHeight: 44)
                        .background(
                            isSelected ? Color.dwSageDeep : Color.dwSurfaceMuted,
                            in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        dayItem.hasReflection
                            ? "\(dayItem.day.relativeOrMediumLabel(relativeTo: viewModel.today)), has reflection"
                            : "\(dayItem.day.relativeOrMediumLabel(relativeTo: viewModel.today)), no reflection"
                    )
                }
            }
        }
    }

    private func selectedDayEntryCard(reflection: ReflectionSnapshot) -> some View {
        DWCard(
            title: "Saved entry",
            subtitle: reflection.day.relativeOrMediumLabel(relativeTo: viewModel.today)
        ) {
            VStack(alignment: .leading, spacing: DWSpacing.sm) {
                if let wentWell = reflection.wentWell {
                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text("What went well?")
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                        Text(wentWell)
                            .font(.dwBody)
                            .foregroundStyle(Color.dwInk)
                    }
                }
                if let wasDifficult = reflection.wasDifficult {
                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text("What was difficult?")
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                        Text(wasDifficult)
                            .font(.dwBody)
                            .foregroundStyle(Color.dwInk)
                    }
                }
                if let tomorrowNote = reflection.tomorrowNote {
                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text("What would make tomorrow easier?")
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                        Text(tomorrowNote)
                            .font(.dwBody)
                            .foregroundStyle(Color.dwInk)
                    }
                }
            }
            .frame(maxWidth: 420, alignment: .leading)
        }
    }
}
