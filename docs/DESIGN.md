# Daywell — Design System

**Theme:** *Breathing room.* Daywell should feel like a little bit of breathing room in someone's day: warm, calm, editorial, and never clinical.

> Avoid: hospital blues, medical crosses, red badges, streak flames, confetti, dense lists, alarm-style copy.

---

## 1. Color tokens

Defined as asset-catalog colors with light and dark variants, exposed as `Color.dw*` in `DaywellCore/DesignSystem`.

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `dwCanvas` | `#F7F2E8` warm cream | `#1C1B19` warm charcoal | Screen backgrounds |
| `dwSurface` | `#FFFDF8` | `#272522` | Cards, sheets |
| `dwSurfaceMuted` | `#EFE8DA` | `#312E2A` | Grouped rows, inputs |
| `dwSage` | `#8DA88A` | `#9DB89A` | Primary accent, progress, selection |
| `dwSageDeep` | `#4E6B50` | `#C5D8C2` | Primary buttons, key actions, links |
| `dwSunlight` | `#F2C46D` | `#E8B85A` | Energy, highlights, gentle celebration |
| `dwClay` | `#D4876C` | `#E09A80` | "Essential" priority, gentle emphasis (never errors) |
| `dwLavender` | `#B7A9CC` | `#C4B8D8` | "Can wait" priority, Reflect accents |
| `dwInk` | `#2D3730` | `#EDE8DE` | Primary text |
| `dwInkSoft` | `#5F6B62` | `#B5AFA4` | Secondary text |
| `dwHairline` | `#2D3730` @ 8% | `#EDE8DE` @ 10% | Dividers, card strokes |

**Priority mapping:** Essential = `dwClay`, Optional = `dwSage`, Can wait = `dwLavender`. Every badge pairs its color with a text label (never color alone).

**Contrast:** all text/background pairs must meet WCAG AA (4.5:1 for body text). With **Increase Contrast** on, `dwInkSoft` becomes `dwInk` and hairlines become 20% opacity.

## 2. Typography

| Style | Font | Use |
| --- | --- | --- |
| `dwDisplay` | New York (serif), `.largeTitle`, semibold | Greetings ("Good morning.") |
| `dwTitle` | New York, `.title2`, semibold | Screen and card titles |
| `dwHeadline` | SF Pro, `.headline` | Row titles |
| `dwBody` | SF Pro, `.body` | Body text |
| `dwCaption` | SF Pro, `.footnote`, `dwInkSoft` | Metadata |
| `dwNumeral` | SF Pro Rounded, `.system(.title, design: .rounded)`, monospaced digits | Energy "3 / 5", counts |

- All styles are built on text styles, so they scale with **Dynamic Type up to AX5**. Layouts switch from horizontal to vertical at accessibility sizes (`ViewThatFits` / `dynamicTypeSize.isAccessibilitySize`).
- Line length is capped at about 60 characters for reflection text.

## 3. Spacing, shape, elevation

| Token | Value |
| --- | --- |
| Spacing scale | 4, 8, 12, 16, 20, 24, 32, 48 |
| Screen margin | 20 |
| Card padding | 20 |
| Card corner radius | 24 (continuous) |
| Control corner radius | 16 (continuous) / capsule |
| Card shadow | `black @ 6%`, radius 16, y 8 (light only; dark uses a hairline stroke instead) |

## 4. Materials and Liquid Glass

Liquid Glass is available on iOS 26+. Daywell supports iOS 18+, so all glass goes through one modifier:

```swift
extension View {
    @ViewBuilder
    func dwGlass<S: Shape>(in shape: S = Capsule()) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular.tint(.dwSage.opacity(0.15)).interactive(), in: shape)
        } else {
            self.background(.ultraThinMaterial, in: shape)
                .overlay(shape.stroke(.white.opacity(0.25), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.08), radius: 12, y: 6)
        }
    }
}
```

- Use glass for **floating chrome only**: quick-add button, sheet headers, the energy picker overlay. Cards stay solid `dwSurface` so they're easy to read.
- System bars (tab bar, navigation bar) pick up Liquid Glass automatically on iOS 26+ because the app is built with the iOS 27 SDK.
- With **Reduce Transparency** on, glass and material fall back to a solid `dwSurface`.

## 5. Iconography

- SF Symbols only, `.hierarchical` rendering, tinted with tokens.
- Tabs: Today `sun.horizon`, Tasks `checklist`, Prepare `bag`, Reflect `book.closed`.
- **Energy:** `sun.max` with `variableValue` = level / 5, tinted `dwSunlight`, plus `.symbolEffect(.bounce)` when it changes.

## 6. Energy copy

| Level | Label | Supportive line |
| --- | --- | --- |
| 1 | Resting | "Today is for rest. That counts." |
| 2 | Low | "Just one small thing, if anything." |
| 3 | Some | "A little room for a few things." |
| 4 | Good | "A good amount of room today." |
| 5 | Bright | "Lots of room — pace yourself kindly." |

## 7. Motion and haptics

- Default animation: `.spring(duration: 0.4, bounce: 0.2)`.
- Completing a task: the checkmark draws in, the row softly fades to completed, `sensoryFeedback(.success)`.
- Energy change: the sun fills smoothly, `sensoryFeedback(.selection)`.
- **Reduce Motion:** swap springs for opacity crossfades and turn off symbol bounces.
- No confetti and no streak animations. "All done" shows a calm illustration and the line "That's enough for today."

## 8. Voice and tone

| Instead of | Say |
| --- | --- |
| Overdue | Still on your list |
| You missed 3 tasks | Want to move these to tomorrow? |
| Productivity | Your day |
| Complete your streak! | *(never)* |
| Error: Invalid input | Let's add a short title first. |
| Delete | Remove |
| Are you sure? | Remove this task? You can't undo this. |

Principles: warm, brief, second person, no exclamation marks in prompts, never medical language.

## 9. Key components

| Component | Description |
| --- | --- |
| `DWCard` | Solid surface card, 24pt radius, 20pt padding, optional header |
| `DWButton` | Primary (sageDeep fill), secondary (surfaceMuted), quiet (text); minimum 44×44 pt |
| `PriorityBadge` | Capsule with dot + label in the priority color |
| `EffortDots` | 1–5 small dots |
| `EnergySun` | Variable-fill sun symbol + numeral + label |
| `EnergySelector` | Five tappable suns; adjustable for VoiceOver (`accessibilityAdjustableAction`) |
| `TaskRow` | Checkbox, title, priority badge, effort dots, swipe actions |
| `ProgressRing` | Sage ring, no percentages by default ("3 of 5 done") |
| `QuickAddButton` | Floating `plus` in `dwGlass(in: Circle())` |
| `EmptyState` | Small illustration + kind line + optional action |
| `GentleBanner` | Dismissible soft suggestion (bring forward, evening reflection) |

## 10. App icon

A soft sun rising over a rounded sage hill on a warm cream field. Light, dark, and tinted variants. No text, no medical symbols.
