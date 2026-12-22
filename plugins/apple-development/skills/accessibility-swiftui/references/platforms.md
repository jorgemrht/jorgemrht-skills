# Platform differences

Read this when the target includes watchOS, tvOS, visionOS or Mac Catalyst, or for the Mac's focus, keyboard and
audits; the rules in SKILL.md hold on every platform, and this file lists only what changes.

## Control size and text size

From HIG Accessibility (https://developer.apple.com/design/human-interface-guidelines/accessibility):

| Platform | Default control size | Minimum control size | Default text | Minimum text |
|---|---|---|---|---|
| iOS, iPadOS | 44×44 pt | 28×28 pt | 17 pt | 11 pt |
| macOS | 28×28 pt | 20×20 pt | 13 pt | 10 pt |
| tvOS | 66×66 pt | 56×56 pt | 29 pt | 23 pt |
| visionOS | 60×60 pt | 28×28 pt | 17 pt | 12 pt |
| watchOS | 44×44 pt | 28×28 pt | 16 pt | 12 pt |

- HIG Buttons asks for a hit region of at least 44×44 pt, and 60×60 pt in visionOS
  (https://developer.apple.com/design/human-interface-guidelines/buttons).
- Treat a control below the default as P1 and below the minimum as P0 when it is the only way to do a task
  (Apple gives the sizes, not this severity).
- Text enlargement: at least 200 %, or 140 % in watchOS apps (HIG Accessibility).
- macOS does not support Dynamic Type (HIG Typography,
  https://developer.apple.com/design/human-interface-guidelines/typography); still use text styles there for a
  consistent hierarchy, and keep custom text at or above the macOS sizes in the table above.

## iOS and iPadOS

- The baseline of SKILL.md.
- iPadOS adds keyboard focus: let Full Keyboard Access reach buttons, toggles and other controls, and add focus
  support only for content elements such as list items, text fields and search fields (HIG Focus and selection,
  https://developer.apple.com/design/human-interface-guidelines/focus-and-selection; HIG Keyboards,
  https://developer.apple.com/design/human-interface-guidelines/keyboards).
- Assistive Access is an iOS and iPadOS feature: see [assistive-access.md](assistive-access.md).

## macOS

- Full Keyboard Access reaches every control; as on iPadOS, make content elements focusable, not controls (HIG
  Focus and selection). Keep the standard keyboard shortcuts working and give custom commands a
  `keyboardShortcut` (HIG Keyboards). Escape and Return in sheets, and controls that appear only on hover:
  [input.md](input.md).
- `focusSection()` exists on macOS and tvOS only: use it to steer directional focus between groups, with a frame
  that covers the area focus comes from (tvOS below). Focus for custom views, `onKeyPress`, `onExitCommand`
  (Escape) and `defaultFocus`: [input.md](input.md).
- VoiceOver turns on and off with Command-F5
  (https://developer.apple.com/documentation/accessibility/performing-accessibility-testing-for-your-app).
- Show Borders: macOS 27 and later have a dedicated Show Borders setting; `accessibilityShowBorders` reads it
  (https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityshowborders).
- `accessibilityPrefersCrossFadeTransitions` on macOS returns only whether Reduce Motion is on
  (https://developer.apple.com/documentation/swiftui/environmentvalues/accessibilityprefersCrossFadeTransitions).
- Audits on macOS check Element description, Hit region, Contrast and Element detection, plus Parent/child and
  Action; Dynamic Type, Clipped text and Traits are iOS, watchOS and tvOS audits
  (https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app).
- The Mac runs everything else in this skill (Simulator is not involved): test VoiceOver, Voice Control, Switch
  Control and Full Keyboard Access on the Mac itself.
- Give a menu bar extra a titled initializer, `MenuBarExtra("Downloads", systemImage: "arrow.down.circle") { … }`:
  the menu bar shows the image and the accessibility system uses the title
  ([its page](https://developer.apple.com/documentation/swiftui/menubarextra/init(_:systemimage:content:))).

## Mac Catalyst

- The views are iOS SwiftUI running on the Mac. Apply the iOS rules for semantics and the macOS rules for
  keyboard, focus and control size, since people use a pointer and a keyboard.
- In `XCUIAccessibilityAuditTypes.h` the macOS audit types (`action`, `parentChild`) sit under
  `TARGET_OS_OSX || TARGET_OS_MACCATALYST`, but the iOS branch comes first and Mac Catalyst also defines
  `TARGET_OS_IOS`: in a Catalyst UI test `.dynamicType`, `.textClipped` and `.trait` compile and `.action` and
  `.parentChild` do not.

## watchOS

- Default control 44×44 pt, minimum 28×28 pt; text enlargement of at least 140 %.
- `accessibilityPrefersCrossFadeTransitions` is always false on watchOS; read `accessibilityReduceMotion` for
  motion choices.
- Avoid custom gestures that conflict with system ones such as the edge swipe (HIG Gestures,
  https://developer.apple.com/design/human-interface-guidelines/gestures).
- People cannot connect a keyboard to Apple Watch (HIG Keyboards), so there is no Full Keyboard Access to test.
- **A custom Digital Crown control takes focus first.** A focused view with the edit interaction takes input from
  the Crown ([edit](https://developer.apple.com/documentation/swiftui/focusinteractions/edit)), so write
  `.focusable()` and then `.digitalCrownRotation(…)`, in the order of Apple's examples
  ([digitalCrownRotation(_:)](https://developer.apple.com/documentation/swiftui/view/digitalcrownrotation(_:))).
  The other order, or no `focusable()`, compiles and the Crown then does nothing, even after a tap (watchOS 27.3 simulator).
  The `detent:` form settles on multiples of `by:` and takes integer values too. Like any custom value control,
  give it a label, a value and an adjustable action (SKILL.md, Gestures and custom controls):

```swift
@State private var level = 50

Text(level, format: .percent)
    .focusable()                                       // the Crown goes to the focused view
    .digitalCrownRotation(detent: $level, from: 0, through: 100, by: 5)
    .accessibilityLabel("Volume")
    .accessibilityValue(Text(level, format: .percent))
    .accessibilityAdjustableAction { direction in
        switch direction {
        case .increment: level = min(level + 5, 100)
        case .decrement: level = max(level - 5, 0)
        @unknown default: break
        }
    }
```

- Audits: the same seven types as iOS.

## tvOS

- Focus is the only way to reach things: people move with the remote, a game controller or arrow keys, so every
  element must be able to take focus (HIG Focus and selection). An element that cannot take focus is P0 when it
  holds a task.
- Rely on the system focus effects; avoid moving focus without the person's input; supply art for the larger
  focused size (HIG Focus and selection).
- Avoid a free pointer for menus and navigation (HIG Focus and selection).
- Default control 66×66 pt, minimum 56×56 pt; default text 29 pt, minimum 23 pt.
- Text size: support the largest Dynamic Type size, scaling the smallest text as far as the layout stays usable
  and keeping titles larger than descriptions
  ([Larger Text evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/larger-text-evaluation-criteria)).
  Use text styles, no fixed width around text, and fewer items per shelf at accessibility sizes so titles keep
  room (the example below).
- **Focus moves by geometry.** From the focused item, focus looks for the nearest focusable view in a straight line
  in the direction of the swipe; when nothing lies on that line, the move can fail or jump far, to the tab bar.
  `focusSection()` makes a container's frame a target that hands focus to its nearest child in the direction of
  travel ([focusSection()](https://developer.apple.com/documentation/swiftui/view/focussection())), so the
  section's frame must cover the area focus comes from: give a header whose buttons sit at the leading edge
  `.frame(maxWidth: .infinity, alignment: .leading)` before `.focusSection()`, and give each shelf its own
  section, so moving down from the last column of a long shelf still reaches a shorter one. A section without
  focusable children does nothing.
- **Lockups.** Build a poster as a `Button` with `.buttonStyle(.borderless)` whose label is an `Image` followed by
  a `Text`, not a `Label`, which lays out in a row: the style lifts the first image with the system focus effect
  and moves the title out of its way. To lift another subview (a symbol with its background, custom artwork),
  give it `.hoverEffect(.highlight)`. For lockups dense with text use `.buttonStyle(.card)` (tvOS only), which
  adds a platter and no padding. Put the style once on the shelf, and `.scrollClipDisabled()` on its scroll view
  so the focused lockup can grow past it
  ([borderless](https://developer.apple.com/documentation/swiftui/primitivebuttonstyle/borderless),
  [card](https://developer.apple.com/documentation/swiftui/primitivebuttonstyle/card),
  [Creating a tvOS media catalog app in SwiftUI](https://developer.apple.com/documentation/swiftui/creating-a-tvos-media-catalog-app-in-swiftui)).
  Do not imitate a lockup with a `.focusable()` view and `scaleEffect`: a `Button` also brings the label, trait
  and action.

```swift
@Environment(\.dynamicTypeSize) private var dynamicTypeSize

VStack(alignment: .leading) {                         // header
    Text(featured.title).font(.title)
    Button("Play", systemImage: "play.fill") { play(featured) }
}
.frame(maxWidth: .infinity, alignment: .leading)      // the section spans the screen…
.focusSection()                                       // …so Up from any column lands here

ScrollView(.horizontal) {                             // shelf
    LazyHStack(spacing: 40) {
        ForEach(posters) { poster in
            Button { play(poster) } label: {
                Image(poster.imageName)               // the style lifts the first image
                    .resizable()
                    .aspectRatio(2 / 3, contentMode: .fit)
                    .containerRelativeFrame(.horizontal,
                                            count: dynamicTypeSize.isAccessibilitySize ? 4 : 6,
                                            spacing: 40)
                Text(poster.title)                    // a separate Text, not a Label
            }
        }
    }
}
.scrollClipDisabled()                                 // the focused poster grows past the shelf
.buttonStyle(.borderless)                             // one style for the whole shelf
.focusSection()                                       // one section per shelf
```

- Custom views take focus as [input.md](input.md) describes (Full Keyboard Access and keyboard focus), and
  `defaultFocus(…, priority: .userInitiated)` lands on a shelf's or a sidebar's selection each time focus enters
  it. The Menu button and remote swipes reach a focused view through `onExitCommand` and `onMoveCommand` (same
  section).
- Audits: the same seven types as iOS.
- UI tests: `tap()` is unavailable on tvOS; move focus with `XCUIRemote.shared.press(.down)` and
  `press(.select)`, then check `hasFocus`. Apple's `device-interaction` drives a running tvOS app with remote
  presses (`r down`, `r select`) and marks the focused element.

## visionOS

- People target with their eyes and act with an indirect pinch, or touch directly when content is within reach
  (HIG Gestures; HIG Eyes, https://developer.apple.com/design/human-interface-guidelines/eyes). The system shows a
  hover effect where people look; that is not the focus system, which visionOS also has for keyboards and game
  controllers.
- Give interactive items a rounded shape and space around them, and give a component made of several views one
  containing shape the system can highlight: `.contentShape(.hoverEffect, …)` with `.hoverEffect()` (HIG Eyes).
- `onHover` sees a pointer, never the eyes: a control revealed only through `onHover` never appears for someone
  looking at it. Reveal it with a hover effect and keep a named action ([input.md](input.md), Voice Control).
- Spacing: a margin of at least 16 pt around each interactive item, or centres at least 60 pt apart (HIG Eyes); a
  button of 60 pt or more gets 4 pt of padding so hover effects do not overlap (HIG Buttons).
- Default control 60×60 pt, minimum 28×28 pt.
- With VoiceOver on, custom gestures receive no hand input by default unless the person turns on Direct Gesture
  mode; give every custom gesture an accessible alternative (HIG VoiceOver,
  https://developer.apple.com/design/human-interface-guidelines/voiceover). `accessibilityDirectTouch` marks an area
  that passes touches through.
- Comfort: keep content in the field of view, slow down motion in peripheral vision, avoid head-anchored content;
  when `accessibilityPrefersHeadAnchorAlternative` (visionOS only) is true, use world anchors or other alternatives
  for head-anchored UI (HIG Accessibility; its documentation page). Avoid sustained oscillation, above all near
  0.2 Hz, and relocate an object with a fade out and in when the movement itself tells nothing (HIG Motion ›
  visionOS, https://developer.apple.com/design/human-interface-guidelines/motion).
- Pointer Control (hand and head) and Zoom are system features to test with (HIG Accessibility).
- Audits: `performAccessibilityAudit(for:_:)` and `XCUIDevice.voiceOverService` are declared in the XRSimulator
  SDK. Its header gives visionOS no explicit availability for the audit; it is inherited from iOS. The
  Dynamic Type, Clipped text and Traits types sit under `TARGET_OS_IOS || TARGET_OS_TV || TARGET_OS_WATCH ||
  TARGET_OS_SIMULATOR`, and on visionOS `TARGET_OS_IOS` is 0: `.dynamicType`, `.textClipped` and `.trait` compile
  for the simulator but not for a device build.

## Availability that differs (27.2 and 27.3 SDKs)

Availability as the 27.2 and 27.3 SDK interfaces of each platform declare it (iPhoneSimulator, MacOSX,
WatchSimulator, AppleTVSimulator, XRSimulator); confirm on a newer SDK before relying on it.

| API | Where |
|---|---|
| `AssistiveAccess` scene, `assistiveAccessNavigationIcon` | Compile on every platform; used only on iOS and iPadOS (the scene's documentation) |
| `accessibilityAssistiveAccessEnabled` | Every platform; only meaningful where Assistive Access exists |
| `focusSection()` | macOS and tvOS |
| `onExitCommand`, `onMoveCommand` | macOS and tvOS; not iOS, Mac Catalyst or visionOS (27.3 SDKs) |
| `onKeyPress` | Every platform but watchOS (27.3 SDKs) |
| `PrimitiveButtonStyle.card` | tvOS only (27.3 SDKs) |
| `digitalCrownRotation` | watchOS only (27.3 SDKs) |
| `hoverEffect(in:isEnabled:body:)`, `hoverEffectGroup()` | visionOS only (27.3 SDKs) |
| `pickerStyle(.tabs)` (27) | iOS, macOS, tvOS and visionOS; unavailable on watchOS (27.3 SDKs) |
| `accessibilityPrefersHeadAnchorAlternative` | visionOS only |
| `accessibilityShowsLargeContentViewer` | Declared for iOS, macOS, tvOS and watchOS (and visionOS by inheritance); Apple describes it for bars that cannot grow, such as the iOS tab bar |
| `XCUIVoiceOverService.moveIn()` / `moveOut()` | iOS and macOS; the rest of the service is on every platform |
| `performAccessibilityAudit(for:_:)` | Every platform's XCUIAutomation; audit types differ as listed above |

The recent accessibility APIs this skill uses are declared for iOS, macOS, tvOS, watchOS and visionOS:
`accessibilityDefaultFocus` and `accessibilityScrollStatus` from the 26 releases,
`accessibilityPrefersCrossFadeTransitions` and `accessibilityReduceHighlightingEffects` from 26.4, and the
`AccessibilityRotorContent` conformances of `TupleContent` and `Optional` from 27. `accessibilityShowBorders`, the
new name of `accessibilityShowButtonShapes`, is on all five as well.

See also `input.md`, `testing.md`, `focus-and-announcements.md` and `interface-swiftui` (platform differences).
