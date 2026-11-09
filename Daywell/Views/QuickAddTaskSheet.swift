import DaywellCore
import SwiftUI

struct QuickAddTaskSheet: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: DaywellAppViewModel

    @State private var title: String = ""
    @State private var priority: TaskPriority = .optional
    @FocusState private var isTitleFocused: Bool

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DWSpacing.lg) {
                DWCard(
                    title: "Quick add for today",
                    subtitle: "A small step is enough."
                ) {
                    VStack(alignment: .leading, spacing: DWSpacing.md) {
                        TextField("What would help today?", text: $title)
                            .font(.dwBody)
                            .focused($isTitleFocused)
                            .padding(DWSpacing.sm)
                            .background(
                                Color.dwSurfaceMuted,
                                in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                            )
                            .accessibilityLabel("Quick add title field")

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

                        Button {
                            if viewModel.quickAddTask(title: title, priority: priority) {
                                dismiss()
                            }
                        } label: {
                            Text("Add to today")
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
                        .accessibilityLabel("Add to today")
                    }
                }
                Spacer()
            }
            .padding(DWSpacing.screenMargin)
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
        .presentationDetents([.medium, .large])
    }
}
