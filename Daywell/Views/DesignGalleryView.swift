#if DEBUG
import DaywellCore
import SwiftUI

struct DesignGalleryView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DWSpacing.xl) {
                    Text("Light & Dark Preview")
                        .font(.dwTitle)
                        .foregroundStyle(Color.dwInk)

                    gallerySampleSection(title: "Light Mode")
                        .environment(\.colorScheme, .light)

                    gallerySampleSection(title: "Dark Mode")
                        .environment(\.colorScheme, .dark)

                    Text("Accessibility Dynamic Type Preview")
                        .font(.dwTitle)
                        .foregroundStyle(Color.dwInk)

                    gallerySampleSection(title: "Accessibility AX3")
                        .environment(\.dynamicTypeSize, .accessibility3)
                }
                .padding(DWSpacing.screenMargin)
            }
            .background(Color.dwCanvas.ignoresSafeArea())
            .navigationTitle("Design Gallery")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Close Design Gallery")
                }
            }
        }
    }

    @ViewBuilder
    private func gallerySampleSection(title: String) -> some View {
        VStack(alignment: .leading, spacing: DWSpacing.md) {
            Text(title)
                .font(.dwHeadline)
                .foregroundStyle(Color.dwInk)

            DWCard(title: "Your energy today", subtitle: "A little room for a few things.") {
                VStack(alignment: .leading, spacing: DWSpacing.md) {
                    Text("3 / 5")
                        .font(.dwNumeral)
                        .foregroundStyle(Color.dwInk)

                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: DWSpacing.xs) {
                            PriorityBadge(priority: .essential)
                            PriorityBadge(priority: .optional)
                            PriorityBadge(priority: .canWait)
                        }
                        VStack(alignment: .leading, spacing: DWSpacing.xs) {
                            PriorityBadge(priority: .essential)
                            PriorityBadge(priority: .optional)
                            PriorityBadge(priority: .canWait)
                        }
                    }

                    VStack(alignment: .leading, spacing: DWSpacing.xs) {
                        DWButton("Add a task", systemImage: "plus", style: .primary) {}
                        DWButton("Move to tomorrow", style: .secondary) {}
                        DWButton("Not right now", style: .quiet) {}
                    }

                    HStack {
                        QuickAddButton {}
                        Text("Floating glass control")
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                    }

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
                }
            }

            EmptyState(
                symbolName: "sun.horizon",
                title: "Nothing planned.",
                message: "That's allowed.",
                actionTitle: "Add a task",
                action: {}
            )
        }
        .padding(DWSpacing.md)
        .background(
            Color.dwCanvas,
            in: RoundedRectangle(cornerRadius: DWRadius.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DWRadius.card, style: .continuous)
                .stroke(Color.dwHairline, lineWidth: 1)
        )
    }
}

#Preview {
    DesignGalleryView()
}
#endif
