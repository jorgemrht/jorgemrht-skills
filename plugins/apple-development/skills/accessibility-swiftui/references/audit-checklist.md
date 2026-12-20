# Audit checklist

Read this when asked to review a view, a screen or an app for accessibility, or whether an app can claim an
Accessibility Nutrition Label; for a view you just wrote, a pass over the SKILL.md rules is enough. Open the
references linked below only for the findings that need them.

## Scope, evidence and order of findings

1. Scope: list the screens and states in scope, and the platforms the target ships on.
2. Read the code with this checklist. For each item, note pass, finding or not checked.
3. Check at run time what you can: Accessibility Inspector, the accessibility tree through `device-interaction`,
   a UI test audit, `XCUIVoiceOverService`. Name the tool in the evidence.
4. Write the findings in the format of SKILL.md › Audit findings and severity, most severe first, then a short
   list of what was not checked and why (for example "VoiceOver on a device: no device available").
5. Propose fixes in the code; when you change it, re-run the check that found the problem.

## Severity

- P0 blocks a task or loses content for someone: unnamed control, gesture-only action, invisible control still
  focusable, focus trapped or unreachable (tvOS), text clipped at large sizes, essential text below its contrast
  minimum.
- P1 makes it slow, misleading or tiring: wrong or missing trait, double reading, type in the label, hit region
  under the platform default, no headings, motion not reduced, state shown by colour alone, custom colour without
  its Increase Contrast variant.
- P2 is polish: verbosity, hints, input labels, rotors, reading order details, 7:1 where 4.5:1 already passes.
- When unsure between two levels, take the higher one and say why.
- Soft-deprecated accessibility modifiers (`.accessibility(label:)`, `.accessibility(hidden:)`,
  `.accessibility(addTraits:)`, `sizeCategory`) carry no severity: follow Apple's `swiftui-specialist` (soft
  deprecation). In a review, point them out as informational with the new name (`accessibilityLabel(_:)`,
  `dynamicTypeSize`); during feature work keep them and offer to migrate.

## Semantics ([semantics.md](semantics.md))

- [ ] Every interactive element is a system control or has a label, the right traits and an action. (P0 if not)
- [ ] Labels name the purpose, without the type, localized. (P1)
- [ ] Each label makes sense alone (no "Learn more"); repeated row buttons name their item. (P1)
- [ ] No empty label or control title; conditional labels use `isEnabled:`. (P0 when the result is an unnamed control)
- [ ] `accessibilityValue` only where it differs from the label; nothing read twice. (P1)
- [ ] Visually hidden controls are removed or `accessibilityHidden` and not hit-testable. (P0 when focusable)
- [ ] Decorative images hidden; meaningful images and indicators described. (P1, P0 if the image is the content)
- [ ] Rows combined; custom controls are one element with label, value and adjustable action or representation. (P1)
- [ ] Section titles are headings. (P1)
- [ ] Every gesture has a button or a named action. (P0 if the gesture is the only way)
- [ ] Custom rotors for long, structured content where useful. (P2)

## Focus and announcements ([focus-and-announcements.md](focus-and-announcements.md))

- [ ] First focus lands on the most important element (`accessibilityDefaultFocus`). (P2, P1 on busy screens)
- [ ] Results away from focus are announced, once, short. (P1)
- [ ] Custom overlays: `.isModal`, `.escape`, a close button, focus in and back. (P0 if focus escapes or is trapped)
- [ ] No content that disappears on a timer without another way to reach it. (P1)

## Text size ([dynamic-type.md](dynamic-type.md))

- [ ] Text styles or scaling custom fonts (`custom(_:size:)`, better with `relativeTo:`) everywhere; fixed sizes
      only where growth is impossible, with Large Content Viewer. (P1)
- [ ] No fixed heights around text; nothing clipped or overlapping at the largest size. (P0 if content is lost)
- [ ] Layout stacks at accessibility sizes; primary element first. (P1)
- [ ] Sizes and spacing next to text use `@ScaledMetric`. (P2)

## Colour and display settings ([visual-settings.md](visual-settings.md))

- [ ] Text contrast at least 4.5:1 (up to 17 pt) or 3:1 (18 pt and up, or bold) in light and dark, computed with
      the formula or read in the Inspector. (P0 for essential text, P1 otherwise)
- [ ] Labels on custom accent fills measured in all four appearances; no white label in Dark with Increase
      Contrast. (P0 for essential text, P1 otherwise)
- [ ] Custom colours have four appearances. (P1)
- [ ] 7:1 for small text in custom colours. (P2)
- [ ] State never shown by colour alone; Differentiate Without Color honoured. (P1)
- [ ] Borderless custom controls respond to `accessibilityShowBorders`. (P1)
- [ ] Reduce Motion: no zoom, scale, peripheral motion, slides or blur animations; no parallax, spinning or
      motion on several axes; carousels stop advancing; cross-fade when preferred; continuous animators and
      `TimelineView(.animation)` stop. (P1)
- [ ] Dark appearance stays dark: no bright flash in transitions, launch or placeholders. (P1)
- [ ] Reduce Transparency, Reduce Bright Effects, Invert Colors checked on custom drawing. (P2)

## Input ([input.md](input.md), [platforms.md](platforms.md))

- [ ] Hit regions at least the platform default; never below the platform minimum. (P1, P0 below the minimum)
- [ ] Spacing about 12 pt around bezelled and 24 pt around borderless controls. (P2)
- [ ] Voice Control names match visible text; input labels where people would say something else. (P2)
- [ ] Controls revealed on hover or swipe also exist as a named action or menu item. (P0 if that is the only way)
- [ ] Full Keyboard Access reaches every control; focus order logical. (P0 if a task is unreachable)
- [ ] Custom views take the right keyboard focus: `.focusable(interactions: .activate)` when button-like,
      `.focusable()` only when they take keys or the Crown; key handlers sit on a focusable view. (P2, P0 if a task
      is unreachable)
- [ ] tvOS: every element can take focus; system focus effects (lockups on `Button`); each header and shelf a
      focus section whose frame covers the area focus comes from. (P0 if a task is unreachable)
- [ ] visionOS: rounded hover shapes, one containing shape per compound control, gesture alternatives; no control
      revealed only through `onHover`. (P1, P0 if that control is the only way)

## Assistive Access, iOS and iPadOS ([assistive-access.md](assistive-access.md))

- [ ] If the app opts in, the right key with the scene or with a full-screen adaptive UI. (P1)
- [ ] Destructive actions confirmed twice; no edge-swipe-only navigation. (P1)

## Tests ([testing.md](testing.md))

- [ ] A UI test audits each main screen and state. (P2 to add; report missing coverage)
- [ ] Audit filters are narrow and tracked. (P1 if a filter hides everything)

## Accessibility Nutrition Labels

When asked whether an app can claim a feature in its Accessibility Nutrition Labels (App Store Connect;
[overview](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels)
and one evaluation criteria page per feature, linked from it):

- Judge each device the app supports on its own (iPhone, iPad, Mac, Apple TV, Apple Vision Pro, Apple Watch):
  the product page shows the labels for the device it is viewed on, and support can differ between them.
- Claim a feature only when people can complete every common task with it: the app's primary functions, first
  launch and onboarding, login (account creation and password reset included), purchase and settings. Include
  empty and loading states and tasks started from a notification or a widget; uncommon tasks do not count.
- Report a matrix per device: common tasks down, features across, each cell pass, fail (with the finding) or
  not checked.

| Feature | Claim it when … | Not offered on |
|---|---|---|
| VoiceOver | Every common task works with VoiceOver alone: each element reachable, labelled and in order, labels that make sense alone, the reading position kept when content refreshes, focus moved into modals and escape closing them | — |
| Voice Control | Every common task works by voice alone: each control has a name that matches its visible text or a number; gestures and controls revealed on hover or swipe have an action or a menu | Apple TV, Apple Watch |
| Larger Text | Text grows to at least 200 % or the system maximum (watchOS: the largest Dynamic Type size; tvOS: the largest size); Zoom and Hover Text do not count; text truncated in a list is readable in full elsewhere | Mac |
| Dark Interface | The interface is dark, by default or through Dark Mode or an app setting, through every task with no bright flashes; Smart Invert only as a last resort | — |
| Differentiate Without Color Alone | No common task relies on colour alone; a setting is a stop-gap | — |
| Sufficient Contrast | The common tasks meet the minimums by default (4.5:1 for most text; 3:1 is the usual figure for controls and states); otherwise, with Apple's frameworks, Increase Contrast must reach them | — |
| Reduced Motion | The motion listed in [visual-settings.md](visual-settings.md), Reduce Motion, changes under the setting | — |
| Captions, Audio Descriptions | The app has video or audio content (media playback is outside this skill) | — |

## Known wrong advice

Common advice that Apple's pages and the 27.2 and 27.3 SDKs contradict, and what holds instead:

| Claim seen | What holds |
|---|---|
| `.orange` text on white passes 7:1 | It is 2.31:1 (HIG Color values, WCAG formula); the Increase Contrast orange reaches 4.55:1 |
| Read Reduce Motion with `UIAccessibility.isReduceMotionEnabled` in SwiftUI | Use `@Environment(\.accessibilityReduceMotion)`, which updates the view when the setting changes |
| `.font(.system(size: 24))` as the accessible example | Fixed sizes do not scale; use a text style or `relativeTo:` |
| 8 pt between controls is enough | HIG: about 12 pt with a bezel, about 24 pt without |
| `accessibilityShowButtonShapes` | Renamed to `accessibilityShowBorders` in the SDK |
| `accessibilityDefaultFocus` from iOS 17 | From the 26 releases; set it as a modifier, no `onAppear` needed |
| Previews can set only `dynamicTypeSize` and `colorScheme` | `legibilityWeight` and `accessibilityPrefersCrossFadeTransitions` are settable too |
| The Hit region audit flags anything under 44×44 pt | Apple only says "too small"; the threshold is not published |
| `#available` fallbacks for every API after iOS 15 | The baseline is 27; use the APIs directly |
| `withAnimation(reduceMotion ? nil : .spring())` everywhere | HIG asks for calmer alternatives (fades, tighter springs), not for removing all feedback |
| `.frame(minWidth: 44, minHeight: 44)` always | Valid, but it moves the layout; grow the `contentShape` when the design must stay (not on a macOS `Button`: see `input.md`) |
| `if assistiveAccessEnabled { SimplifiedView() } else { FullView() }` | Apple reserves the environment value for small adjustments; a simplified UI uses the `AssistiveAccess` scene and `UISupportsAssistiveAccess` |
| Return focus after a delay with `Task.sleep` | Timing-dependent; use `AccessibilityFocusState` or `accessibilityDefaultFocus` and verify |
| Set `fontWeight` from `legibilityWeight` by hand | System text styles follow Bold Text already; only custom fonts need it |
| Loop over hittable elements asserting a non-empty label | `performAccessibilityAudit(for: .sufficientElementDescription)` does this |
| `XCUIVoiceOverService` is beta | The 27.2 header does not mark it beta |
| 3:1 for icons comes from the HIG | It comes from WCAG 2.2 success criterion 1.4.11 |
| `.accessibilityAddTraits(.adjustable)` | SwiftUI has no such trait; `accessibilityAdjustableAction` makes the element adjustable |
| A `switch` over the adjustment direction with only `.increment` and `.decrement` | An error in Swift 6: the enum is not frozen, so add `@unknown default` |
| `.accessibilityDirectTouch([.requiresActivation])` | Does not compile: the options need their `options:` label |
| `AccessibilityNotification.Announcement(value)` with a number | It takes a `String` or `AttributedString` |
| UI tests and audits must stay XCTest | From Xcode 27.3 they can be Swift Testing (its release notes); `XCTestCase` on 27.0 to 27.2 |
| White text on any accent-coloured fill | Fails in Dark with Increase Contrast (1.32 to 2.94:1 from the HIG Color values); switch to a dark label there |
| `.focusable()` makes a custom control keyboard-accessible like a button | It enables every interaction, so the view also takes focus on a tap or click; a button-like view uses `.focusable(interactions: .activate)` |
| `onExitCommand` for Escape on iPad | macOS and tvOS only (not iOS, Mac Catalyst or visionOS) |
| `defaultFocus` with `.userInitiated` applies only when the view first appears | Apple: it applies every time focus moves into the region |
| `onHover` reveals a control on visionOS | It sees only a pointer, never the eyes; use a hover effect and keep a named action |
| `try? await Task.sleep` in a loop that advances a carousel | The sleep throws when the task is cancelled and `try?` drops it, so the loop advances once more; return from a `catch` |

See also `testing.md`, `platforms.md` and `testing-swift`.
