---
name: accessibility-swiftui
description: "Accessibility for SwiftUI on Apple platforms 27: VoiceOver labels, values, traits, actions and focus, Voice Control, Switch Control, Full Keyboard Access, hit regions, Dynamic Type and @ScaledMetric, contrast and Increase Contrast, Show Borders, Reduce Motion, tvOS focus, visionOS hover, Assistive Access, audits with severity, performAccessibilityAudit and XCUIVoiceOverService. Use it whenever you write, change or review a SwiftUI view or control (an icon button, a custom control, a row, a sheet, an animation, a colour) or an accessibility UI test, even when the user never says accessibility."
compatibility: Requires Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs or later; covers iOS, iPadOS, macOS, watchOS, tvOS, visionOS and Mac Catalyst.
license: MIT
metadata:
  version: "1.1.0"
  author: Jorgemrht
---

# Accessibility for SwiftUI on Apple platforms 27

Apple ships no accessibility skill: this one puts accessibility into the first draft of every SwiftUI view and
covers audits and accessibility tests. Baseline: Xcode 27+, Swift 6.4+, the 27 SDKs and a deployment target of 27
on every platform; use the 26 and 27 APIs directly, with no `#available` checks and no fallbacks. Read it with
Apple's `swiftui-specialist` and `swiftui-whats-new-27`. Apple wins: when this skill and Apple's documentation or
SDK disagree, follow Apple and say so.

## Scope of a change

- Apply the next six sections every time you write or touch a view, even when nobody mentions accessibility.
- Make the view accessible without redesigning it: keep its text, layout and look unless accessibility needs a
  change, and say why when it does. Write no extra files (UI tests, audit tests, catalogs) unless asked; offer them.
- Figures are for iOS and iPadOS unless Hit regions names the platform; other platforms: [platforms.md](references/platforms.md).
  UIKit and AppKit views are out of scope (Apple's UIAccessibility and NSAccessibility documentation).

## Names and semantics

- **Start from system controls** (`Button`, `Toggle`, `Slider`, `Stepper`, `Picker`, `Label`, `NavigationLink`,
  styled with their style protocols): they bring label, traits, actions, focus and Dynamic Type. An `Image` with
  `onTapGesture` is not a control for VoiceOver, Voice Control, Switch Control, Full Keyboard Access or tvOS focus.
- **Name every interactive element.** Icon buttons: `Button("Delete", systemImage: "trash") { … }`, whose title
  stays the label when only the icon shows. Name the action ("Delete"), never the type ("Delete button"). Each
  name must work alone (no "Learn more"): in a repeated row, put the item in it ("Remove \(item.name)").
- **Add a value only when it differs from the label**: VoiceOver reads both, so a repeated one is heard twice.
- **Make semantics conditional with `isEnabled:`** (label, value, hint, input labels, hidden), not with an
  `if`/`else` that splits the view's identity (Apple's `swiftui-specialist`, conditional modifiers). Traits take
  no `isEnabled:`: pass the condition in the argument, `.accessibilityAddTraits(isSelected ? .isSelected : [])`.
- **Never set an empty label or title.** Hide a control's title with `.labelsHidden()`, which keeps it as the
  label: `Toggle("Wi-Fi", isOn: $isOn).labelsHidden()`, never `Toggle("", …)`, `Picker("", …)` or `TextField("", …)`.
- **Hidden means hidden for everyone.** A control moved off screen, clipped to nothing, scaled to zero or drawn in a
  clear colour stays reachable: remove it with `if`, or pair `.accessibilityHidden(isHidden)` with
  `.allowsHitTesting(!isHidden)`.
- **Describe meaningful images and indicators (an unread dot, a status light); hide decorative ones** with
  `Image(decorative:)` or `.accessibilityHidden(true)`.
- **Group and structure.** Combine a row with `.accessibilityElement(children: .combine)`; give a custom control
  one element with `.ignore` plus its own label and value; mark section titles as headings.

```swift
HStack {                                               // iOS: a row of a plant list
    Image(decorative: "leaf")                          // decorative: hidden
    VStack(alignment: .leading) {
        Text(plant.name).font(.headline)
        Text(plant.lastWatered, style: .relative).font(.subheadline)
    }
    .accessibilityElement(children: .combine)          // one element: name, then time
    Spacer()
    Button("Water", systemImage: "drop", action: water)
        .labelStyle(.iconOnly)                         // "Water" stays the label
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(.rect)
}
```

## Gestures and custom controls

- **Give every gesture an alternative:** each swipe, drag, long press or multi-finger gesture also exists as a
  button or an `accessibilityAction`; Drag Containers, reordering and swipes outside `List`: `interface-swiftui`.
- Give a custom value control `accessibilityAdjustableAction` or an `accessibilityRepresentation`, and a control
  combined into one element over tappable parts an empty default action (`.accessibilityAction { }`), or a
  VoiceOver double tap hits the middle part and changes the value ([semantics.md](references/semantics.md), Custom controls).
- End the adjustable action's `switch` with `@unknown default: break`: `AccessibilityAdjustmentDirection` is not
  frozen, and Swift 6 rejects a switch over `.increment` and `.decrement` alone.
- A view that acts as a button but cannot be a `Button` takes keyboard focus with
  `.focusable(interactions: .activate)`, as buttons do ([input.md](references/input.md), keyboard focus).

## Hit regions

- **Size hit regions for the platform.** Default (minimum): iOS, iPadOS and watchOS 44×44 pt (28×28), macOS
  28×28 pt (20×20), tvOS 66×66 pt (56×56), visionOS 60×60 pt (28×28) (HIG Accessibility); leave about 12 pt
  around bezelled controls and 24 pt around borderless ones. Recipes: [input.md](references/input.md).

| If … | Use … |
|---|---|
| The user asks to keep the layout as it is (this row overrides the others) | No change to any frame, padding or spacing, and that covers controls you add to the same row: they must not change the row's height or the field's width. Grow only their hit area (`.contentShape(.interaction, Rectangle().inset(by: -n))` on iOS), and say in the reply how far it reaches and where the target still falls short, as on macOS, where a `Button` cannot reach past its label |
| The layout can grow | `.frame(minWidth: 44, minHeight: 44)`, then `.contentShape(.rect)`: after the frame, or it covers only the glyph |
| The layout must not move | Only the hit area: `.contentShape(.interaction, Rectangle().inset(by: -n))`, `n` half the gap between the glyph and the platform size; on iOS this reaches past a button's frame |
| The control is a `Button` on macOS | A larger label frame: there a `Button` takes clicks only within its label's frame; when the layout must not move, say that the Mac target is not met |

## Text size

- **Text scales.** Use text styles (`.font(.body)`), `Font.custom(_:size:relativeTo:)` for custom fonts (without
  `relativeTo:` they scale like `.body`) and `@ScaledMetric(relativeTo:)` for sizes and spacing that track text.
- Never fix the height of a view that holds text; switch to a vertical layout at accessibility sizes. Support at
  least 200 % (140 % on watchOS).

## Colour and display settings

- **Colour in four appearances.** Prefer system colours; give each custom colour light, dark and an Increase
  Contrast variant of each. Text contrast 4.5:1 up to 17 pt, 3:1 from 18 pt or bold (strive for 7:1 with custom
  colours and small text). Icons and borders people need: 3:1, a WCAG figure (1.4.11); the HIG gives none, so do not
  cite it for that. Never convey state by colour alone. White text on a custom accent fill fails in
  Dark with Increase Contrast on every system accent: switch the label to dark there ([visual-settings.md](references/visual-settings.md)).
- **Respect the display settings:**

| When this is on | Read | Do |
|---|---|---|
| Show Borders | `accessibilityShowBorders` | Draw an edge on borderless custom controls, icon-only buttons included: iOS draws no edge for them |
| Reduce Motion | `accessibilityReduceMotion` | Fade instead of sliding, zooming or blurring; stop parallax, spinning, self-advancing carousels and continuous animation (`TimelineView(.animation(paused:))`) |
| Prefer Cross-Fade Transitions | `accessibilityPrefersCrossFadeTransitions` | Cross-fade every slide |
| Reduce Transparency | `accessibilityReduceTransparency` | Make custom translucent backgrounds opaque; leave `glassEffect` to the system, which adjusts it |
| Differentiate Without Color | `accessibilityDifferentiateWithoutColor` | Add the extra cue even where the default design relies on colour, such as symbols in a chart legend |
| Reduce Bright Effects | `accessibilityReduceHighlightingEffects` | No bright glow on press, no flashing selection |

## Focus and announcements

- **Keep people oriented.** Announce changes that happen away from focus with
  `AccessibilityNotification.Announcement(_:).post()`; set the first focus with `accessibilityDefaultFocus`; give
  a custom overlay the `.isModal` trait and an `.escape` action. Avoid UI that dismisses itself on a timer.

## Audit findings and severity

When asked for a review, read the code first, then check what you can at run time ([audit-checklist.md](references/audit-checklist.md)).

- **P0, blocker**: someone using an assistive technology or a setting cannot finish a task or loses content.
- **P1, serious**: the task is possible but slow, misleading or tiring.
- **P2, polish**: verbosity, hints, input labels, rotors, reading order details, 7:1 where 4.5:1 already passes.

Report every finding with its evidence, in this shape. `Rule:` cites the Apple page the finding rests on (HIG or
documentation, with its link); when no Apple page states the rule, give the rule alone and invent no source:

```
[P1] Rating stars are smaller than 44×44 pt
Where: RatingView.swift:24
Rule: 44×44 pt hit region (HIG Buttons, https://developer.apple.com/design/human-interface-guidelines/buttons)
Now: each star is a 20×20 pt Image with onTapGesture
Fix: one Button per star with .frame(minWidth: 44, minHeight: 44) and .contentShape(.rect)
Checked by: reading the code (not run)
```

Give every finding all six lines, and in `Now:` name everyone it affects, Voice Control and Switch Control users
included, not only VoiceOver. Say how each was checked (code, Accessibility Inspector, UI test audit, VoiceOver on a
device) and what you could not check: a clean automatic audit is not a clean app; Apple says to test with assistive
technologies.

## Run-time checks and tests

- After writing or changing a view, tell the user which checks below to run, with the setting and what to look
  for. Run them yourself only in the user's own project when it already builds and runs; for a single view, build
  no throwaway app and change no simulator or system settings (many minutes, rarely a code change).
- A requested UI test or audit: type-check it for every platform it ships on and run it in the user's project
  when there is one; without one, build no stand-in app ([testing.md](references/testing.md), per platform).
  An audit sees only what is on screen: for a list, write the scroll-and-audit loop of `testing.md` into the test,
  not as advice.

1. Previews: set `\.dynamicTypeSize`, `\.colorScheme`, `\.legibilityWeight` and
   `\.accessibilityPrefersCrossFadeTransitions` in the environment; `#Preview(traits: .assistiveAccess)`.
2. Simulator settings: `xcrun simctl ui booted content_size accessibility-extra-extra-extra-large`,
   `increase_contrast enabled`, `appearance dark`.
3. Accessibility Inspector: audit each screen in each state; inspect labels, traits and frames.
4. UI tests: `XCUIApplication().performAccessibilityAudit(for:_:)` on every screen and state;
   `XCUIDevice.shared.voiceOverService` to assert reading order and speech.
5. By hand on a device: VoiceOver, Voice Control, Switch Control, Full Keyboard Access, and on tvOS the remote alone.

## Before you finish

- **Compile it.** Build the project when there is one; otherwise type-check with the target's settings for each
  platform it ships on (Mac: `--sdk macosx -target arm64-apple-macos27.0`):

  ```sh
  xcrun --sdk iphonesimulator swiftc -emit-sil -wmo -o /dev/null -parse-as-library -target arm64-apple-ios27.0-simulator -swift-version 6 -default-isolation MainActor -enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances File.swift
  ```

  `-emit-sil` also reports data-race errors ("sending … risks causing data races") that `-typecheck` misses, and
  `-wmo` lets it take several files. Under the template's default isolation `MainActor`, a helper `Shape` you write
  must be `nonisolated struct`. A test target has no default isolation: drop that flag ([testing.md](references/testing.md)).
- **Ground every symbol and invent nothing.** Every modifier, type, API and setting you write exists in the SDK or
  in Apple's documentation; confirm one you are unsure of, or one on a newer SDK (these facts are from the 27.2
  and 27.3 SDKs), in its `.swiftinterface` (`xcrun --sdk <platform> --show-sdk-path`; `SwiftUI`, `SwiftUICore`,
  `XCUIAutomation`) or its page (`https://developer.apple.com/documentation/swiftui/<symbol>.md`). When you save a
  view or file the user showed only in part, keep what they showed and change only what the task needs; ask for a
  value you cannot know or leave a clearly named placeholder, and never add what they did not show.
- **Pass over the first-draft rules** for every view you wrote or touched: that is the check after writing a view,
  without the audit checklist. **Say in the reply** what you checked and what you could not.

## References

The first-draft rules cover a typical view; open a reference only when the task reaches past them, usually one.

- [references/platforms.md](references/platforms.md): Use for watchOS, tvOS, visionOS and Mac Catalyst targets, and for Mac focus, keyboard and audits. Covers that the Mac has no Dynamic Type, Clipped text or Traits audit and a tvOS focus section's frame must cover the area focus comes from.
- [references/semantics.md](references/semantics.md): Use for labels, values, hints, traits, grouping, long text and paged readers, actions, custom controls, rotors and pronunciation. Covers that SwiftUI has no adjustable trait and a double tap on a combined control lands on its centre.
- [references/focus-and-announcements.md](references/focus-and-announcements.md): Use for focus, default focus, modals, announcements, scroll status and speech the app makes itself. Covers `Announcement` taking no number and focus returned after a `Task.sleep`.
- [references/visual-settings.md](references/visual-settings.md): Use for contrast, labels on accent fills, the four appearances, Smart Invert and the display settings above. Covers that `.orange` body text on white is 2.31:1 and a self-advancing carousel must return when its sleep is cancelled.
- [references/dynamic-type.md](references/dynamic-type.md): Use for text styles, `@ScaledMetric`, adaptive layouts, line limits, shrinking text and the Large Content Viewer. Covers that `.system(size:)` does not scale and a `Font.custom` name other than the PostScript name falls back silently.
- [references/input.md](references/input.md): Use for hit regions, `contentShape`, Voice Control, Switch Control, Full Keyboard Access, and keyboard focus and keys on custom views. Covers that a clear button's hit area steals taps from the text and a control shown only on hover needs a named action.
- [references/assistive-access.md](references/assistive-access.md): Use for the `AssistiveAccess` scene, its Info.plist keys, design and small adjustments. Covers a simplified UI behind `accessibilityAssistiveAccessEnabled` instead of the scene and the scene missing the `WindowGroup`'s environment.
- [references/testing.md](references/testing.md): Use for Accessibility Inspector, `simctl ui`, audits in UI tests, `XCUIVoiceOverService` and manual passes. Covers Swift Testing UI tests from Xcode 27.3, what works on the iPhone Duo simulator (UI tests and audits, not VoiceOver or the Inspector) and `swipeUp()` flinging past rows of a long list.
- [references/audit-checklist.md](references/audit-checklist.md): Use for a review or an Accessibility Nutrition Labels claim: the checklist by area, severity and what each label needs per device. Covers advice that Apple's pages and the SDKs contradict, such as `.focusable()` on a button-like view.

See also `interface-swiftui` (general SwiftUI), `concurrency-swift` (concurrency), `testing-swift` (test design)
and Apple's `swiftui-specialist`, `swiftui-whats-new-27`, `modernize-tests` and `device-interaction`.
