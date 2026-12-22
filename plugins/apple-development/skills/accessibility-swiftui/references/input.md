# Input: hit regions, Voice Control, Switch Control and keyboards

Read this when a hit region must grow, above all without moving the layout, or an empty area must take taps, or for
Voice Control, Switch Control, keyboard access, keyboard focus and keys on custom views, controls revealed on hover
(visionOS included) and sheet shortcuts.

## Hit region sizes

- iOS and iPadOS: 44×44 pt by default, 28×28 pt at least (HIG Accessibility › Mobility; HIG Buttons,
  https://developer.apple.com/design/human-interface-guidelines/buttons). Other platforms in
  [platforms.md](platforms.md).
- Spacing matters as much as size: about 12 pt around controls with a bezel, about 24 pt around the visible edges
  of controls without one (HIG Accessibility).
- Apple does not publish the threshold the Hit region audit uses; it reports elements that are "too small"
  (https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app). Measure
  against the HIG sizes yourself.

## Growing a hit region

Ways to reach the size, in order of preference:

| If … | Use … |
|---|---|
| The layout can take it | A real frame made hittable as a whole: `.frame(minWidth: 44, minHeight: 44)`, then `.contentShape(.rect)` |
| The design must not move, or the user asks to keep the layout | Only the interaction shape: `.contentShape(.interaction, Rectangle().inset(by: -n))`, also on controls you add to the row: they keep the row's height and the field's width |
| The control is a `Button` on macOS | A larger label frame, since the interaction shape does not reach past it (below); when the layout must not move, say that the Mac target is not met |
| A neighbouring control or a text field is close | Keep the spacing, and grow the region away from it |

## A real frame (the layout can take it)

```swift
Button("Close", systemImage: "xmark") { dismiss() }
    .labelStyle(.iconOnly)
    .frame(minWidth: 44, minHeight: 44)
    .contentShape(.rect)
```

- `contentShape` matters: without it only the opaque pixels of the symbol receive taps.
- **An empty area that takes taps** (a scrim or backdrop that dismisses) is `Color.clear` with `.contentShape(.rect)`,
  or `.contentShape(.rect)` on its container. Never a colour at 0.001 opacity: it is still a full-size layer the
  system draws and composites for nothing, and it hides why it is there.

```swift
Color.clear
    .contentShape(.rect)                    // takes taps, draws nothing; not Color.black.opacity(0.001)
    .onTapGesture { isShowingMenu = false }
```

## Only the interaction shape (the design must not move)

- `contentShape` sets the hit-testing shape, and the shape accepts `inset(by:)`
  (https://developer.apple.com/documentation/swiftui/view/contentshape(_:_:eofill:)); a negative inset reaches
  beyond the drawn bounds:

```swift
Image(systemName: "info.circle")          // drawn at 22×22 pt
    .contentShape(.interaction, Rectangle().inset(by: -11))
```

- Built-in shapes need no annotation. If the glyph size varies (Dynamic Type) and you write a helper shape that
  grows the rect to a minimum, declare it `nonisolated struct MinimumHitShape: Shape`: an app target from the
  Xcode 27 template, moved to Swift 6, defaults to `MainActor`, and a plain `struct` conformance to `Shape`
  does not compile there.
- Prefer this route when the layout must stay as designed.
- Check it, or tell the user how when there is no running project: tap near the edge in Simulator, and run the
  Hit region audit.
- Assistive technologies read the element's frame, which this does not change; if VoiceOver's frame or the audit
  still reports the small size, give the element a real 44×44 pt frame instead, or set the accessibility shape
  too with `.contentShape(.accessibility, …)`.

## Buttons on macOS

- **A content shape larger than the label does not reach clicks on a macOS `Button`.** With `.borderless` or
  `.plain`, `.contentShape(Rectangle().inset(by: -4))` or `.contentShape(.interaction, Rectangle().inset(by: -12))`,
  on the button or inside its label, takes clicks only within the label's frame (macOS 27); the same inset on a
  view with `onTapGesture` reaches outside, and padding or a frame inside the label, then `.contentShape(.rect)`,
  takes clicks across it.
- On iOS, taps outside a `Button`'s frame do reach it through its content shape.
- So on the Mac grow a button's label frame (`.frame(minWidth: 28, minHeight: 28)` inside the label, then
  `.contentShape(.rect)`), which can change layout; when the layout must not move, say that the Mac target is not
  met.
- Check with a click near the edge, never by reading code.

## Neighbouring controls and text fields

- Keep the spacing above, so an enlarged region does not overlap the next control.
- That includes a text field: a clear button inside a field whose hit area reaches over the text steals taps
  meant for the cursor; grow it outward and vertically instead, and test a tap on the last character.
- Inside a field whose layout must not move, the clear button cannot reach 44 pt wide without covering text or
  widening its frame: grow it toward the field's edge and vertically, and say in the reply that its width stays
  below the default.

## Voice Control

- People say the visible name of a control. Give each control a label that matches what is on screen; when people
  might say something else, add `accessibilityInputLabels(["Compose", "New message"])`, most important first
  (https://developer.apple.com/documentation/swiftui/view/accessibilityinputlabels(_:)). Without input labels,
  Voice Control uses the accessibility label.
- Give every gesture a named action or a button: Voice Control can tap, but long press, drag and custom swipes
  need an alternative.
- A control that appears only on hover (Mac rows, iPad pointer) or after a swipe is out of reach for Voice
  Control, VoiceOver, Switch Control and the keyboard: give it a way that needs no pointer, through an action or a
  context menu ([Voice Control evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/voice-control-evaluation-criteria)).
  Show an important action all the time, since people who never hover never see it; for a secondary one, add a
  named action whose name follows the state:

```swift
HStack {
    Text(page.title)
    if isHovering {
        Button("Bookmark", systemImage: "bookmark") { page.isBookmarked.toggle() }
    }
}
.onHover { isHovering = $0 }
.accessibilityElement(children: .combine)
.accessibilityAction(named: page.isBookmarked ? "Remove Bookmark" : "Bookmark") {
    page.isBookmarked.toggle()
}
```

- On visionOS `onHover` reports only a pointer, and visionOS does not tell the app where people look before they
  tap ([onHover(perform:)](https://developer.apple.com/documentation/swiftui/view/onhover(perform:));
  HIG Eyes, https://developer.apple.com/design/human-interface-guidelines/eyes): a control revealed through
  `onHover` never appears for someone using their eyes. Reveal it there with a hover effect, which the system
  applies when people look at the view or a pointer is over it
  ([CustomHoverEffect](https://developer.apple.com/documentation/swiftui/customhovereffect)), and put
  `hoverEffectGroup()` on the row so looking anywhere on it shows the control
  ([hoverEffectGroup()](https://developer.apple.com/documentation/swiftui/view/hovereffectgroup())). The group is
  not optional: on the visionOS 27.3 simulator, the same button at opacity 0 in a row without it never appeared, not
  even when aimed at directly, and did not respond to taps. The effect
  runs outside the app, which cannot read it, so keep the named action. The control stays in the accessibility
  tree on purpose: it is not a hidden control in the sense of SKILL.md. The closure form of `hoverEffect` and
  `hoverEffectGroup()` exist only on visionOS:

```swift
HStack {                                                // visionOS
    Text(page.title)
    Spacer()
    Button(page.isBookmarked ? "Remove Bookmark" : "Bookmark", systemImage: "bookmark") {
        page.isBookmarked.toggle()
    }
    .labelStyle(.iconOnly)
    .hoverEffect { effect, isActive, _ in effect.opacity(isActive ? 1 : 0) }   // shown while looked at
}
.hoverEffectGroup()                                     // looking anywhere on the row reveals it
.accessibilityElement(children: .combine)
.accessibilityAction(named: page.isBookmarked ? "Remove Bookmark" : "Bookmark") {
    page.isBookmarked.toggle()
}
```

- Test with "Show names" and "Show numbers" (Apple's testing article,
  https://developer.apple.com/documentation/accessibility/performing-accessibility-testing-for-your-app): every
  control should get a name or a number, and the names should be what people would say. "Show actions for" and an
  element's number lists its named actions (the Voice Control criteria).

## Switch Control

- Switch Control moves through elements and their actions.
- It works when the semantics are right: one element per control, gestures exposed as `accessibilityAction`,
  adjustable values through `accessibilityAdjustableAction`, no element hidden behind another.
- Test on a device; Simulator does not offer it.

## Full Keyboard Access and keyboard focus

- Full Keyboard Access exists on iOS, iPadOS, macOS and visionOS (HIG Keyboards,
  https://developer.apple.com/design/human-interface-guidelines/keyboards). It reaches system controls by itself;
  make content elements such as list items, text fields and search fields focusable, and leave controls to Full
  Keyboard Access (HIG Focus and selection,
  https://developer.apple.com/design/human-interface-guidelines/focus-and-selection).
- Custom interactive views made from gestures are not reachable; build them on `Button` or give them actions.
  Pick the focus a custom view takes
  ([focusable(_:interactions:)](https://developer.apple.com/documentation/swiftui/view/focusable(_:interactions:)),
  [FocusInteractions](https://developer.apple.com/documentation/swiftui/focusinteractions)):

| If the view … | Use … |
|---|---|
| Can be a `Button`, `Toggle` or `NavigationLink` with a custom style | The control, with no `focusable`: it already takes focus as system controls do |
| Must act as a button but stay a gesture view | `.focusable(interactions: .activate)`: on iOS, iPadOS and macOS it then takes focus only when keyboard navigation is on in Settings, as buttons do; on tvOS and watchOS always. Add the `.isButton` trait and a default `accessibilityAction`. Focus alone does not make the gesture answer the keyboard: Space and Return on the focused view did not run its `onTapGesture` (iOS 27.3 simulator, Full Keyboard Access off), so add `.onKeyPress(.space) { activate(); return .handled }`. On tvOS, select does run it |
| Takes keys or the Digital Crown (a player, a canvas, a Crown value) | `.focusable()`: every interaction, `.edit` included, so a tap or click focuses it and Tab reaches it even with keyboard navigation off, as with a text field; not for a button-like view |

- Keep the system focus effect on a view that takes keyboard focus: `.focusEffectDisabled()` removes it (a focus
  ring or hover effect, [its page](https://developer.apple.com/documentation/swiftui/view/focuseffectdisabled(_:))),
  so add it only when the view draws its own focused look from `@FocusState` (HIG Focus and selection: custom
  focus effects "only if it's absolutely necessary").
- Keys reach only the focused view: `onKeyPress` runs while its view has focus, so a view that handles keys must
  be focusable; return `.handled` to consume the key and `.ignored` to pass it on
  ([onKeyPress(_:action:)](https://developer.apple.com/documentation/swiftui/view/onkeypress(_:action:)); not on
  watchOS). The exit command (Escape on the Mac, Menu on the Siri Remote) is `onExitCommand`, and arrows and remote
  swipes are `onMoveCommand`
  ([onExitCommand(perform:)](https://developer.apple.com/documentation/swiftui/view/onexitcommand(perform:))). Both
  exist only on macOS and tvOS; Mac Catalyst counts as iOS, so shared code puts them under
  `#if os(macOS) || os(tvOS)`. A command people reach from anywhere stays a `keyboardShortcut`.

```swift
PlayerSurface(player: player)
    .focusable()                                   // keys arrive only while it has focus
    .onKeyPress(.space) {
        player.togglePlayback()
        return .handled                            // .ignored passes the key on
    }
    #if os(macOS) || os(tvOS)
    .onExitCommand { isShowingInfo = false }       // Escape on the Mac, Menu on the Siri Remote
    #endif
```

- Set where keyboard or remote focus starts with `defaultFocus(_:_:priority:)` on the region. With the default
  priority it applies when the window appears and when focus moves programmatically, not when people navigate
  into the region; for a sidebar, a list or a tvOS shelf whose selection should take focus each time people move
  into it, pass `priority: .userInitiated`
  ([defaultFocus(_:_:priority:)](https://developer.apple.com/documentation/swiftui/view/defaultfocus(_:_:priority:)),
  [userInitiated](https://developer.apple.com/documentation/swiftui/defaultfocusevaluationpriority/userinitiated)).
  VoiceOver's start is separate: `accessibilityDefaultFocus` ([focus-and-announcements.md](focus-and-announcements.md)).

```swift
@FocusState private var focused: Category.ID?

VStack(alignment: .leading) {
    ForEach(categories) { category in
        Button(category.title) { selection = category.id }
            .focused($focused, equals: category.id)
    }
}
.defaultFocus($focused, selection, priority: .userInitiated)   // the selection, each time focus enters
```

- Focus order follows reading order, leading to trailing and top to bottom. Group a column that should be read
  first as one focus group.
- Keep standard keyboard shortcuts; add `keyboardShortcut` for frequent custom commands.
- In a sheet or dialog you build, give the cancelling button `.keyboardShortcut(.cancelAction)` (Escape) and the
  confirming one `.keyboardShortcut(.defaultAction)` (Return), as keyboard users expect
  ([cancelAction](https://developer.apple.com/documentation/swiftui/keyboardshortcut/cancelaction)). Apple's pages
  do not promise that a sheet without such a button closes on Escape (on macOS 27.2 it did; an overlay you build does not):

```swift
Button("Cancel", role: .cancel) { dismiss() }
    .keyboardShortcut(.cancelAction)     // Escape
Button("Connect") { connect() }
    .keyboardShortcut(.defaultAction)    // Return
```

- `accessibilityInputLabels` also feed Full Keyboard Access.

## Simple gestures

- Use the simplest gesture for frequent actions; avoid custom multi-finger and multi-hand gestures, and keep clear
  of system gestures such as edge swipes (HIG Accessibility › Mobility; HIG Gestures).

See also `platforms.md`, `semantics.md`, `testing.md` and `interface-swiftui`.
