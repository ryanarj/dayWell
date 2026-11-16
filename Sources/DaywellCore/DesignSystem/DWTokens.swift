import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

public struct DWRGBA: Equatable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double
    public let alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }

    public var relativeLuminance: Double {
        func linearize(_ channel: Double) -> Double {
            channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(red) + 0.7152 * linearize(green) + 0.0722 * linearize(blue)
    }

    public func contrastRatio(with other: DWRGBA) -> Double {
        let l1 = max(relativeLuminance, other.relativeLuminance)
        let l2 = min(relativeLuminance, other.relativeLuminance)
        return (l1 + 0.05) / (l2 + 0.05)
    }
}

public enum DWColorToken: String, CaseIterable, Sendable {
    case canvas
    case surface
    case surfaceMuted
    case sage
    case sageDeep
    case sunlight
    case clay
    case lavender
    case ink
    case inkSoft
    case hairline

    public func components(scheme: ColorScheme, increasedContrast: Bool = false) -> DWRGBA {
        switch (self, scheme) {
        case (.canvas, .light):
            return DWRGBA(hex: 0xF7F2E8)
        case (.canvas, .dark):
            return DWRGBA(hex: 0x1C1B19)

        case (.surface, .light):
            return DWRGBA(hex: 0xFFFDF8)
        case (.surface, .dark):
            return DWRGBA(hex: 0x272522)

        case (.surfaceMuted, .light):
            return DWRGBA(hex: 0xEFE8DA)
        case (.surfaceMuted, .dark):
            return DWRGBA(hex: 0x312E2A)

        case (.sage, .light):
            return DWRGBA(hex: 0x8DA88A)
        case (.sage, .dark):
            return DWRGBA(hex: 0x9DB89A)

        case (.sageDeep, .light):
            return DWRGBA(hex: 0x4E6B50)
        case (.sageDeep, .dark):
            return DWRGBA(hex: 0xC5D8C2)

        case (.sunlight, .light):
            return DWRGBA(hex: 0xF2C46D)
        case (.sunlight, .dark):
            return DWRGBA(hex: 0xE8B85A)

        case (.clay, .light):
            return DWRGBA(hex: 0xD4876C)
        case (.clay, .dark):
            return DWRGBA(hex: 0xE09A80)

        case (.lavender, .light):
            return DWRGBA(hex: 0xB7A9CC)
        case (.lavender, .dark):
            return DWRGBA(hex: 0xC4B8D8)

        case (.ink, .light):
            return DWRGBA(hex: 0x2D3730)
        case (.ink, .dark):
            return DWRGBA(hex: 0xEDE8DE)

        case (.inkSoft, .light):
            return increasedContrast ? DWRGBA(hex: 0x2D3730) : DWRGBA(hex: 0x5F6B62)
        case (.inkSoft, .dark):
            return increasedContrast ? DWRGBA(hex: 0xEDE8DE) : DWRGBA(hex: 0xB5AFA4)

        case (.hairline, .light):
            return DWRGBA(hex: 0x2D3730, alpha: increasedContrast ? 0.20 : 0.08)
        case (.hairline, .dark):
            return DWRGBA(hex: 0xEDE8DE, alpha: increasedContrast ? 0.20 : 0.10)

        @unknown default:
            return DWRGBA(hex: 0xF7F2E8)
        }
    }

    public var color: Color {
        let token = self
        #if canImport(UIKit)
        return Color(
            uiColor: UIColor { traits in
                let scheme: ColorScheme = traits.userInterfaceStyle == .dark ? .dark : .light
                let highContrast = traits.accessibilityContrast == .high
                let rgba = token.components(scheme: scheme, increasedContrast: highContrast)
                return UIColor(red: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
            }
        )
        #elseif canImport(AppKit)
        return Color(
            nsColor: NSColor(name: nil) { appearance in
                let darkMatch = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                let highContrastMatch = appearance.bestMatch(
                    from: [
                        .accessibilityHighContrastAqua,
                        .accessibilityHighContrastDarkAqua,
                        .aqua,
                        .darkAqua,
                    ]
                )
                let highContrast =
                    highContrastMatch == .accessibilityHighContrastAqua
                    || highContrastMatch == .accessibilityHighContrastDarkAqua
                let rgba = token.components(
                    scheme: darkMatch ? .dark : .light,
                    increasedContrast: highContrast
                )
                return NSColor(
                    srgbRed: rgba.red,
                    green: rgba.green,
                    blue: rgba.blue,
                    alpha: rgba.alpha
                )
            }
        )
        #else
        let rgba = token.components(scheme: .light)
        return Color(red: rgba.red, green: rgba.green, blue: rgba.blue, opacity: rgba.alpha)
        #endif
    }
}

extension Color {
    public static var dwCanvas: Color { DWColorToken.canvas.color }
    public static var dwSurface: Color { DWColorToken.surface.color }
    public static var dwSurfaceMuted: Color { DWColorToken.surfaceMuted.color }
    public static var dwSage: Color { DWColorToken.sage.color }
    public static var dwSageDeep: Color { DWColorToken.sageDeep.color }
    public static var dwSunlight: Color { DWColorToken.sunlight.color }
    public static var dwClay: Color { DWColorToken.clay.color }
    public static var dwLavender: Color { DWColorToken.lavender.color }
    public static var dwInk: Color { DWColorToken.ink.color }
    public static var dwInkSoft: Color { DWColorToken.inkSoft.color }
    public static var dwHairline: Color { DWColorToken.hairline.color }
}

extension Font {
    public static var dwDisplay: Font {
        .system(.largeTitle, design: .serif, weight: .semibold)
    }

    public static var dwTitle: Font {
        .system(.title2, design: .serif, weight: .semibold)
    }

    public static var dwHeadline: Font {
        .system(.headline, design: .default, weight: .semibold)
    }

    public static var dwBody: Font {
        .system(.body, design: .default)
    }

    public static var dwCaption: Font {
        .system(.footnote, design: .default)
    }

    public static var dwNumeral: Font {
        .system(.title, design: .rounded, weight: .semibold).monospacedDigit()
    }
}

#if canImport(UIKit)
public enum DWNavigationBarAppearance {
    @MainActor
    public static func configure() {
        let inkColor = UIColor(Color.dwInk)

        let largeBase = UIFont.preferredFont(forTextStyle: .largeTitle)
        let largeDescriptor = largeBase.fontDescriptor
            .withDesign(.serif)?
            .addingAttributes([
                .traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.semibold]
            ]) ?? largeBase.fontDescriptor
        let largeFont = UIFont(descriptor: largeDescriptor, size: 0)

        let inlineBase = UIFont.preferredFont(forTextStyle: .headline)
        let inlineDescriptor = inlineBase.fontDescriptor
            .withDesign(.serif)?
            .addingAttributes([
                .traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.semibold]
            ]) ?? inlineBase.fontDescriptor
        let inlineFont = UIFont(descriptor: inlineDescriptor, size: 0)

        let standard = UINavigationBarAppearance()
        standard.configureWithDefaultBackground()
        standard.largeTitleTextAttributes = [
            .font: largeFont,
            .foregroundColor: inkColor
        ]
        standard.titleTextAttributes = [
            .font: inlineFont,
            .foregroundColor: inkColor
        ]

        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        scrollEdge.largeTitleTextAttributes = [
            .font: largeFont,
            .foregroundColor: inkColor
        ]
        scrollEdge.titleTextAttributes = [
            .font: inlineFont,
            .foregroundColor: inkColor
        ]

        let navBar = UINavigationBar.appearance()
        navBar.standardAppearance = standard
        navBar.scrollEdgeAppearance = scrollEdge
        navBar.compactAppearance = standard
        navBar.tintColor = UIColor(Color.dwSageDeep)
    }
}
#endif

public enum DWSpacing {
    public static let xxs: CGFloat = 4
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let lg: CGFloat = 20
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 32
    public static let xxxl: CGFloat = 48

    public static let scale: [CGFloat] = [xxs, xs, sm, md, lg, xl, xxl, xxxl]
    public static let screenMargin: CGFloat = 20
    public static let cardPadding: CGFloat = 20
}

public enum DWRadius {
    public static let card: CGFloat = 24
    public static let control: CGFloat = 16
}

public enum DWGlassResolvedStyle: Equatable, Sendable {
    case liquidGlass
    case materialFallback
    case solidSurface
}

public enum DWGlassStyleResolver {
    public static func resolve(
        isLiquidGlassSupported: Bool,
        reduceTransparency: Bool
    ) -> DWGlassResolvedStyle {
        if reduceTransparency {
            return .solidSurface
        }
        return isLiquidGlassSupported ? .liquidGlass : .materialFallback
    }
}

private struct DWGlassModifier<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let shape: S

    func body(content: Content) -> some View {
#if compiler(>=6.2)
        if reduceTransparency {
            content
                .background(Color.dwSurface, in: shape)
                .overlay(shape.stroke(Color.dwHairline, lineWidth: 1))
        } else if #available(iOS 26.0, macOS 26.0, *) {
            content.glassEffect(.regular.tint(Color.dwSage.opacity(0.15)).interactive(), in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.25), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.08), radius: 12, y: 6)
        }
#else
        if reduceTransparency {
            content
                .background(Color.dwSurface, in: shape)
                .overlay(shape.stroke(Color.dwHairline, lineWidth: 1))
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.25), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.08), radius: 12, y: 6)
        }
#endif
    }
}

extension View {
    public func dwGlass<S: Shape>(in shape: S = Capsule()) -> some View {
        modifier(DWGlassModifier(shape: shape))
    }
}
