# Accessibility SwiftUI

![Accessibility SwiftUI](images/accessibility-swiftui.jpg)

`accessibility-swiftui`, part of [Apple Development](README.md).

```bash
npx skills add jorgemrht/jorgemrht-skills --skill accessibility-swiftui
```

## What it does

Apple ships no accessibility skill. This one puts accessibility into the first draft of every SwiftUI view, so
VoiceOver, Voice Control, Switch Control, Full Keyboard Access and tvOS focus can use it, and covers reviews with
severity and evidence and accessibility UI tests. It makes a view accessible without redesigning it: text, layout
and look stay unless accessibility needs a change, and then it says why.

## When it loads

Whenever a SwiftUI view or control is written, changed or reviewed (an icon button, a custom control, a row, a
sheet, an animation, a colour), even when nobody says accessibility. To call it by name: `$accessibility-swiftui`
in Codex, `/apple-development:accessibility-swiftui` in Claude Code.

| You ask for … | The skill makes sure … |
|---|---|
| An icon-only delete button | `Button("Delete", systemImage: "trash")`, whose title stays the label, with a hit region of 44×44 pt on iOS |
| A star rating control | one element with a value, an adjustable action, and a double tap that does not change the rating |
| Bigger hit targets without moving the layout | only the hit area grows, and the answer says where the target still falls short, as on macOS |
| A row hidden with `opacity(0)` | it is hidden for VoiceOver and taps too, not only for the eye |
| A swipe or drag gesture | the same action also exists as a button or an accessibility action |
| A review of this screen | findings ranked P0 to P2, each with where, the Apple rule, now, fix and how it was checked |
| A UI test that audits every screen | `performAccessibilityAudit` on every screen and state, and `XCUIVoiceOverService` for reading order |

## Key ideas

**Start from system controls.** `Button`, `Toggle`, `Slider`, `Picker` and `Label` bring their label, traits,
actions, focus and Dynamic Type. An `Image` with `onTapGesture` is not a control for any assistive technology.

**Hit regions per platform.** The default and minimum sizes come from the Human Interface Guidelines: 44×44 pt on
iOS, iPadOS and watchOS, 28×28 pt on macOS, 66×66 pt on tvOS and 60×60 pt on visionOS. When the layout must not
move, the skill grows only the hit area.

**Text scales and colour has four appearances.** Text styles, `@ScaledMetric` and no fixed heights around text;
custom colours in light, dark and Increase Contrast; and the display settings it respects: Show Borders, Reduce
Motion, cross-fade transitions, Reduce Transparency, Differentiate Without Color and Reduce Bright Effects.

**Every finding has evidence.** A review cites the Apple page the rule rests on, or gives the rule alone when no
Apple page states it, and says how each finding was checked. A clean automatic audit is not a clean app: Apple says
to test with the assistive technologies themselves.

```
[P1] Rating stars are smaller than 44×44 pt
Where: RatingView.swift:24
Rule: 44×44 pt hit region (HIG Buttons, https://developer.apple.com/design/human-interface-guidelines/buttons)
Now: each star is a 20×20 pt Image with onTapGesture
Fix: one Button per star with .frame(minWidth: 44, minHeight: 44) and .contentShape(.rect)
Checked by: reading the code (not run)
```

## What it covers

| Reference | Read when |
|---|---|
| [semantics](../../plugins/apple-development/skills/accessibility-swiftui/references/semantics.md) | Labels, values, hints, traits, grouping, actions, rotors and custom controls |
| [input](../../plugins/apple-development/skills/accessibility-swiftui/references/input.md) | Hit regions, `contentShape`, Voice Control, Switch Control, Full Keyboard Access |
| [dynamic-type](../../plugins/apple-development/skills/accessibility-swiftui/references/dynamic-type.md) | Text styles, custom fonts, `@ScaledMetric`, adaptive layouts, the Large Content Viewer |
| [visual-settings](../../plugins/apple-development/skills/accessibility-swiftui/references/visual-settings.md) | Contrast figures, the four appearances, motion, transparency and the other display settings |
| [focus-and-announcements](../../plugins/apple-development/skills/accessibility-swiftui/references/focus-and-announcements.md) | Focus, default focus, modals, announcements, scroll status |
| [platforms](../../plugins/apple-development/skills/accessibility-swiftui/references/platforms.md) | watchOS, tvOS, visionOS, Mac Catalyst; Mac focus, keyboard and audits |
| [assistive-access](../../plugins/apple-development/skills/accessibility-swiftui/references/assistive-access.md) | The `AssistiveAccess` scene and its Info.plist keys |
| [testing](../../plugins/apple-development/skills/accessibility-swiftui/references/testing.md) | Accessibility Inspector, `simctl ui`, audits in UI tests, `XCUIVoiceOverService`, manual passes |
| [audit-checklist](../../plugins/apple-development/skills/accessibility-swiftui/references/audit-checklist.md) | A review: the checklist by area, severity, and known wrong advice |

## With Apple's skills

It is read together with Apple's `swiftui-specialist` and `swiftui-whats-new-27`, and points to `device-interaction`
to read a running app's UI hierarchy. UIKit and AppKit views are outside its scope; for them, Apple's
UIAccessibility and NSAccessibility documentation applies.

## Common questions

**I did not ask for accessibility. Why did it change my view?**
Because accessibility belongs in the first draft. It keeps the view's text, layout and look, writes no extra files
such as UI tests, and offers them in the answer instead.

**Does it run VoiceOver for me?**
No. It tells you which checks to run, with the setting and what to look for. Apple says VoiceOver, Voice Control,
Switch Control and Assistive Access are not available in Simulator, so those passes happen on a device. A UI test can
drive VoiceOver with `XCUIVoiceOverService`, which does run in the iOS 27.3 simulator.

**Why P0, P1 and P2?**
P0 means someone using an assistive technology or a setting cannot finish a task or loses content; P1 means the
task is possible but slow, misleading or tiring; P2 is polish. The order tells you what to fix first.
