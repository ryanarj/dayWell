import DaywellCore
import SwiftUI

struct TodayView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let viewModel: DaywellAppViewModel
    var prepareViewModel: PrepareViewModel? = nil
    var reflectViewModel: ReflectViewModel? = nil
    var onSelectReflectTab: (() -> Void)? = nil

    @State private var showingEnergySheet = false
    @State private var showingQuickAddSheet = false
    @State private var editingTask: TaskItemSnapshot?
    @State private var taskPendingRemoval: TaskItemSnapshot?
    @State private var isDoneExpanded = false
    @State private var inlineEnergyLevel: Int?

    private var snapshot: TodaySnapshot {
        viewModel.todaySnapshot
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.dwCanvas.ignoresSafeArea()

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

                    // DW-TODAY-001 Greeting
                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text(snapshot.greeting.title)
                            .font(.dwDisplay)
                            .foregroundStyle(Color.dwInk)

                        Text(snapshot.greeting.subtext)
                            .font(.dwBody)
                            .foregroundStyle(Color.dwInkSoft)
                    }

                    // DW-REFL-003 Evening reflection prompt
                    if let reflectViewModel, reflectViewModel.shouldShowEveningPrompt {
                        GentleBanner(
                            symbolName: DWAppTab.reflect.systemImage,
                            title: "A moment to reflect?",
                            message: "Whenever you're ready, jot down a quiet note about today.",
                            actionTitle: "Reflect",
                            onAction: {
                                onSelectReflectTab?()
                            },
                            onDismiss: {
                                reflectViewModel.dismissEveningPrompt()
                            }
                        )
                    }

                    // DW-PREP-004 Linked checklists for today
                    if let prepareViewModel, !prepareViewModel.todayChecklists.isEmpty {
                        DWCard(
                            title: "Linked checklists for today",
                            subtitle: "Lists attached to today or today's tasks."
                        ) {
                            VStack(alignment: .leading, spacing: DWSpacing.sm) {
                                ForEach(prepareViewModel.todayChecklists) { checklist in
                                    NavigationLink {
                                        ChecklistDetailView(
                                            checklistID: checklist.id,
                                            viewModel: prepareViewModel
                                        )
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                                Text(checklist.title)
                                                    .font(.dwHeadline)
                                                    .foregroundStyle(Color.dwInk)
                                                let checked = checklist.activeRun?.checkedItemIDs.count ?? 0
                                                Text("\(checked) of \(checklist.items.count) checked")
                                                    .font(.dwCaption)
                                                    .foregroundStyle(Color.dwInkSoft)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.dwCaption)
                                                .foregroundStyle(Color.dwInkSoft)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Open linked checklist \(checklist.title)")
                                }
                            }
                        }
                    }

                    // DW-TODAY-002 Energy card · DW-EASE-001 one-tap inline check-in
                    switch snapshot.energyCard {
                    case .checkInPrompt(let title):
                        DWCard {
                            VStack(alignment: .leading, spacing: DWSpacing.md) {
                                HStack(spacing: DWSpacing.md) {
                                    Image(systemName: "sun.max")
                                        .font(.dwTitle)
                                        .symbolRenderingMode(.hierarchical)
                                        .foregroundStyle(Color.dwSunlight)
                                        .accessibilityHidden(true)

                                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                                        Text(title)
                                            .font(.dwHeadline)
                                            .foregroundStyle(Color.dwInk)
                                            .accessibilityAddTraits(.isHeader)

                                        Text("Tap a sun to save it. You can change it anytime.")
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwInkSoft)
                                    }
                                    Spacer(minLength: 0)
                                }

                                EnergySelector(
                                    selectedLevel: $inlineEnergyLevel,
                                    onSelect: { level, source in
                                        viewModel.selectInlineEnergy(level, source: source)
                                    }
                                )

                                Button {
                                    showingEnergySheet = true
                                } label: {
                                    Text("Add a note or see history")
                                        .font(.dwCaption)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(Color.dwSageDeep)
                                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Add an energy note or see history")
                            }
                        }
                    case .recorded(let level, _, let label, let supportiveLine, let note):
                        Button {
                            showingEnergySheet = true
                        } label: {
                            DWCard {
                                VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                    EnergySun(
                                        level: level,
                                        label: label,
                                        supportiveLine: supportiveLine
                                    )
                                    if let note, !note.isEmpty {
                                        Text(note)
                                            .font(.dwCaption)
                                            .foregroundStyle(Color.dwInkSoft)
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Today's energy card")
                        .accessibilityHint("Opens your energy note and history")
                    }

                    // DW-TODAY-006 Bring forward banner
                    if let banner = snapshot.bringForwardBanner {
                        GentleBanner(
                            title: banner.title,
                            subtitle: "Move them to today without duplicating anything.",
                            primaryActionTitle: "Bring to today",
                            onPrimaryAction: {
                                viewModel.bringUnfinishedTasksForward()
                            },
                            onDismiss: {
                                viewModel.dismissBringForward()
                            }
                        )
                    }

                    // DW-TODAY-004 Progress ring & DW-TODAY-007 Gentle Day toggle
                    DWCard {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            ViewThatFits(in: .horizontal) {
                                HStack {
                                    ProgressRing(
                                        completedCount: snapshot.progress.completedCount,
                                        totalCount: snapshot.progress.totalCount
                                    )
                                    Spacer()
                                    gentleDayButton
                                }
                                VStack(alignment: .leading, spacing: DWSpacing.sm) {
                                    ProgressRing(
                                        completedCount: snapshot.progress.completedCount,
                                        totalCount: snapshot.progress.totalCount
                                    )
                                    gentleDayButton
                                }
                            }

                            if snapshot.isGentleDayActive {
                                Text("Gentle Day is on for today. Optional and Can-wait tasks are resting until tomorrow.")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)
                            }
                        }
                    }

                    // DW-TASK-008 Effort budget hint · DW-EASE-004 Actionable Gentle Day suggestion
                    if let hint = snapshot.effortBudgetHint {
                        let canSuggestGentleDay = hint.isOverBudget && !snapshot.isGentleDayActive
                        GentleBanner(
                            title: hint.message,
                            subtitle: "Planned effort: \(hint.plannedEffort) · Today's room: \(hint.availableRoom)",
                            primaryActionTitle: canSuggestGentleDay ? hint.actionTitle : nil,
                            onPrimaryAction: canSuggestGentleDay ? {
                                viewModel.setGentleDay(true)
                            } : nil
                        )
                    }

                    // DW-TODAY-003 Today's priorities
                    VStack(alignment: .leading, spacing: DWSpacing.md) {
                        Text("Today's priorities")
                            .font(.dwTitle)
                            .foregroundStyle(Color.dwInk)

                        if snapshot.priorities.isEmpty {
                            EmptyState(
                                symbolName: "sun.horizon",
                                title: DWAppTab.today.emptyTitle,
                                message: DWAppTab.today.emptyMessage
                            )
                        } else {
                            priorityGroupView(title: "Essential", items: snapshot.priorities.essential)
                            priorityGroupView(title: "Optional", items: snapshot.priorities.optional)
                            priorityGroupView(title: "Can wait", items: snapshot.priorities.canWait)
                        }
                    }

                    if !snapshot.completedToday.isEmpty {
                        DisclosureGroup(
                            isExpanded: $isDoneExpanded,
                            content: {
                                VStack(spacing: DWSpacing.sm) {
                                    ForEach(snapshot.completedToday) { task in
                                        TaskRow(
                                            title: task.title,
                                            notes: task.notes,
                                            priority: task.priority.designStyle,
                                            effort: task.effort,
                                            isCompleted: task.isCompleted,
                                            onToggleComplete: {
                                                viewModel.toggleTaskCompleted(
                                                    id: task.id,
                                                    isCompleted: task.isCompleted
                                                )
                                            },
                                            onEdit: {
                                                editingTask = task
                                            },
                                            onRequestRemove: {
                                                taskPendingRemoval = task
                                            }
                                        )
                                    }
                                }
                                .padding(.top, DWSpacing.xs)
                            },
                            label: {
                                Text("Done (\(snapshot.completedToday.count))")
                                    .font(.dwHeadline)
                                    .foregroundStyle(Color.dwInkSoft)
                            }
                        )
                    }
                }
                .padding(DWSpacing.screenMargin)
                .padding(.bottom, 76)
            }

            // DW-EASE-003 Gentle Undo Toast
            if let toast = viewModel.activeToast {
                VStack {
                    Spacer()
                    HStack {
                        DWToast(
                            message: toast.message,
                            undoTitle: "Undo",
                            onUndo: {
                                viewModel.performUndo()
                            },
                            onDismiss: {
                                viewModel.dismissToast()
                            }
                        )
                        Spacer()
                    }
                    .padding(.leading, DWSpacing.screenMargin)
                    .padding(.bottom, DWSpacing.screenMargin)
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .asymmetric(
                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                removal: .opacity
                            )
                    )
                }
                .frame(maxWidth: .infinity, alignment: .bottomLeading)
            }

            // DW-TODAY-005 Floating glass quick-add button
            QuickAddButton {
                showingQuickAddSheet = true
            }
            .padding(DWSpacing.screenMargin)
        }
        .animation(reduceMotion ? .none : .spring(duration: 0.35, bounce: 0.2), value: viewModel.activeToast)
        .sheet(isPresented: $showingEnergySheet) {
            EnergySheetView(viewModel: viewModel)
        }
        .sheet(isPresented: $showingQuickAddSheet) {
            QuickAddTaskSheet(viewModel: viewModel)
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
        if case .energy = viewModel.pendingRoute {
            showingEnergySheet = true
            viewModel.clearPendingRoute()
        }
    }

    private var gentleDayButton: some View {
        let isActive = snapshot.isGentleDayActive
        return Button {
            viewModel.setGentleDay(!isActive)
        } label: {
            HStack(spacing: DWSpacing.xs) {
                Image(systemName: isActive ? "leaf.fill" : "leaf")
                    .symbolRenderingMode(.hierarchical)
                Text(isActive ? "Gentle Day on" : "Gentle Day")
                    .font(.dwCaption)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal, DWSpacing.md)
            .padding(.vertical, DWSpacing.xs)
            .frame(minHeight: 44)
            .foregroundStyle(isActive ? Color.dwSurface : Color.dwInk)
            .background(
                isActive ? Color.dwSageDeep : Color.dwSurfaceMuted,
                in: Capsule()
            )
            .overlay(
                Capsule().stroke(isActive ? Color.clear : Color.dwHairline, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Gentle Day toggle")
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }

    @ViewBuilder
    private func priorityGroupView(title: String, items: [TaskDisplayItem]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                Text(title)
                    .font(.dwCaption)
                    .foregroundStyle(Color.dwInkSoft)

                ForEach(items) { item in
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
                }
            }
        }
    }
}
