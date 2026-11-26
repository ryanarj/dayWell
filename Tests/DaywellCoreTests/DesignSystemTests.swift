import SwiftUI
import Testing
@testable import DaywellCore

@Suite("DW-FND-006 Design system")
struct DesignSystemTests {
    @Test("DW-FND-006 All color tokens exist with light and dark variants")
    func allColorTokensHaveLightAndDarkVariants() {
        #expect(DWColorToken.allCases.count == 11)
        for token in DWColorToken.allCases {
            let light = token.components(scheme: .light, increasedContrast: false)
            let dark = token.components(scheme: .dark, increasedContrast: false)
            #expect(light != dark, "Token \(token) should differ between light and dark mode")
            _ = token.color
        }
    }

    @Test("DW-FND-006 Primary and secondary text/background pairs meet 4.5:1 WCAG AA contrast")
    func contrastRatiosMeetWCAGAA() {
        let backgrounds: [DWColorToken] = [.canvas, .surface, .surfaceMuted]
        let foregrounds: [DWColorToken] = [.ink, .inkSoft]

        for scheme in [ColorScheme.light, ColorScheme.dark] {
            for bg in backgrounds {
                let bgRGBA = bg.components(scheme: scheme, increasedContrast: false)
                for fg in foregrounds {
                    let fgRGBA = fg.components(scheme: scheme, increasedContrast: false)
                    let ratio = fgRGBA.contrastRatio(with: bgRGBA)
                    #expect(
                        ratio >= 4.5,
                        "Expected >= 4.5 contrast for \(fg) on \(bg) in \(scheme), got \(ratio)"
                    )
                }
            }
        }

        // Primary button contrast: surface on sageDeep in light mode, canvas on sageDeep in dark mode
        let lightButtonRatio = DWColorToken.surface
            .components(scheme: .light, increasedContrast: false)
            .contrastRatio(with: DWColorToken.sageDeep.components(scheme: .light, increasedContrast: false))
        #expect(lightButtonRatio >= 4.5)

        let darkButtonRatio = DWColorToken.canvas
            .components(scheme: .dark, increasedContrast: false)
            .contrastRatio(with: DWColorToken.sageDeep.components(scheme: .dark, increasedContrast: false))
        #expect(darkButtonRatio >= 4.5)
    }

    @Test("DW-FND-006 Increase Contrast adjusts inkSoft to ink and hairline to 20% opacity")
    func increaseContrastAdjustments() {
        for scheme in [ColorScheme.light, ColorScheme.dark] {
            let highContrastInkSoft = DWColorToken.inkSoft.components(scheme: scheme, increasedContrast: true)
            let normalInk = DWColorToken.ink.components(scheme: scheme, increasedContrast: false)
            #expect(highContrastInkSoft == normalInk)

            let highContrastHairline = DWColorToken.hairline.components(scheme: scheme, increasedContrast: true)
            #expect(abs(highContrastHairline.alpha - 0.20) < 0.001)
        }
    }

    @Test("DW-FND-006 dwGlass resolves Liquid Glass, material fallback, and Reduce Transparency solid surface")
    func glassResolution() {
        #expect(
            DWGlassStyleResolver.resolve(isLiquidGlassSupported: true, reduceTransparency: false) == .liquidGlass
        )
        #expect(
            DWGlassStyleResolver.resolve(isLiquidGlassSupported: false, reduceTransparency: false) == .materialFallback
        )
        #expect(
            DWGlassStyleResolver.resolve(isLiquidGlassSupported: true, reduceTransparency: true) == .solidSurface
        )
        #expect(
            DWGlassStyleResolver.resolve(isLiquidGlassSupported: false, reduceTransparency: true) == .solidSurface
        )
    }

    @Test("DW-FND-006 Spacing, typography, and core components instantiate cleanly")
    @MainActor
    func componentsAndTokensInstantiate() {
        #expect(DWSpacing.scale == [4, 8, 12, 16, 20, 24, 32, 48])
        #expect(DWSpacing.screenMargin == 20)
        #expect(DWSpacing.cardPadding == 20)
        #expect(DWRadius.card == 24)
        #expect(DWRadius.control == 16)

        _ = Font.dwDisplay
        _ = Font.dwTitle
        _ = Font.dwHeadline
        _ = Font.dwBody
        _ = Font.dwCaption
        _ = Font.dwNumeral

        let card = DWCard(title: "Today") { Text("Content") }
        let button = DWButton("Save", style: .primary) {}
        let badge = PriorityBadge(priority: .essential)
        let empty = EmptyState(
            symbolName: "sun.horizon",
            title: "Nothing planned.",
            message: "That's allowed.",
            actionTitle: "Add a task",
            action: {}
        )

        #expect(badge.priority.displayTitle == "Essential")
        _ = (card, button, empty)
    }

    @Test("DW-TODAY-002..006 & DW-TASK-004..007 Phase 2 design components instantiate with expected labels and bounds")
    @MainActor
    func phase2ComponentsInstantiate() {
        let effort = EffortDots(effort: 3)
        #expect(effort.clampedEffort == 3)
        #expect(EffortDots(effort: 9).clampedEffort == 5)
        #expect(EffortDots(effort: 0).clampedEffort == 1)

        let sun = EnergySun(level: 4, label: "Good", supportiveLine: "A good amount of room today.")
        #expect(sun.numeralText == "4 / 5")
        #expect(abs(sun.variableFill - 0.8) < 0.001)

        var selectedLevel: Int? = 3
        let selector = EnergySelector(
            selectedLevel: Binding(
                get: { selectedLevel },
                set: { selectedLevel = $0 }
            )
        )

        let ring = ProgressRing(completedCount: 2, totalCount: 5)
        #expect(ring.summaryText == "2 of 5 done")
        #expect(!ring.summaryText.contains("%"))

        let quickAdd = QuickAddButton(action: {})
        let banner = GentleBanner(
            title: "Bring 2 unfinished tasks to today?",
            subtitle: "They'll move to today with no duplicates.",
            primaryActionTitle: "Bring to today",
            onPrimaryAction: {},
            onDismiss: {}
        )

        let row = TaskRow(
            title: "Take morning meds",
            notes: "With a glass of water",
            priority: .essential,
            effort: 2,
            isCompleted: false,
            statusCaption: "Still on your list",
            onToggleComplete: {},
            onEdit: {},
            onMoveToTomorrow: {},
            onRequestRemove: {}
        )

        #expect(row.hasActions == true)
        let rowWithoutActions = TaskRow(
            title: "Simple task",
            priority: .optional,
            effort: 1,
            isCompleted: false,
            onToggleComplete: {}
        )
        #expect(rowWithoutActions.hasActions == false)

        let toast = DWToast(message: "Moved to tomorrow", onUndo: {})
        #expect(toast.message == "Moved to tomorrow")
        #expect(toast.undoTitle == "Undo")

        _ = (selector, quickAdd, banner, row, rowWithoutActions, toast)
    }

    @Test("DW-FND-006 GentleBanner instantiates cleanly with title, message, primary action, and dismiss action")
    @MainActor
    func gentleBannerInstantiates() {
        let banner = GentleBanner(
            symbolName: "book.closed",
            title: "A moment to reflect?",
            message: "Only if you want a quiet moment with today.",
            actionTitle: "Reflect",
            onAction: {},
            onDismiss: {}
        )
        #expect(banner.title == "A moment to reflect?")
        #expect(banner.dismissTitle == "Not right now")
    }

    @Test("DW-FIX-006 GentleBanner supports custom dismiss title for error notices")
    @MainActor
    func gentleBannerCustomDismissTitle() {
        let errorBanner = GentleBanner(
            title: "Something didn't save just now. Please try again.",
            dismissTitle: "Dismiss",
            onDismiss: {}
        )
        #expect(errorBanner.title == "Something didn't save just now. Please try again.")
        #expect(errorBanner.dismissTitle == "Dismiss")
    }
}
