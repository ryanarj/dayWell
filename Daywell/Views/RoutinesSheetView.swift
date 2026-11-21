import DaywellCore
import SwiftUI

struct RoutinesSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var showingCreateForm = false
    @State private var title = ""
    @State private var priority: TaskPriority = .optional
    @State private var effort: Int = 2
    @State private var selectedWeekdays: Set<RoutineWeekday> = RoutineWeekday.everyDay
    @State private var routinePendingRemoval: RoutineSnapshot?

    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !selectedWeekdays.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    if showingCreateForm {
                        createRoutineCard
                    }

                    if viewModel.routines.isEmpty && !showingCreateForm {
                        EmptyState(
                            symbolName: "repeat",
                            title: "Gentle routines, without streaks.",
                            message: "Repeat everyday tasks on the days you choose, and skip any day without penalty.",
                            actionTitle: "Add a routine",
                            action: {
                                showingCreateForm = true
                            }
                        )
                    } else if !viewModel.routines.isEmpty {
                        DWCard(
                            title: "Your routines",
                            subtitle: "Skip any day on Today or Tasks without penalty."
                        ) {
                            VStack(alignment: .leading, spacing: DWSpacing.md) {
                                ForEach(viewModel.routines) { routine in
                                    HStack(alignment: .top, spacing: DWSpacing.sm) {
                                        VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                            Text(routine.title)
                                                .font(.dwHeadline)
                                                .foregroundStyle(Color.dwInk)

                                            Text(routine.recurrenceSummary)
                                                .font(.dwCaption)
                                                .foregroundStyle(Color.dwInkSoft)

                                            HStack(spacing: DWSpacing.sm) {
                                                PriorityBadge(priority: routine.priority.designStyle)
                                                EffortDots(effort: routine.effort)
                                            }
                                        }
                                        Spacer()
                                        Button(role: .destructive) {
                                            routinePendingRemoval = routine
                                        } label: {
                                            Text("Remove")
                                                .font(.dwCaption)
                                                .foregroundStyle(Color.dwClay)
                                                .padding(.vertical, DWSpacing.xxs)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Remove routine \(routine.title)")
                                    }

                                    if routine.id != viewModel.routines.last?.id {
                                        Divider().overlay(Color.dwHairline)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Routines")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingCreateForm = true
                    } label: {
                        Label("Add routine", systemImage: "plus")
                    }
                    .accessibilityLabel("Add routine")
                }
            }
            .alert(
                RoutineService.deleteConfirmationMessage,
                isPresented: Binding(
                    get: { routinePendingRemoval != nil },
                    set: { if !$0 { routinePendingRemoval = nil } }
                )
            ) {
                Button("Remove", role: .destructive) {
                    if let routine = routinePendingRemoval {
                        viewModel.deleteRoutine(id: routine.id)
                    }
                    routinePendingRemoval = nil
                }
                .accessibilityLabel("Confirm remove routine")

                Button("Keep", role: .cancel) {
                    routinePendingRemoval = nil
                }
            }
        }
    }

    private var createRoutineCard: some View {
        DWCard(title: "New routine", subtitle: "Repeats automatically on matching days.") {
            VStack(alignment: .leading, spacing: DWSpacing.md) {
                VStack(alignment: .leading, spacing: DWSpacing.xs) {
                    Text("Title")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)

                    TextField("What repeats regularly?", text: $title)
                        .font(.dwBody)
                        .padding(DWSpacing.sm)
                        .background(
                            Color.dwSurfaceMuted,
                            in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                        )
                        .accessibilityLabel("Routine title field")
                }

                VStack(alignment: .leading, spacing: DWSpacing.xs) {
                    Text("Priority")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)

                    HStack(spacing: DWSpacing.xs) {
                        ForEach(TaskPriority.allCases, id: \.self) { option in
                            let selected = priority == option
                            Button {
                                priority = option
                            } label: {
                                Text(option.displayTitle)
                                    .font(.dwCaption)
                                    .fontWeight(selected ? .semibold : .regular)
                                    .foregroundStyle(Color.dwInk)
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(
                                        selected ? Color.dwSage.opacity(0.25) : Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Routine priority \(option.displayTitle)")
                        }
                    }
                }

                VStack(alignment: .leading, spacing: DWSpacing.xs) {
                    HStack {
                        Text("Effort (1–5)")
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                        Spacer()
                        EffortDots(effort: effort)
                    }

                    HStack(spacing: DWSpacing.xs) {
                        ForEach(1...5, id: \.self) { level in
                            let selected = effort == level
                            Button {
                                effort = level
                            } label: {
                                Text("\(level)")
                                    .font(.dwHeadline)
                                    .foregroundStyle(Color.dwInk)
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(
                                        selected ? Color.dwSage.opacity(0.25) : Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Routine effort \(level)")
                        }
                    }
                }

                VStack(alignment: .leading, spacing: DWSpacing.xs) {
                    Text("Days of the week")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)

                    HStack(spacing: DWSpacing.xs) {
                        Button("Every day") {
                            selectedWeekdays = RoutineWeekday.everyDay
                        }
                        .font(.dwCaption)
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.dwSageDeep)

                        Text("·")
                            .foregroundStyle(Color.dwInkSoft)

                        Button("Weekdays") {
                            selectedWeekdays = RoutineWeekday.weekdays
                        }
                        .font(.dwCaption)
                        .buttonStyle(.plain)
                        .foregroundStyle(Color.dwSageDeep)
                    }

                    HStack(spacing: DWSpacing.xxs) {
                        ForEach(RoutineWeekday.allCases) { day in
                            let selected = selectedWeekdays.contains(day)
                            Button {
                                if selected {
                                    selectedWeekdays.remove(day)
                                } else {
                                    selectedWeekdays.insert(day)
                                }
                            } label: {
                                Text(day.shortLabel)
                                    .font(.dwCaption)
                                    .fontWeight(selected ? .semibold : .regular)
                                    .foregroundStyle(selected ? Color.dwSurface : Color.dwInk)
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(
                                        selected ? Color.dwSageDeep : Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Weekday \(day.shortLabel)")
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                }

                HStack(spacing: DWSpacing.sm) {
                    DWButton("Cancel", style: .secondary) {
                        showingCreateForm = false
                        title = ""
                    }

                    Button {
                        if viewModel.createRoutine(
                            title: title,
                            priority: priority,
                            effort: effort,
                            weekdays: selectedWeekdays
                        ) {
                            title = ""
                            showingCreateForm = false
                        }
                    } label: {
                        Text("Save routine")
                            .font(.dwHeadline)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(Color.dwSurface)
                            .background(
                                isFormValid ? Color.dwSageDeep : Color.dwInkSoft.opacity(0.4),
                                in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!isFormValid)
                    .accessibilityLabel("Save routine")
                }
            }
        }
    }
}
