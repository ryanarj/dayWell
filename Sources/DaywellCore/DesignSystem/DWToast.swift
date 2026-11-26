import SwiftUI

/// A calm floating glass toast for gentle notices and undo actions (DW-EASE-003).
///
/// Styled with `dwGlass(in: Capsule())`. Displays a message and an optional "Undo" action.
/// Uses standard design tokens without importing model layers.
public struct DWToast: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public let message: String
    public let undoTitle: String
    public let onUndo: (() -> Void)?
    public let onDismiss: (() -> Void)?

    public init(
        message: String,
        undoTitle: String = "Undo",
        onUndo: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.message = message
        self.undoTitle = undoTitle
        self.onUndo = onUndo
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: DWSpacing.md) {
            Text(message)
                .font(.dwCaption)
                .fontWeight(.medium)
                .foregroundStyle(Color.dwInk)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            if let onUndo {
                Button(action: onUndo) {
                    Text(undoTitle)
                        .font(.dwCaption)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.dwSageDeep)
                        .padding(.horizontal, DWSpacing.xs)
                        .padding(.vertical, DWSpacing.xxs)
                        .frame(minHeight: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(undoTitle)
            }
        }
        .padding(.horizontal, DWSpacing.md)
        .padding(.vertical, DWSpacing.sm)
        .dwGlass(in: Capsule())
        .accessibilityElement(children: .contain)
    }
}
