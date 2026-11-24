import SwiftUI

public struct EffortDots: View {
    public let effort: Int

    public var clampedEffort: Int {
        min(5, max(1, effort))
    }

    public init(effort: Int) {
        self.effort = effort
    }

    public var body: some View {
        HStack(spacing: DWSpacing.xxs) {
            ForEach(1...5, id: \.self) { index in
                Circle()
                    .fill(index <= clampedEffort ? Color.dwSageDeep : Color.dwHairline)
                    .frame(width: 6, height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Effort \(clampedEffort) of 5")
    }
}

public struct EnergySun: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public let level: Int
    public let label: String
    public let supportiveLine: String?

    public var clampedLevel: Int {
        min(5, max(1, level))
    }

    public var variableFill: Double {
        Double(clampedLevel) / 5.0
    }

    public var numeralText: String {
        "\(clampedLevel) / 5"
    }

    public init(
        level: Int,
        label: String,
        supportiveLine: String? = nil
    ) {
        self.level = level
        self.label = label
        self.supportiveLine = supportiveLine
    }

    public var body: some View {
        HStack(spacing: DWSpacing.md) {
            sunIcon
                .font(.system(size: 32, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.dwSunlight)

            VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                HStack(alignment: .firstTextBaseline, spacing: DWSpacing.xs) {
                    Text(numeralText)
                        .font(.dwNumeral)
                        .foregroundStyle(Color.dwInk)

                    Text(label)
                        .font(.dwHeadline)
                        .foregroundStyle(Color.dwInk)
                }

                if let supportiveLine {
                    Text(supportiveLine)
                        .font(.dwBody)
                        .foregroundStyle(Color.dwInkSoft)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Energy \(clampedLevel) of 5, \(label)")
    }

    @ViewBuilder
    private var sunIcon: some View {
        if reduceMotion {
            Image(systemName: "sun.max", variableValue: variableFill)
        } else {
            Image(systemName: "sun.max", variableValue: variableFill)
                .symbolEffect(.bounce, value: clampedLevel)
        }
    }
}

/// How a level was chosen in `EnergySelector`: a direct tap, or a
/// VoiceOver adjustable (swipe up/down) step.
public enum EnergySelectionSource: Equatable, Sendable {
    case tap
    case adjustment
}

public struct EnergySelector: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding public var selectedLevel: Int?
    public let labels: [Int: String]
    public let onSelect: ((Int, EnergySelectionSource) -> Void)?

    public static let defaultLabels: [Int: String] = [
        1: "Resting",
        2: "Low",
        3: "Some",
        4: "Good",
        5: "Bright",
    ]

    public init(
        selectedLevel: Binding<Int?>,
        labels: [Int: String] = EnergySelector.defaultLabels,
        onSelect: ((Int, EnergySelectionSource) -> Void)? = nil
    ) {
        self._selectedLevel = selectedLevel
        self.labels = labels
        self.onSelect = onSelect
    }

    /// Updates the binding and reports the choice to `onSelect`.
    public func select(_ level: Int, source: EnergySelectionSource, animated: Bool = false) {
        if animated {
            withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                selectedLevel = level
            }
        } else {
            selectedLevel = level
        }
        onSelect?(level, source)
    }

    public var body: some View {
        HStack(spacing: DWSpacing.sm) {
            ForEach(1...5, id: \.self) { level in
                let isSelected = selectedLevel == level
                let levelLabel = labels[level] ?? "Level \(level)"
                Button {
                    select(level, source: .tap, animated: !reduceMotion)
                } label: {
                    VStack(spacing: DWSpacing.xxs) {
                        Image(systemName: "sun.max", variableValue: Double(level) / 5.0)
                            .font(.system(size: 24, weight: isSelected ? .bold : .regular))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(isSelected ? Color.dwSunlight : Color.dwInkSoft)

                        Text("\(level)")
                            .font(.dwCaption)
                            .fontWeight(isSelected ? .semibold : .regular)
                            .foregroundStyle(Color.dwInk)

                        Text(levelLabel)
                            .font(.dwCaption)
                            .foregroundStyle(isSelected ? Color.dwInk : Color.dwInkSoft)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 68)
                    .contentShape(Rectangle())
                    .padding(.vertical, DWSpacing.xs)
                    .background(
                        isSelected ? Color.dwSunlight.opacity(0.20) : Color.dwSurfaceMuted,
                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                            .stroke(
                                isSelected ? Color.dwSunlight : Color.dwHairline,
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Energy \(level) of 5, \(levelLabel)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: selectedLevel)
        .accessibilityAdjustableAction { direction in
            let current = selectedLevel ?? 3
            switch direction {
            case .increment:
                select(min(5, current + 1), source: .adjustment)
            case .decrement:
                select(max(1, current - 1), source: .adjustment)
            @unknown default:
                break
            }
        }
    }
}

public struct ProgressRing: View {
    public let completedCount: Int
    public let totalCount: Int

    public var summaryText: String {
        "\(completedCount) of \(totalCount) done"
    }

    public var progressFraction: Double {
        guard totalCount > 0 else { return 0 }
        return min(1.0, max(0.0, Double(completedCount) / Double(totalCount)))
    }

    public var isAllDone: Bool {
        totalCount > 0 && completedCount == totalCount
    }

    public init(completedCount: Int, totalCount: Int) {
        self.completedCount = completedCount
        self.totalCount = totalCount
    }

    public var body: some View {
        HStack(spacing: DWSpacing.md) {
            ZStack {
                Circle()
                    .stroke(Color.dwSurfaceMuted, lineWidth: 6)
                Circle()
                    .trim(from: 0, to: progressFraction)
                    .stroke(
                        Color.dwSage,
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                Text(summaryText)
                    .font(.dwNumeral)
                    .foregroundStyle(Color.dwInk)

                if isAllDone {
                    Text("That's enough for today.")
                        .font(.dwBody)
                        .foregroundStyle(Color.dwInkSoft)
                } else {
                    Text("Your day")
                        .font(.dwCaption)
                        .foregroundStyle(Color.dwInkSoft)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            isAllDone
                ? "\(summaryText). That's enough for today."
                : summaryText
        )
    }
}

public struct QuickAddButton: View {
    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Color.dwSageDeep)
                .frame(width: 56, height: 56)
                .dwGlass(in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Quick add task")
    }
}

public struct TaskRow: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    public let title: String
    public let notes: String?
    public let priority: DWPriorityStyle
    public let effort: Int
    public let isCompleted: Bool
    public let statusCaption: String?
    private let onToggleComplete: () -> Void
    private let onEdit: (() -> Void)?
    private let onMoveToTomorrow: (() -> Void)?
    private let onSkipToday: (() -> Void)?
    private let onRequestRemove: (() -> Void)?

    public init(
        title: String,
        notes: String? = nil,
        priority: DWPriorityStyle,
        effort: Int,
        isCompleted: Bool,
        statusCaption: String? = nil,
        onToggleComplete: @escaping () -> Void,
        onEdit: (() -> Void)? = nil,
        onMoveToTomorrow: (() -> Void)? = nil,
        onSkipToday: (() -> Void)? = nil,
        onRequestRemove: (() -> Void)? = nil
    ) {
        self.title = title
        self.notes = notes
        self.priority = priority
        self.effort = effort
        self.isCompleted = isCompleted
        self.statusCaption = statusCaption
        self.onToggleComplete = onToggleComplete
        self.onEdit = onEdit
        self.onMoveToTomorrow = onMoveToTomorrow
        self.onSkipToday = onSkipToday
        self.onRequestRemove = onRequestRemove
    }

    public var hasActions: Bool {
        onEdit != nil || onMoveToTomorrow != nil || onSkipToday != nil || onRequestRemove != nil
    }

    @ViewBuilder
    private var actionMenuItems: some View {
        if let onEdit {
            Button(action: onEdit) {
                Label("Edit", systemImage: "pencil")
            }
        }
        if let onMoveToTomorrow {
            Button(action: onMoveToTomorrow) {
                Label("Move to tomorrow", systemImage: "sunrise")
            }
        }
        if let onSkipToday {
            Button(action: onSkipToday) {
                Label("Skip today", systemImage: "forward")
            }
        }
        if let onRequestRemove {
            Button(role: .destructive, action: onRequestRemove) {
                Label("Remove", systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func withContextMenuIfNeeded<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if hasActions {
            content()
                .contextMenu {
                    actionMenuItems
                }
        } else {
            content()
        }
    }

    public var body: some View {
        withContextMenuIfNeeded {
            HStack(alignment: .top, spacing: DWSpacing.sm) {
            Button {
                if reduceMotion {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        onToggleComplete()
                    }
                } else {
                    withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                        onToggleComplete()
                    }
                }
            } label: {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 24, weight: .regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isCompleted ? Color.dwSageDeep : Color.dwInkSoft)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isCompleted ? "Mark \(title) incomplete" : "Complete \(title)")
            .accessibilityAction(named: isCompleted ? "Mark incomplete" : "Complete") {
                onToggleComplete()
            }
            .modifier(
                OptionalTaskRowActionsModifier(
                    onEdit: onEdit,
                    onMoveToTomorrow: onMoveToTomorrow,
                    onSkipToday: onSkipToday,
                    onRequestRemove: onRequestRemove
                )
            )
            .sensoryFeedback(.success, trigger: isCompleted) { _, newValue in
                newValue == true
            }

            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                HStack(alignment: .top, spacing: DWSpacing.xs) {
                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text(title)
                            .font(.dwHeadline)
                            .foregroundStyle(isCompleted ? Color.dwInkSoft : Color.dwInk)
                            .strikethrough(isCompleted, color: Color.dwInkSoft)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if let notes, !notes.isEmpty {
                            Text(notes)
                                .font(.dwBody)
                                .foregroundStyle(Color.dwInkSoft)
                                .lineLimit(2)
                        }

                        if let statusCaption {
                            Text(statusCaption)
                                .font(.dwCaption)
                                .foregroundStyle(Color.dwInkSoft)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        onEdit?()
                    }

                    if hasActions {
                        Menu {
                            actionMenuItems
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 16, weight: .regular))
                                .foregroundStyle(Color.dwInkSoft)
                                .frame(minWidth: 44, minHeight: 44, alignment: .topTrailing)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Actions for \(title)")
                    }
                }

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: DWSpacing.xs) {
                        PriorityBadge(priority: priority)
                        EffortDots(effort: effort)
                        if !isCompleted, let onSkipToday {
                            skipTodayButton(action: onSkipToday)
                        }
                    }
                } else {
                    HStack(spacing: DWSpacing.sm) {
                        PriorityBadge(priority: priority)
                        EffortDots(effort: effort)
                        if !isCompleted, let onSkipToday {
                            Spacer()
                            skipTodayButton(action: onSkipToday)
                        }
                    }
                }
            }
        }
        .padding(DWSpacing.md)
        .background(
            Color.dwSurface,
            in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                .stroke(Color.dwHairline, lineWidth: 1)
        )
        .opacity(isCompleted ? 0.72 : 1.0)
        }
    }

    private func skipTodayButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("Skip today")
                .font(.dwCaption)
                .fontWeight(.medium)
                .foregroundStyle(Color.dwSageDeep)
                .padding(.horizontal, DWSpacing.sm)
                .padding(.vertical, DWSpacing.xxs)
                .frame(minHeight: 32)
                .background(
                    Color.dwSurfaceMuted,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Skip \(title) today")
    }
}

private struct OptionalTaskRowActionsModifier: ViewModifier {
    let onEdit: (() -> Void)?
    let onMoveToTomorrow: (() -> Void)?
    let onSkipToday: (() -> Void)?
    let onRequestRemove: (() -> Void)?

    func body(content: Content) -> some View {
        content
            .modifier(SingleAccessibilityActionModifier(name: "Edit task", action: onEdit))
            .modifier(SingleAccessibilityActionModifier(name: "Move to tomorrow", action: onMoveToTomorrow))
            .modifier(SingleAccessibilityActionModifier(name: "Skip today", action: onSkipToday))
            .modifier(SingleAccessibilityActionModifier(name: "Remove", action: onRequestRemove))
    }
}

private struct SingleAccessibilityActionModifier: ViewModifier {
    let name: String
    let action: (() -> Void)?

    @ViewBuilder
    func body(content: Content) -> some View {
        if let action {
            content.accessibilityAction(named: Text(name), action)
        } else {
            content
        }
    }
}

#Preview("Phase 2 Components") {
    ScrollView {
        VStack(spacing: DWSpacing.md) {
            EnergySun(level: 3, label: "Some", supportiveLine: "A little room for a few things.")
            EnergySelector(selectedLevel: .constant(3))
            ProgressRing(completedCount: 2, totalCount: 4)
            GentleBanner(
                title: "Bring 2 unfinished tasks to today?",
                primaryActionTitle: "Bring to today",
                onPrimaryAction: {},
                onDismiss: {}
            )
            TaskRow(
                title: "Take morning meds",
                notes: "With breakfast",
                priority: .essential,
                effort: 2,
                isCompleted: false,
                statusCaption: "Still on your list",
                onToggleComplete: {}
            )
            QuickAddButton {}
        }
        .padding(DWSpacing.screenMargin)
    }
    .background(Color.dwCanvas)
}
