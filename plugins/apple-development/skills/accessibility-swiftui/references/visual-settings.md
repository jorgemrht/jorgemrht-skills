# Colour, contrast and display settings

Read this to measure contrast, put labels on accent fills, define custom colours, or honour Show Borders, Reduce
Motion, Reduce Transparency and the other display settings.

## Contrast figures

Accessibility Inspector uses these WCAG AA values (HIG Accessibility,
https://developer.apple.com/design/human-interface-guidelines/accessibility):

| Text size | Weight | Minimum ratio |
|---|---|---|
| Up to 17 pt | All | 4.5:1 |
| 18 pt and up | All | 3:1 |
| All | Bold | 3:1 |

- For custom foreground and background colours, strive for 7:1, especially in small text (HIG Dark Mode,
  https://developer.apple.com/design/human-interface-guidelines/dark-mode).
- Check the minimum in light and dark. If the default palette misses it, the Increase Contrast palette must at
  least reach it (HIG Accessibility).
- Icons, borders and other non-text parts that people need: 3:1 against what is next to them. That figure comes
  from WCAG 2.2 success criterion 1.4.11, not from the HIG, which asks for enough contrast in "text and icons"
  without a ratio for icons.
- Compute the ratio with the WCAG formula, never by eye. Relative luminance L = 0.2126 R + 0.7152 G + 0.0722 B,
  each channel c = s/12.92 if s ≤ 0.04045, else ((s + 0.055)/1.055)^2.4, with s the 0–1 sRGB value; ratio =
  (L_light + 0.05)/(L_dark + 0.05).

## System accent colours as text

System accent colours are tuned for fills and tints, not for small text on the plain background. Ratios computed
with the formula from the HIG Color values (https://developer.apple.com/design/human-interface-guidelines/color):

| Colour | Default light on white | Increased contrast light on white | Default dark on black |
|---|---|---|---|
| Orange (255,141,40) | 2.31:1 | 4.55:1 (197,83,0) | 9.41:1 |
| Green (52,199,89) | 2.22:1 | 4.54:1 (0,137,50) | 10.39:1 |
| Red (255,56,60) | 3.57:1 | 4.56:1 (233,21,45) | 6.12:1 |
| Blue (0,136,255) | 3.52:1 | 4.57:1 (30,110,244) | 6.49:1 |
| Gray (142,142,147) | 3.26:1 | 5.23:1 (108,108,112) | 6.44:1 |

So `.foregroundStyle(.orange)` body text on white fails in light mode; the system passes it only with Increase
Contrast on.

| For … | Use … |
|---|---|
| Text | The `.primary` and `.secondary` styles |
| Large or bold text, symbols with labels | Accent colours |
| Fills behind white or dark text | Accent colours, after measuring the text on them in all four appearances (below) |

## Labels on accent fills

When you draw your own accent fill behind a label (a badge, a capsule, a custom prominent button), do not keep
the label white in every appearance. Under Increase Contrast in Dark the system lightens every accent, and white
text fails even 3:1 on all twelve. Ratios of white text on the twelve accent fills (red to brown), from the HIG
Color values with the formula above:

| Appearance | White text on the fill | Black text on the fill |
|---|---|---|
| Default light | 1.51 (yellow) to 5.09 (indigo) | — |
| Default dark | 1.41 (yellow) to 3.63 (purple) | — |
| Increased contrast light | 4.54 to 6.12: every fill passes 4.5:1 | — |
| Increased contrast dark | 1.32 (yellow) to 2.94 (red): every fill fails | 7.15 to 15.85 |

- Switch the label to a dark colour in Dark with Increase Contrast. A colour asset does it without code: white in
  Any, Dark and Any High Contrast, black in Dark High Contrast. Do not count on the system
  for it: in the HIG Color example the Notes Done button's checkmark turns black under Increase Contrast, but a
  `.borderedProminent` or `.glassProminent` button tinted indigo keeps its white symbol in Dark with Increase Contrast,
  at 2.13:1 and 2.20:1 (iOS 27.3 simulator). Set the label's colour there too.
- Without Increase Contrast, white small text reaches 4.5:1 only on indigo in light. On yellow, orange, green,
  mint, teal and cyan, white fails even 3:1 in both default appearances: give those fills a dark label. On red,
  blue, indigo, purple, pink and brown, white passes 3:1 in both, so it suits bold text or text from 18 pt.

```swift
@Environment(\.colorScheme) private var colorScheme
@Environment(\.colorSchemeContrast) private var contrast

Text("New")
    .font(.caption.bold())                 // bold: 3:1 applies; white on indigo is 5.09, 3.51, 6.12
    .padding(.horizontal, 6)
    .foregroundStyle(colorScheme == .dark && contrast == .increased ? .black : .white)   // 9.84, not 2.13
    .background(.indigo, in: .capsule)
```

## Four appearances

- Give every custom colour light, dark, and an increased contrast option for each: four values (HIG Color ›
  *supply light and dark variants, and an increased contrast option for each variant*).
- Define them in the asset catalog (Appearances: Any, Dark; check High Contrast) and refer to them by generated
  symbol, for example `Color(.brandAccent)`.
- System colours already carry all four (HIG Accessibility › *Prefer system-defined colors*).
- Read `@Environment(\.colorSchemeContrast)` only for things a colour asset cannot express, such as a thicker
  stroke under Increase Contrast.
- A dark interface stays dark through every task: no bright flash (a white transition, launch screen, image
  placeholder or web content), since even short flashes hurt people with light sensitivity; and measure contrast
  in dark as well as light, grey text on black above all, a common miss
  ([Dark Interface evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/dark-interface-evaluation-criteria)).

## Not colour alone

- Pair every colour that carries meaning with a shape, symbol or text: a checkmark and an X, not only green and
  red (HIG Accessibility › *Convey information with more than color alone*).
- When `@Environment(\.accessibilityDifferentiateWithoutColor)` is true, add the extra cue even where your
  default design relies on colour, for example symbols in a chart legend. Treat the setting as the fallback, not
  the fix: Apple's criteria want the default design to carry meaning without colour alone
  ([Differentiate Without Color Alone evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/differentiate-without-color-alone-evaluation-criteria)).
- For categories told apart by colour (chart series, legend swatches, status fills), write a `ShapeStyle` that
  adds a pattern only under the setting, so every view that uses the style switches by itself (it reaches a
  chart's marks and its legend). Give each category its own pattern (dots, stripes, checks):

```swift
/// The colour, plus a dot pattern when Differentiate Without Color is on.
struct Dotted<Base: ShapeStyle>: ShapeStyle {
    var base: Base

    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        guard environment.accessibilityDifferentiateWithoutColor else { return AnyShapeStyle(base) }
        let tile = Image(size: CGSize(width: 8, height: 8)) { context in
            context.fill(Path(CGRect(x: 0, y: 0, width: 8, height: 8)), with: .style(base))
            context.fill(Path(ellipseIn: CGRect(x: 2.5, y: 2.5, width: 3, height: 3)),
                         with: .color(.black.opacity(0.35)))
        }
        return AnyShapeStyle(ImagePaint(image: tile))
    }
}

// Circle().fill(Dotted(base: Color.indigo))
```

## Show Borders

- `@Environment(\.accessibilityShowBorders)` is true when the person wants visible edges on interactive elements.
  Borderless custom controls then draw a clear edge
  (https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityshowborders):

```swift
@Environment(\.accessibilityShowBorders) private var showBorders

Label("Archive", systemImage: "archivebox")
    .padding(8)
    .overlay {
        if showBorders {
            RoundedRectangle(cornerRadius: 8).stroke(.secondary)
        }
    }
```

- It replaces `accessibilityShowButtonShapes`, which the SDK marks as renamed to `accessibilityShowBorders`.
  Apple's testing article still calls the iOS setting Button Shapes; on macOS 27 it is a setting of its own.
- Do not count on the system for icon-only buttons: with the setting on, iOS gives a text button a shape but
  draws no edge for an icon-only `Button` with `.borderless` or `.plain`. Give such a button its own edge when
  `showBorders` is true, as above.

## Reduce Motion

When `@Environment(\.accessibilityReduceMotion)` is true, follow HIG Accessibility › *Be cautious with
fast-moving and blinking animations*:

- reduce automatic and repeating animation, including zooming, scaling and peripheral motion;
- tighten springs to reduce bounce;
- track animations directly with the person's gestures;
- avoid animating depth changes on the z-axis;
- replace transitions along x, y and z with fades;
- avoid animating into and out of blurs.

Apple's [Reduced Motion evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/reduced-motion-evaluation-criteria)
add, for the same setting:

- turn off or change depth simulation: parallax (an offset in `visualEffect` or `scrollTransition` that follows
  the scroll position), animated blur and depth of field;
- turn off or change spinning and vortex effects, and motion on several axes or at several speeds at once;
- stop carousels that advance by themselves and other ongoing motion, or give them a control to stop it;
- stop animation that is only decoration;
- keep motion that carries meaning, as a dissolve, a highlight fade or a colour shift.

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion

content
    .transition(reduceMotion ? .opacity : .move(edge: .trailing))
    .animation(reduceMotion ? .smooth(duration: 0.2) : .bouncy, value: isExpanded)

headerImage
    .visualEffect { [reduceMotion] content, proxy in
        content.offset(y: reduceMotion ? 0 : -proxy.frame(in: .scrollView).minY * 0.2)   // parallax
    }

TabView(selection: $selection) { … }
    .task(id: reduceMotion) {
        guard !reduceMotion, !slides.isEmpty else { return }   // no auto-advance under Reduce Motion
        while true {
            do {
                try await Task.sleep(for: .seconds(5))
            } catch {
                return                       // cancelled: the setting turned on or the view left
            }
            selection = (selection + 1) % slides.count
        }
    }
```

- Stop the loop when the sleep throws. Turning Reduce Motion on changes the task's `id`, so SwiftUI cancels it
  and `Task.sleep` throws at once; with `try?` the loop swallows that and advances one more slide, the very
  motion the setting asks to stop.
- Keep feedback: a short fade still tells the person something changed. Use `nil` animation only where no calm
  alternative exists; removing every animation hurts understanding too (the criteria above).
- Never make motion the only carrier of important information; supplement it with haptics or audio, and do not
  make people wait for an animation to finish (HIG Motion › *Make motion optional*, *Let people cancel motion*,
  https://developer.apple.com/design/human-interface-guidelines/motion).
- **Phase and keyframe animators.** `phaseAnimator(_:content:animation:)` without a trigger cycles continuously
  and has no off switch (https://developer.apple.com/documentation/swiftui/phaseanimator). Under Reduce Motion use
  the `trigger:` variant, a single phase or a still view. `keyframeAnimator` has a `repeating:` parameter; pass
  `!reduceMotion`.
- **`TimelineView(.animation)`** redraws every frame and never stops by itself. Pass `paused: reduceMotion` (with
  any other condition, such as `|| !isRecording`): a paused schedule stops generating updates
  ([animation(minimumInterval:paused:)](https://developer.apple.com/documentation/swiftui/timelineschedule/animation(minimuminterval:paused:))),
  so the view holds its last frame; draw a still version if that frame does not read well.

```swift
TimelineView(.animation(paused: reduceMotion)) { context in
    Waveform(phase: context.date.timeIntervalSinceReferenceDate)
}
```
- **Animated images and video.** Honour `accessibilityPlayAnimatedImages` and `accessibilityDimFlashingLights`
  (HIG Accessibility › Cognitive). Do not autoplay video or audio without controls to start and stop it; before
  autoplaying video, read the Auto-Play Video Previews setting, `UIAccessibility.isVideoAutoplayEnabled`, and
  follow `UIAccessibility.videoAutoplayStatusDidChangeNotification`. Both are UIKit (iOS, iPadOS, Mac Catalyst,
  tvOS, visionOS): SwiftUI has no environment value for the setting, and macOS and watchOS have no API for it.

## Prefer Cross-Fade Transitions (26.4)

- `accessibilityPrefersCrossFadeTransitions` (from the 26.4 releases) is true when Reduce Motion and Prefer
  Cross-Fade Transitions are both on: avoid slide animations and cross-fade instead, including slides you kept
  under Reduce Motion alone
  (https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityprefersCrossFadeTransitions).
- It is settable, so previews and tests can force it.

## Reduce Transparency

- When `@Environment(\.accessibilityReduceTransparency)` is true, replace custom translucent backgrounds with
  opaque ones.
- Leave Liquid Glass (`glassEffect`, the glass button styles) as it is, with no opaque fallback: its regular and
  clear variants can change when people reduce transparency, increase contrast or choose a preferred Liquid Glass
  look in Settings (HIG Materials, https://developer.apple.com/design/human-interface-guidelines/materials).
- Test custom glass, colours and animations with each of those settings and with Reduce Motion
  ([Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)),
  and dark mode with Increase Contrast and Reduce Transparency, separately and together (HIG Dark Mode).
- iPhone Duo's vertical bar has no scroll edge effect or background of its own. With Reduce Transparency on, each
  item's glass turns opaque, but an item that hides its shared background has nothing behind it. A custom view you let
  into it (`axisBehavior(.verticalPreferred)`) must stay legible on its own: check it over light, dark and busy
  content, with Reduce Transparency and with Increase Contrast. A standard `Button` or `Menu` with a symbol is drawn
  by the system (`interface-swiftui`, `references/vertical-bar.md`).

## Reduce Bright Effects (26.4)

- `@Environment(\.accessibilityReduceHighlightingEffects)` (from the 26.4 releases) reflects Reduce Bright
  Effects. When true, draw custom controls so they minimize highlighting and flashing: no bright glow on press,
  no flashing selection
  (https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityreducehighlightingeffects).

## Bold Text

- System text styles follow Bold Text on their own. Read `@Environment(\.legibilityWeight)` only for custom fonts
  or drawn strokes that must thicken; with system styles it changes nothing you need to handle (HIG Typography ›
  *Implement accessibility features for custom fonts*).

## Invert Colors

- `accessibilityInvertColors` reflects Invert Colors. Apply `.accessibilityIgnoresInvertColors()` to photos,
  video and other media so Smart Invert leaves them as they are, then check the screen with the setting on.
- Check colours that carry meaning under Smart Invert: a red Delete button can invert to green (Dark Interface
  evaluation criteria). Apple accepts Smart Invert as a dark interface only as a last resort.

See also `dynamic-type.md`, `testing.md` and `interface-swiftui` (Liquid Glass).
