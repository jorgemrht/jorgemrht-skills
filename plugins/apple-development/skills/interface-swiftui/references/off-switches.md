# Off-switches instead of conditional modifiers

Read this when a modifier, effect, item or gesture must turn on and off with state, or when reviewing an `if`/`.if`
around a view.

## Why a branch resets the view
- Apple's `swiftui-specialist` (`references/modifiers.md`) gives the rule: no `if`/`else` that wraps the same view
  twice, no `.if` extension; use a ternary, and `AnyShapeStyle` when styles do not unify. This file is the part it
  does not have: the catalog of APIs that already carry their own switch, so the ternary has something to switch.
- SwiftUI identifies a view by its place in the structure. `if c { v.opacity(0.5) } else { v }` produces two
  places, so when `c` flips SwiftUI destroys one view and creates the other: `@State` declared inside the branched
  views resets, a text field loses focus and editing, scroll position goes, and the change animates as a removal
  plus an insertion instead of a property change.
- State of the view whose `body` holds the `if` survives: when the branch flips, that view's own `@State` keeps its
  storage, while the `@State` of the views inside the branch is recreated. So if text bound to a row's own state
  vanishes, look at the parent recreating the row too.
- One modifier fed by a value keeps one view and animates the value.
- Apple's rule says not to refactor an existing `.if` during unrelated work, only to point it out. When the user
  asks for the fix, or the code is being written now, apply it.

## Choosing the switch
Try these in order:

| If … | Use … |
|---|---|
| the modifier has an overload that takes the switch | that overload: `isEnabled:`, `hidden(_:)`, `disabled(_:)`, a `Visibility` argument |
| the modifier has a neutral value | the neutral value of the same modifier: `opacity(1)`, `blur(radius: 0)`, `scaleEffect(1)`, `offset(.zero)`, `Glass.identity`, `tint(nil)`, an empty `RedactionReasons`, `animation(nil, value:)` |
| the argument's type changes with state | type erasure of the argument: `AnyShape` for shapes, `AnyShapeStyle` for styles, `AnyLayout` for stacks, `AnyNavigationTransition` for transitions (27) |

These erasers erase a value, not a view, and are cheap; `AnyView` is the one to avoid.

## Catalog of switches
In the Platforms column, "all" means iOS, iPadOS, Mac Catalyst, macOS, watchOS, tvOS and visionOS.

### Accessibility (details in `accessibility-swiftui`)

| Need | API | Platforms |
|---|---|---|
| Label only in some states | `accessibilityLabel(_:isEnabled:)` | all |
| Value only in some states | `accessibilityValue(_:isEnabled:)` | all |
| Hint only in some states | `accessibilityHint(_:isEnabled:)` | all |
| Hide from assistive tech by state | `accessibilityHidden(_:isEnabled:)` | all |

On `View` these overloads take `isEnabled:` without a default; on `TabContent` it defaults to `true`.

### Interaction

| Need | API | Platforms |
|---|---|---|
| Control unavailable | `disabled(_:)` (views and `Tab`) | all; on `Tab` not watchOS |
| Ignore touches and clicks | `allowsHitTesting(_:)` | all |
| Gesture on/off | `gesture(_:isEnabled:)`, `highPriorityGesture(_:isEnabled:)`, `simultaneousGesture(_:isEnabled:)` | all (but `DragGesture` is not on tvOS) |
| Scrolling on/off | `scrollDisabled(_:)` | all |
| Swipe-to-dismiss a sheet | `interactiveDismissDisabled(_:)` | all |
| Row selection, delete, move | `selectionDisabled(_:)`, `deleteDisabled(_:)`, `moveDisabled(_:)` | all |
| Drop target on/off | `dropDestination(for:isEnabled:action:)` | not watchOS, tvOS |
| Hover effect | `hoverEffectDisabled(_:)` | not macOS, watchOS |
| Focus ring | `focusEffectDisabled(_:)` | all |

Prefer `disabled(_:)` to a hand-made dimmed look on a control: the system draws the disabled appearance for the
platform, blocks input and tells VoiceOver the control is dimmed.

### Visibility of system elements

| Need | API | Platforms |
|---|---|---|
| Toolbar item shown by state | `ToolbarItem { … }.hidden(_:)` | all; watchOS and tvOS from 27.2 |
| Tab shown by state | `Tab { … }.hidden(_:)` | not watchOS, tvOS |
| Bar shown by state | `toolbarVisibility(_:for:)` with `Visibility` | all (each placement has its own platforms) |
| Bottom accessory of a `TabView` | `tabViewBottomAccessory(isEnabled:content:)` | iOS, iPadOS, Mac Catalyst |
| Shared glass behind a toolbar item | `sharedBackgroundVisibility(_:)` | iOS, iPadOS, Mac Catalyst, macOS |
| List separator | `listRowSeparator(_:edges:)` | not watchOS, tvOS |
| Scroll indicators | `scrollIndicators(_:axes:)` | all |
| Sheet grabber | `presentationDragIndicator(_:)` | all |
| Back button | `navigationBarBackButtonHidden(_:)` | all |
| Scroll edge effect | `scrollEdgeEffectHidden(_:for:)` | not visionOS |
| Badge on a button, tab or row | `badge(count)` with `0`, or `badge(text)` with `nil` | not watchOS, tvOS |

- Hide a toolbar item with `.hidden(_:)` on the `ToolbarItem` itself. Wrapping only its content in an `if` leaves
  the item in place, and on glass bars that can show as an empty capsule.
- `View.hidden()` takes no argument and keeps the view's space. To hide in place by state use
  `.opacity(isHidden ? 0 : 1)` with `.accessibilityHidden(isHidden)`; to remove it, see "Real branches".

### Effects

| Need | API | Platforms |
|---|---|---|
| Glass on/off | `glassEffect(isOn ? .regular : .identity, in: shape)` | not visionOS |
| Glass tint by state | `Glass.regular.tint(isAlert ? .red : nil)` | not visionOS |
| Glass reacts to touch by state | `Glass.regular.interactive(isEditable)` | not visionOS |
| Mirrored background extension | `backgroundExtensionEffect(isEnabled:)` | all |
| Inherited symbol effects | `symbolEffectsRemoved(_:)` | all |
| Placeholder look | `redacted(reason: isLoading ? .placeholder : [])` | all |
| Redact private data by state | `privacySensitive()` on the data, `redacted(reason: c ? .privacy : [])` above it | all |
| Which matched view is the source | `matchedGeometryEffect(id:in:isSource:)` | all |
| Haptic only on some changes | `sensoryFeedback(_:trigger:condition:)` | all |
| No animation for one change | `animation(isReduced ? nil : .smooth, value: x)` | all |

`Glass.identity` is documented as leaving the content as if no glass were applied, so it is the neutral value for
`glassEffect`. There is no `glassEffect(_:in:isEnabled:)`.

`privacySensitive(_:)` only marks a view: SwiftUI redacts it when the `.privacy` redaction reason is applied
([page](https://developer.apple.com/documentation/swiftui/view/privacysensitive(_:))). Nothing is hidden during
screen recording, mirroring or AirPlay until you apply the reason, for example from
`@Environment(\.isSceneCaptured)` (iOS, iPadOS, Mac Catalyst and visionOS only;
[page](https://developer.apple.com/documentation/swiftui/environmentvalues/isscenecaptured)).

```swift
struct AccountCard: View {
    let number: String
    #if os(iOS) || os(visionOS)
    @Environment(\.isSceneCaptured) private var isCaptured   // recording, mirroring, AirPlay
    #else
    private let isCaptured = false
    #endif

    var body: some View {
        VStack(alignment: .leading) {
            Text("Account")
            Text(number)
                .font(.headline)
                .privacySensitive()                      // marks it; hides nothing by itself
        }
        .redacted(reason: isCaptured ? .privacy : [])    // the empty set is the off value
    }
}
```

### Shapes, styles and stacks

| Need | API |
|---|---|
| Two shapes by state | `clipShape(isRound ? AnyShape(Circle()) : AnyShape(Capsule()))` ([AnyShape](https://developer.apple.com/documentation/swiftui/anyshape)) |
| Two styles that do not unify | `AnyShapeStyle` (see Apple's `modifiers.md`) |
| A button's outline | `buttonBorderShape(isCompact ? .circle : .capsule)` |
| Horizontal or vertical stack by state | `AnyLayout` (see `layout.md`) |
| Navigation transition by state | `AnyNavigationTransition` (see `navigation.md`) |

## Real branches
- A branch is correct when the views on each side are different things, and appearing or disappearing is the
  intent: `if let error { ErrorBanner(error) }`, a placeholder versus loaded content, a transition you want to
  animate. Then attach the transition to the inserted view. The rule only targets one view wrapped twice.
- For an API that does not exist on one platform, branch at compile time with `#if os(...)` around the single
  modifier (see `platforms.md`); that branch never flips at run time, so identity is not at stake.
- **Button styles of different types** have no eraser and no neutral value: `.buttonStyle(c ? .glassProminent :
  .glass)` does not compile. Switch inside one style where it takes a value (`.glass(c ? .clear : .regular)`), keep
  one style and change `tint`, or branch around the button and accept the identity change, harmless for a button
  that holds no state.

## Example: a row dimmed by state

```swift
// Before: two views; @State inside Row resets each time isDisabled flips.
if isDisabled {
    Row(item: item).opacity(0.5)
} else {
    Row(item: item)
}

// After, when Row is a control or holds controls: the system's disabled look and behaviour.
Row(item: item)
    .disabled(isDisabled)

// After, when the dimming is only visual (no input to block):
Row(item: item)
    .opacity(isDisabled ? 0.5 : 1)
```

See also `liquid-glass.md`, `platforms.md`, `layout.md`, `accessibility-swiftui` and Apple's `swiftui-specialist`.
