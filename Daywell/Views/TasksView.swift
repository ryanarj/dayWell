import DaywellCore
import SwiftUI

struct TasksView: View {
    let viewModel: DaywellAppViewModel

    @State private var showingCreateSheet = false
    @State private var showingRoutinesSheet = false
    @State private var editingTask: TaskItemSnapshot?
    @State private var taskPendingRemoval: TaskItemSnapshot?
    @State private var isDoneExpanded = false

    private var sections: TaskScreenSections {
        viewModel.taskSections
    }

    private var hasAnyTasks: Bool {
        !sections.today.isEmpty
            || !sections.upcoming.isEmpty
            || !sections.someday.isEmpty
            || !sections.done.isEmpty
    }

    var body: some View {
        ZStack {
            Color.dwCanvas.ignoresSafeArea()

            if !hasAnyTasks {
                VStack(spacing: DWSpacing.md) {
                    if let errorMessage = viewModel.errorMessage {
                        GentleBanner(
                            title: errorMessage,
                            dismissTitle: "Dismiss",
                            onDismiss: {
                                viewModel.errorMessage = nil
                            }
                        )
                    }
                    EmptyState(
                        symbolName: DWAppTab.tasks.systemImage,
                        title: DWAppTab.tasks.emptyTitle,
                        message: DWAppTab.tasks.emptyMessage,
                        actionTitle: "Add a task",
                        action: {
                            showingCreateSheet = true
                        }
                    )
                }
                .padding(DWSpacing.screenMargin)
            } else {
                List {
                    if let errorMessage = viewModel.errorMessage {
                        Section {
                            GentleBanner(
                                title: errorMessage,
                                dismissTitle: "Dismiss",
                                onDismiss: {
                                    viewModel.errorMessage = nil
                                }
                            )
                            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                    }

                    if let hint = viewModel.todaySnapshot.effortBudgetHint {
                        Section {
                            let canSuggestGentleDay = hint.isOverBudget && !viewModel.todaySnapshot.isGentleDayActive
                            GentleBanner(
                                title: hint.message,
                                subtitle: "Planned effort: \(hint.plannedEffort) · Today's room: \(hint.availableRoom)",
                                primaryActionTitle: canSuggestGentleDay ? hint.actionTitle : nil,
                                onPrimaryAction: canSuggestGentleDay ? {
                                    viewModel.setGentleDay(true)
                                } : nil
                            )
                            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                    }

                    taskHorizonSection(
                        title: "Today",
                        emptyLine: "Nothing scheduled for today.",
                        groups: sections.today
                    )

                    taskHorizonSection(
                        title: "Upcoming",
                        emptyLine: "No upcoming tasks.",
                        groups: sections.upcoming
                    )

                    taskHorizonSection(
                        title: "Someday",
                        emptyLine: "No tasks saved for someday.",
                        groups: sections.someday
                    )

                    if !sections.done.isEmpty {
                        Section {
                            DisclosureGroup(
                                isExpanded: $isDoneExpanded,
                                content: {
                                    ForEach(sections.done) { task in
                                        swipeableRow(
                                            item: TaskDisplayItem(
                                                task: task,
                                                isStillOnYourList: false
                                            )
                                        )
                                    }
                                },
                                label: {
                                    Text("Done (\(sections.done.count))")
                                        .font(.dwHeadline)
                                        .foregroundStyle(Color.dwInkSoft)
                                }
                            )
                            .listRowBackground(Color.clear)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showingRoutinesSheet = true
                } label: {
                    Label("Routines", systemImage: "repeat")
                }
                .accessibilityLabel("Routines")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingCreateSheet = true
                } label: {
                    Label("Add task", systemImage: "plus")
                }
                .accessibilityLabel("Add task")
            }
        }
        .sheet(isPresented: $showingRoutinesSheet) {
            RoutinesSheetView(viewModel: viewModel)
        }
        .sheet(isPresented: $showingCreateSheet) {
            TaskEditorSheet(viewModel: viewModel)
        }
        .sheet(item: $editingTask) { task in
            TaskEditorSheet(viewModel: viewModel, existingTask: task)
        }
        .alert(
            TaskService.deleteConfirmationMessage,
            isPresented: Binding(
                get: { taskPendingRemoval != nil },
                set: { if !$0 { taskPendingRemoval = nil } }
            )
        ) {
            Button("Remove", role: .destructive) {
                if let task = taskPendingRemoval {
                    viewModel.deleteTask(id: task.id)
                }
                taskPendingRemoval = nil
            }
            .accessibilityLabel("Confirm remove task")

            Button("Cancel", role: .cancel) {
                taskPendingRemoval = nil
            }
        }
        .onAppear {
            consumePendingRouteIfNeeded()
        }
        .onChange(of: viewModel.pendingRoute) { _, _ in
            consumePendingRouteIfNeeded()
        }
    }

    private func consumePendingRouteIfNeeded() {
        if case .task(let id) = viewModel.pendingRoute {
            if let task = viewModel.taskSnapshot(id: id) {
                editingTask = task
            }
            viewModel.clearPendingRoute()
        }
    }

    @ViewBuilder
    private func taskHorizonSection(
        title: String,
        emptyLine: String,
        groups: PriorityGroupedTasks
    ) -> some View {
        Section {
            if groups.isEmpty {
                Text(emptyLine)
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwInkSoft)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            } else {
                ForEach(groups.allTasks) { item in
                    swipeableRow(item: item)
                }
            }
        } header: {
            Text(title)
                .font(.dwTitle)
                .foregroundStyle(Color.dwInk)
                .textCase(nil)
        }
    }

    @ViewBuilder
    private func swipeableRow(item: TaskDisplayItem) -> some View {
        TaskRow(
            title: item.task.title,
            notes: item.task.notes,
            priority: item.task.priority.designStyle,
            effort: item.task.effort,
            isCompleted: item.task.isCompleted,
            statusCaption: item.statusBadgeText,
            onToggleComplete: {
                viewModel.toggleTaskCompleted(
                    id: item.task.id,
                    isCompleted: item.task.isCompleted
                )
            },
            onEdit: {
                editingTask = item.task
            },
            onMoveToTomorrow: {
                viewModel.moveTaskToTomorrow(id: item.task.id)
            },
            onSkipToday: item.task.routineID != nil
                ? {
                    viewModel.skipRoutineInstance(taskID: item.task.id)
                }
                : nil,
            onRequestRemove: {
                taskPendingRemoval = item.task
            }
        )
        .listRowInsets(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 20))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                viewModel.toggleTaskCompleted(
                    id: item.task.id,
                    isCompleted: item.task.isCompleted
                )
            } label: {
                Label(
                    item.task.isCompleted ? "Mark incomplete" : "Complete",
                    systemImage: item.task.isCompleted ? "arrow.uturn.backward" : "checkmark"
                )
            }
            .tint(Color.dwSageDeep)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                taskPendingRemoval = item.task
            } label: {
                Label("Remove", systemImage: "trash")
            }
            .tint(Color.dwClay)

            if !item.task.isCompleted {
                Button {
                    viewModel.moveTaskToTomorrow(id: item.task.id)
                } label: {
                    Label("Move to tomorrow", systemImage: "sunrise")
                }
                .tint(Color.dwSage)
            }
        }
    }
}
