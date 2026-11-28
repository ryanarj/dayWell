import DaywellCore
import SwiftUI

struct QuickAddTaskSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var title: String = ""
    @State private var priority: TaskPriority = .optional
    @State private var when: QuickAddWhen = .today
    @State private var effort: Int = 2
    @FocusState private var isTitleFocused: Bool

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var submitButtonTitle: String {
        switch when {
        case .today:
            return "Add to today"
        case .tomorrow:
            return "Add to tomorrow"
        case .someday:
            return "Add to someday"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.lg) {
                    DWCard(
                        title: "Quick add",
                        subtitle: "A small step is enough."
                    ) {
                        VStack(alignment: .leading, spacing: DWSpacing.md) {
                            TextField("What would help today?", text: $title)
                                .font(.dwBody)
                                .focused($isTitleFocused)
                                .submitLabel(.done)
                                .onSubmit {
                                    submit()
                                }
                                .padding(DWSpacing.sm)
                                .background(
                                    Color.dwSurfaceMuted,
                                    in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                )
                                .accessibilityLabel("Quick add title field")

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
                                        .accessibilityLabel("Priority option \(option.displayTitle)")
                                        .accessibilityAddTraits(selected ? .isSelected : [])
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: DWSpacing.xs) {
                                Text("When")
                                    .font(.dwCaption)
                                    .foregroundStyle(Color.dwInkSoft)

                                HStack(spacing: DWSpacing.xs) {
                                    ForEach(QuickAddWhen.allCases) { option in
                                        let selected = when == option
                                        Button {
                                            when = option
                                        } label: {
                                            Text(option.rawValue)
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
                                        .accessibilityLabel("When option \(option.rawValue)")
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

                            Button {
                                submit()
                            } label: {
                                Text(submitButtonTitle)
                                    .font(.dwHeadline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .padding(.vertical, DWSpacing.xs)
                                    .foregroundStyle(Color.dwSurface)
                                    .background(
                                        !trimmedTitle.isEmpty ? Color.dwSageDeep : Color.dwInkSoft.opacity(0.4),
                                        in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(trimmedTitle.isEmpty)
                            .accessibilityLabel(submitButtonTitle)
                        }
                    }
                }
                .padding(DWSpacing.screenMargin)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Quick Add")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                isTitleFocused = true
            }
        }
        .presentationDetents([.large])
    }

    private func submit() {
        guard !trimmedTitle.isEmpty else { return }
        isTitleFocused = false
        if viewModel.quickAddTask(title: title, priority: priority, when: when, effort: effort) {
            dismiss()
        }
    }
}
