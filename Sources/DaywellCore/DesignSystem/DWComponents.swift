import SwiftUI

public enum DWPriorityStyle: String, CaseIterable, Sendable {
    case essential
    case optional
    case canWait

    public var displayTitle: String {
        switch self {
        case .essential: "Essential"
        case .optional: "Optional"
        case .canWait: "Can wait"
        }
    }

    public var accentColor: Color {
        switch self {
        case .essential: .dwClay
        case .optional: .dwSage
        case .canWait: .dwLavender
        }
    }
}

public struct DWCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    public let title: String?
    public let subtitle: String?
    private let content: Content

    public init(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: DWRadius.card, style: .continuous)
        VStack(alignment: .leading, spacing: DWSpacing.md) {
            if title != nil || subtitle != nil {
                VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                    if let title {
                        Text(title)
                            .font(.dwTitle)
                            .foregroundStyle(Color.dwInk)
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(.dwCaption)
                            .foregroundStyle(Color.dwInkSoft)
                    }
                }
            }
            content
        }
        .padding(DWSpacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.dwSurface, in: shape)
        .overlay(shape.stroke(Color.dwHairline, lineWidth: 1))
        .shadow(
            color: colorScheme == .light ? Color.black.opacity(0.06) : Color.clear,
            radius: 16,
            y: 8
        )
    }
}

public enum DWButtonStyleKind: Sendable {
    case primary
    case secondary
    case quiet
}

public struct DWButton: View {
    @Environment(\.colorScheme) private var colorScheme
    public let title: String
    public let systemImage: String?
    public let style: DWButtonStyleKind
    private let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        style: DWButtonStyleKind = .primary,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.action = action
    }

    public init(
        _ title: String,
        style: DWButtonStyleKind,
        action: @escaping () -> Void
    ) {
        self.init(title, systemImage: nil, style: style, action: action)
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: DWSpacing.xs) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .symbolRenderingMode(.hierarchical)
                }
                Text(title)
                    .font(.dwHeadline)
            }
            .padding(.horizontal, DWSpacing.lg)
            .padding(.vertical, DWSpacing.sm)
            .frame(minWidth: 44, minHeight: 44)
            .foregroundStyle(foregroundColor)
            .background(
                backgroundColor,
                in: RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DWRadius.control, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private var foregroundColor: Color {
        switch style {
        case .primary:
            colorScheme == .dark ? .dwCanvas : .dwSurface
        case .secondary:
            .dwInk
        case .quiet:
            .dwSageDeep
        }
    }

    private var backgroundColor: Color {
        switch style {
        case .primary:
            .dwSageDeep
        case .secondary:
            .dwSurfaceMuted
        case .quiet:
            .clear
        }
    }

    private var borderColor: Color {
        switch style {
        case .primary, .quiet:
            .clear
        case .secondary:
            .dwHairline
        }
    }
}

public struct PriorityBadge: View {
    public let priority: DWPriorityStyle

    public init(priority: DWPriorityStyle) {
        self.priority = priority
    }

    public var body: some View {
        HStack(spacing: DWSpacing.xs) {
            Circle()
                .fill(priority.accentColor)
                .frame(width: 8, height: 8)
            Text(priority.displayTitle)
                .font(.dwCaption)
                .foregroundStyle(Color.dwInk)
        }
        .padding(.horizontal, DWSpacing.sm)
        .padding(.vertical, DWSpacing.xxs + 2)
        .background(priority.accentColor.opacity(0.18), in: Capsule())
        .overlay(Capsule().stroke(priority.accentColor.opacity(0.45), lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Priority: \(priority.displayTitle)")
    }
}

public struct EmptyState: View {
    public let symbolName: String
    public let title: String
    public let message: String
    public let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        symbolName: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.symbolName = symbolName
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: DWSpacing.md) {
            Image(systemName: symbolName)
                .font(.system(size: 36, weight: .regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.dwSageDeep)
                .accessibilityHidden(true)

            VStack(spacing: DWSpacing.xs) {
                Text(title)
                    .font(.dwTitle)
                    .foregroundStyle(Color.dwInk)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(message)
                    .font(.dwBody)
                    .foregroundStyle(Color.dwInkSoft)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                DWButton(actionTitle, style: .secondary, action: action)
                    .padding(.top, DWSpacing.xs)
            }
        }
        .padding(DWSpacing.xl)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }
}

public struct GentleBanner: View {
    public let symbolName: String
    public let title: String
    public let message: String?
    public let actionTitle: String?
    public let dismissTitle: String
    public var subtitle: String? { message }
    public var primaryActionTitle: String? { actionTitle }
    private let onAction: (() -> Void)?
    private let onDismiss: (() -> Void)?

    public init(
        symbolName: String,
        title: String,
        message: String? = nil,
        actionTitle: String,
        dismissTitle: String = "Not right now",
        onAction: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.symbolName = symbolName
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.dismissTitle = dismissTitle
        self.onAction = onAction
        self.onDismiss = onDismiss
    }

    public init(
        title: String,
        subtitle: String? = nil,
        primaryActionTitle: String? = nil,
        dismissTitle: String = "Not right now",
        onPrimaryAction: (() -> Void)? = nil,
        onDismiss: (() -> Void)? = nil
    ) {
        self.symbolName = "leaf"
        self.title = title
        self.message = subtitle
        self.actionTitle = primaryActionTitle
        self.dismissTitle = dismissTitle
        self.onAction = onPrimaryAction
        self.onDismiss = onDismiss
    }

    public var body: some View {
        DWCard {
            VStack(alignment: .leading, spacing: DWSpacing.sm) {
                HStack(alignment: .top, spacing: DWSpacing.sm) {
                    Image(systemName: symbolName)
                        .font(.dwHeadline)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.dwSageDeep)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: DWSpacing.xxs) {
                        Text(title)
                            .font(.dwHeadline)
                            .foregroundStyle(Color.dwInk)

                        if let message {
                            Text(message)
                                .font(.dwBody)
                                .foregroundStyle(Color.dwInkSoft)
                        }
                    }

                    Spacer(minLength: DWSpacing.xs)
                }

                if let actionTitle, let onAction {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: DWSpacing.sm) {
                            DWButton(actionTitle, style: .primary, action: onAction)
                            if let onDismiss {
                                DWButton(dismissTitle, style: .quiet, action: onDismiss)
                            }
                        }
                        VStack(alignment: .leading, spacing: DWSpacing.xs) {
                            DWButton(actionTitle, style: .primary, action: onAction)
                            if let onDismiss {
                                DWButton(dismissTitle, style: .quiet, action: onDismiss)
                            }
                        }
                    }
                } else if let onDismiss {
                    DWButton(dismissTitle, style: .quiet, action: onDismiss)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview("DWCard") {
    ZStack {
        Color.dwCanvas.ignoresSafeArea()
        DWCard(title: "Your energy today", subtitle: "A little room for a few things.") {
            Text("3 / 5")
                .font(.dwNumeral)
                .foregroundStyle(Color.dwInk)
        }
        .padding(DWSpacing.screenMargin)
    }
}

#Preview("DWButton") {
    VStack(spacing: DWSpacing.md) {
        DWButton("Add a task", systemImage: "plus", style: .primary) {}
        DWButton("Move to tomorrow", style: .secondary) {}
        DWButton("Not right now", style: .quiet) {}
    }
    .padding()
    .background(Color.dwCanvas)
}

#Preview("PriorityBadge") {
    HStack(spacing: DWSpacing.sm) {
        PriorityBadge(priority: .essential)
        PriorityBadge(priority: .optional)
        PriorityBadge(priority: .canWait)
    }
    .padding()
    .background(Color.dwCanvas)
}

#Preview("EmptyState") {
    EmptyState(
        symbolName: "sun.horizon",
        title: "Nothing planned.",
        message: "That's allowed.",
        actionTitle: "Add a task",
        action: {}
    )
    .background(Color.dwCanvas)
}
