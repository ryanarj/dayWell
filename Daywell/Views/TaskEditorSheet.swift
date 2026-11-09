import DaywellCore
import SwiftUI

enum TaskDateChoice: String, CaseIterable, Identifiable {
    case today = "Today"
    case tomorrow = "Tomorrow"
    case someday = "Someday"
    case custom = "Pick a date"

    var id: String { rawValue }
}

struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel
    let existingTask: TaskItemSnapshot?

    @State private var title: String
    @State private var notes: String
    @State private var priority: TaskPriority
    @State private var effort: Int
    @State private var dateChoice: TaskDateChoice
    @State private var customDate: Date
    @State private var isReminderEnabled: Bool
    @State private var reminderDate: Date
    @State private var showingRemoveConfirmation = false

    init(viewModel: DaywellAppViewModel, existingTask: TaskItemSnapshot? = nil) {
        self.viewModel = viewModel
        self.existingTask = existingTask

        let today = viewModel.currentDay
        let tomorrow = today.adding(days: 1)
        let defaultReminder =
            Calendar.current.date(bySettingHour: 14, minute: 0, second: 0, of: today.startDate())
            ?? today.startDate()

        if let existingTask {
            _title = State(initialValue: existingTask.title)
            _notes = State(initialValue: existingTask.notes ?? "")
            _priority = State(initialValue: existingTask.priority)
            _effort = State(initialValue: existingTask.effort)
            _isReminderEnabled = State(initialValue: existingTask.reminderAt != nil)
            _reminderDate = State(initialValue: existingTask.reminderAt ?? defaultReminder)

            if let scheduled = existingTask.scheduledDay {
                if scheduled == today {
                    _dateChoice = State(initialValue: .today)
                    _customDate = State(initialValue: scheduled.startDate())
                } else if scheduled == tomorrow {
                    _dateChoice = State(initialValue: .tomorrow)
                    _customDate = State(initialValue: scheduled.startDate())
                } else {
                    _dateChoice = State(initialValue: .custom)
                    _customDate = State(initialValue: scheduled.startDate())
                }
            } else {
                _dateChoice = State(initialValue: .someday)
                _customDate = State(initialValue: today.startDate())
            }
        } else {
            _title = State(initialValue: "")
            _notes = State(initialValue: "")
            _priority = State(initialValue: .optional)
            _effort = State(initialValue: 2)
            _dateChoice = State(initialValue: .today)
            _customDate = State(initialValue: today.startDate())
            _isReminderEnabled = State(initialValue: false)
            _reminderDate = State(initialValue: defaultReminder)
        }
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isTitleValid: Bool {
        !trimmedTitle.isEmpty && trimmedTitle.count <= DaywellValidator.maxTaskTitleLength
    }

    private var resolvedScheduledDay: LocalDay? {
        let today = viewModel.currentDay
        switch dateChoice {
        case .today:
            return today
        case .tomorrow:
            return today.adding(days: 1)
        case .someday:
            return nil
        case .custom:
            return LocalDay.today(calendar: .current, now: customDate)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    DWCard(title: existingTask == nil ? "New task" : "Edit task") {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("Title")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                TextField("What would help today?", text: $title)
                                    .font(.dwBody)
                                    .padding(DWSpacing.sm)
                                    .background(
                                        Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                                    .accessibilityLabel("Task title field")

                                if !isTitleValid {
                                    Text(DaywellValidationError.emptyTaskTitle.gentleMessage)
                                        .font(.dwCaption)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("Notes (optional)")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                TextField("Any helpful details", text: $notes)
                                    .font(.dwBody)
                                    .padding(DWSpacing.sm)
                                    .background(
                                        Color.dwSurfaceMuted,
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                                    .accessibilityLabel("Task notes field")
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
                                                .padding(.horizontal, DWSpacing.sm)
                                                .padding(.vertical, DWSpacing.xs)
                                                .frame(maxWidth: .infinity, minHeight: 44)
                                                .background(
                                                    selected ? Color.dwSage.opacity(0.25) : Color.dwSurfaceMuted,
                                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                                )
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                                        .stroke(selected ? Color.dwSageDeep : Color.dwHairline, lineWidth: 1)
                                                )
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Priority \(option.displayTitle)")
                                        .accessibilityAddTraits(selected ? .isSelected : [])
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
                                                .frame(maxWidth: .infinity, minHeight: 44)
                                                .background(
                                                    selected ? Color.dwSage.opacity(0.25) : Color.dwSurfaceMuted,
                                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                                )
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                                        .stroke(selected ? Color.dwSageDeep : Color.dwHairline, lineWidth: 1)
                                                )
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Effort \(level)")
                                        .accessibilityAddTraits(selected ? .isSelected : [])
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("When")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                Picker("Schedule", selection: $dateChoice) {
                                    ForEach(TaskDateChoice.allCases) { choice in
                                        Text(choice.rawValue).tag(choice)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .accessibilityLabel("Schedule option")

                                if dateChoice == .custom {
                                    DatePicker(
                                        "Scheduled date",
                                        selection: $customDate,
                                        displayedComponents: .date
                                    )
                                    .font(.dwBody)
                                }
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Toggle(
                                    "Remind me about this task",
                                    isOn: $isReminderEnabled
                                )
                                .font(.dwBody)
                                .foregroundStyle(Color.dwInk)
                                .tint(Color.dwSageDeep)
                                .accessibilityLabel("Task reminder toggle")

                                if isReminderEnabled {
                                    DatePicker(
                                        "Reminder time",
                                        selection: $reminderDate,
                                        displayedComponents: [.date, .hourAndMinute]
                                    )
                                    .font(.dwBody)
                                    .accessibilityLabel("Task reminder time picker")
                                }
                            }

                            Button {
                                let saved = viewModel.saveTask(
                                    editingID: existingTask?.id,
                                    title: title,
                                    notes: notes,
                                    priority: priority,
                                    effort: effort,
                                    scheduledDay: resolvedScheduledDay,
                                    reminderAt: isReminderEnabled ? reminderDate : nil
                                )
                                if saved {
                                    dismiss()
                                }
                            } label: {
                                Text("Save task")
                                    .font(.dwHeadline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .padding(.vertical, DWSpacing.xs)
                                    .foregroundStyle(Color.dwSurface)
                                    .background(
                                        isTitleValid ? Color.dwSageDeep : Color.dwInkSoft.opacity(0.4),
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(!isTitleValid)
                            .accessibilityLabel("Save task")

                            if existingTask != nil {
                                Button(role: .destructive) {
                                    showingRemoveConfirmation = true
                                } label: {
                                    Text("Remove")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwClay)
                                        .frame(maxWidth: .infinity, minHeight: 44)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Remove task button")
                            }
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle(existingTask == nil ? "Add Task" : "Edit Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert(
                TaskService.deleteConfirmationMessage,
                isPresented: $showingRemoveConfirmation
            ) {
                Button("Remove", role: .destructive) {
                    if let existingTask {
                        viewModel.deleteTask(id: existingTask.id)
                    }
                    dismiss()
                }
                .accessibilityLabel("Confirm remove task")

                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
