# Semantics: what assistive technologies read and do

Read this for labels, values, hints, traits, `isEnabled:`, hiding, grouping, long text, actions (alternatives to
drags and swipes), custom controls, rotors and pronunciation.

## What each assistive technology uses

- VoiceOver speaks an element as label, value, traits, then hint.
- Voice Control and Full Keyboard Access use the label and the input labels.
- Switch Control uses the elements and their actions.
- Get these right and every assistive technology benefits.

## Label

- System controls take their label from their title: `Button("Delete", systemImage: "trash") { … }`,
  `Toggle("Wi-Fi", isOn: $isOn)`, `Label("Inbox", systemImage: "tray")`. Hiding the title visually
  (`.labelStyle(.iconOnly)`, a toolbar) keeps it as the label, so prefer titled initialisers to
  `Button { } label: { Image(systemName:) }`.
- Add `.accessibilityLabel(_:)` only where no visible text exists or it is ambiguous. Describe the purpose, short,
  localized, without the type: "Play", not "Play button", because the trait already says button
  (https://developer.apple.com/documentation/swiftui/view/accessibilitylabel(_:isenabled:)). How to localize
  labels, values and announcements (literals, `LocalizedStringResource` for strings held outside views, no `+`
  concatenation) is in Apple's `swiftui-specialist` (localization).
- Never set an empty string as a label, nor an empty title on a control (`Toggle("", …)`, `Picker("", …)`,
  `TextField("", …)`): hide the title with `.labelsHidden()`, which keeps it as the label; Apple asks for a label
  on every control, hidden or not ([labelsHidden()](https://developer.apple.com/documentation/swiftui/view/labelshidden())).
  A `prompt` is placeholder text, not the label. The Element description audit reports an element with no
  description. To change a label only in some states, use `isEnabled:` (below).
- `accessibilityLabel { label in … }` builds on the default label, for example to append a badge count after it.
- Make each label work on its own: people reach controls in any order (rotors, Voice Control numbers), so never
  "Learn more" or "Click here". When every row repeats the same button, put the item in its title, above all for
  destructive actions, or the rotor lists ten identical "Delete" buttons
  ([VoiceOver evaluation criteria](https://developer.apple.com/help/app-store-connect/manage-app-accessibility/voiceover-evaluation-criteria)):
  `Button("Remove \(item.name)", systemImage: "trash", action: remove)`.
- Give an action the same name on every screen and keep one term per idea in labels, titles and alerts (a short
  term list helps): Voice Control users say these names and learn them (HIG
  [Writing](https://developer.apple.com/design/human-interface-guidelines/writing)).
- A reusable icon-only control takes its title as a required `LocalizedStringResource`, never optional and never
  defaulted to `""`, so no call site can build an unnamed control:

```swift
struct IconButton: View {
    let title: LocalizedStringResource       // required: the label VoiceOver and Voice Control use
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(title, systemImage: systemImage, action: action)
            .labelStyle(.iconOnly)
    }
}
```

## Value

- Use `.accessibilityValue(_:)` for the current state of something whose label names it: a slider labelled
  "Volume" with the value "60 %".
- Add it only when it differs from the label
  (https://developer.apple.com/documentation/swiftui/view/accessibilityvalue(_:)). A `Text("3 items")` with
  `.accessibilityValue("3 items")` is read twice: label, then the same value.

## Hint

- Say what happens when the person acts, when that is not obvious ("Opens the order details").
- People can turn hints off, so put nothing essential in a hint.

## Conditional semantics with `isEnabled:`

- The label, value, hint, input labels, hidden state, activation point, identifier,
  `accessibilityRespondsToUserInteraction` and `accessibilityScrollStatus` modifiers take `isEnabled:` (27.2
  SwiftUI interface). When it is false, the modifier leaves the view's default unchanged.

```swift
Image(systemName: isFavorite ? "star.fill" : "star")
    .accessibilityLabel("Favorite")
    .accessibilityValue("On", isEnabled: isFavorite)
    .accessibilityHint("Adds the photo to Favorites", isEnabled: !isFavorite)
```

- Prefer this to `if isFavorite { view.accessibilityValue("On") } else { view }`: the `if` gives the view two
  identities (why that resets state and animations: Apple's `swiftui-specialist`, conditional modifiers), and the
  second branch invites an empty or missing value.
- `accessibilityAddTraits` and `accessibilityRemoveTraits` take no `isEnabled:` (27.3 interface): make a trait
  conditional through its argument, `.accessibilityAddTraits(isSelected ? .isSelected : [])`, for the same reason.

## Traits

- System controls set their traits. On custom views add the honest ones: `.isButton`, `.isHeader`, `.isLink`,
  `.isSelected`, `.isToggle`, `.isImage`, `.isSearchField`, `.isModal`, `.updatesFrequently`, `.playsSound`,
  `.startsMediaSession`, `.allowsDirectInteraction`, `.causesPageTurn`, `.isSummaryElement`, `.isTabBar`,
  `.isKeyboardKey`, `.isStaticText` (all in the 27.2 SwiftUICore interface).
- SwiftUI has no adjustable trait: give the view `accessibilityAdjustableAction` and VoiceOver treats it as
  adjustable.
- A segmented control that switches between views or sections (Events / Reminders) is tabs, not a value: give it
  `.pickerStyle(.tabs)` (27; not on watchOS) and VoiceOver announces its options as tabs. It looks like
  `.segmented` on iOS, tvOS and visionOS and gets its own look on macOS
  ([TabsPickerStyle](https://developer.apple.com/documentation/swiftui/tabspickerstyle)); keep `.segmented` for
  a picker that sets a value.
- Mark section titles as headings with `.accessibilityAddTraits(.isHeader)` or `.accessibilityHeading(.h2)`, so
  the headings rotor can jump between sections, and give each screen a unique, short title: it is the first thing
  an assistive technology reports on arrival (HIG VoiceOver,
  https://developer.apple.com/design/human-interface-guidelines/voiceover).
- A trait that the element cannot honour (a button trait with no action) is what the Traits audit looks for.

## Hiding

- Hide decorative images: `Image(decorative: "wave")` or `.accessibilityHidden(true)` (HIG VoiceOver).
- Controls hidden visually with `offset`, a clipping frame, `scaleEffect(0)`, a clear colour or a near-zero opacity
  remain in the accessibility tree; remove them with `if`, or add `.accessibilityHidden(isHidden)` and
  `.allowsHitTesting(!isHidden)`, then check in Accessibility Inspector that the element is gone. Exactly `opacity(0)`
  does take them out (iOS 27.3, macOS 27.2), but Apple does not document it, so do not rely on it alone.

## Grouping and order

| If … | Use … |
|---|---|
| A row's texts should read as one element | `.accessibilityElement(children: .combine)`: it merges them, labels joined in order; a child button can become a named action of the element ([combine](https://developer.apple.com/documentation/swiftui/accessibilitychildbehavior/combine)), so check the element's actions in Accessibility Inspector before adding an `accessibilityAction` that repeats it (the same name twice shows once) |
| A custom control needs one element whose label, value and actions you supply | `.accessibilityElement(children: .ignore)` |
| The children stay separate in a container VoiceOver can enter and leave | `.accessibilityElement(children: .contain)`, which `XCUIVoiceOverService.moveIn()`/`moveOut()` can test |
| The reading order inside a container is wrong | Fix the layout order first; else `.accessibilitySortPriority(_:)`, where higher reads first; on the children of a `.combine` element it also sets the order of the joined label |
| A label view belongs to its control | `.accessibilityLabeledPair(role:id:in:)`; `.accessibilityLinkedGroup(id:in:)` links related elements |
| Long text is split across several text views (one `Text` per paragraph, columns) | The same `.accessibilityLinkedGroup(id:in:)` on each: when every member is a `Text`, `TextEditor` or `TextField`, VoiceOver moves by line, word and character across them as one text; a single image or button in the group makes it a plain link again ([its page](https://developer.apple.com/documentation/swiftui/view/accessibilitylinkedgroup(id:in:))) |
| A drawn view such as a chart | `.accessibilityChildren { … }` for synthetic children; Swift Charts adds them itself, and `.accessibilityChartDescriptor(_:)` adds Audio Graphs. In Swift Charts, marks that share an x value become one element with their total or average and lose their own `accessibilityLabel`; elements read in the order of the data, so sort it as the axis |

- Keep reading text in text views: a `Canvas` has no accessibility for its parts
  ([Canvas](https://developer.apple.com/documentation/swiftui/canvas)), and text drawn there or shipped as an image
  gets no line or word navigation.
- A reader that shows one page at a time (not a continuous `ScrollView`): add `.causesPageTurn` to the last text
  element of each page, so VoiceOver turns the page when it finishes reading it
  ([causesPageTurn](https://developer.apple.com/documentation/swiftui/accessibilitytraits/causespageturn)), and give
  the page an `accessibilityScrollAction` that turns pages and posts
  `AccessibilityNotification.PageScrolled("Page 3 of 12")`. Apple does not say which edge VoiceOver passes for an
  automatic turn: check read-all across a page break with VoiceOver on a device.

## Actions

- Give every gesture an alternative people can reach without the gesture (HIG Accessibility › Mobility):
  `.accessibilityAction(named: "Archive") { archive() }`, or several in `.accessibilityActions { … }`, optionally
  in a category with `accessibilityActions(category:_:)`. The `.edit` category replaces the system's Edit actions
  for that element ([edit](https://developer.apple.com/documentation/swiftui/accessibilityactioncategory/edit)):
  use it only for actions on selected text ("Save Selection"), put other actions in the default or a named
  category, and check with VoiceOver that copy and select still work.
- Use the standard kinds: `.accessibilityAction(.escape)` closes a modal; `.magicTap` toggles the main action
  (play or pause, answer or end) and does not exist on macOS; `.delete` exists only on macOS (27.2 SDKs).
- Swipe actions on `List` rows already appear as actions; custom swipes do not. `swipeActions` outside `List`
  (27, `swipeActionsContainer()`, in `interface-swiftui` and Apple's `swiftui-whats-new-27`) also appear as
  accessibility actions, in reverse order of declaration; check the order in Accessibility Inspector.
- Drag and drop, Drag Containers (`dragContainer(for:in:_:)`, 27) and drag to reorder (`reorderable()` with
  `reorderContainer`, 27) are in `interface-swiftui` and Apple's `swiftui-whats-new-27`. Give each drag a way that
  needs no drag: a menu command that copies or moves the item, or a named `accessibilityAction` (HIG [Drag and
  drop](https://developer.apple.com/design/human-interface-guidelines/drag-and-drop), *Offer alternative ways to
  accomplish drag-and-drop actions*). Assistive technologies expose a view's drags and drops on their own; when
  one element has several, describe each with `accessibilityDragPoint(_:description:)` or
  `accessibilityDropPoint(_:description:)` (iOS, iPadOS, macOS and visionOS).

## Custom controls

Take the first row that fits; the order is the order of preference.

| If … | Use … |
|---|---|
| A system control can carry the look | That control with a custom style (`ButtonStyle`, `ToggleStyle`, `LabelStyle`): it keeps all semantics; a `ToggleStyle` whose body is a `Button` still reads as a switch with its value |
| A system control can stand in for accessibility | `.accessibilityRepresentation { Slider(value: $value, in: 0...100) { Text("Volume") } }`: SwiftUI hides the representation and uses it only for accessibility (https://developer.apple.com/documentation/swiftui/view/accessibilityrepresentation(representation:)) |
| Neither fits | One element by hand: `.accessibilityElement(children: .ignore)`, a label, a value, `.isButton` or `accessibilityAdjustableAction`, and named actions |
| The value has two axes (an XY pad, a pin to nudge) | The adjustable action has one axis (increment, decrement): add a named action per direction ("Move Up", "Move Right" …) that moves a fixed step within the range, and give both axes, with their range, in the value |
| The surface needs raw touches (drawing, an instrument, a game board) | `.accessibilityDirectTouch(options:)`, as a last resort, plus named actions for its main interactions: `.requiresActivation` passes touches only after a VoiceOver activation; `.silentOnTouch` passes them at once with no speech, for a surface that makes its own sound ([AccessibilityDirectTouchOptions](https://developer.apple.com/documentation/swiftui/accessibilitydirecttouchoptions)). VoiceOver still asks the person to turn direct touch on in the rotor, so the named actions are not optional |

- Pass direct-touch options with their label: `.accessibilityDirectTouch([.requiresActivation])` sends the array
  to the `Bool` parameter and does not compile.

```swift
struct RatingView: View {
    @Binding var rating: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { star in
                Button {
                    rating = star
                } label: {
                    Image(systemName: star <= rating ? "star.fill" : "star")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Rating")
        .accessibilityValue(rating == 0 ? "Not rated" : "\(rating) of 5 stars")
        .accessibilityAction { }   // a double tap must not change the rating
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: rating = min(rating + 1, 5)
            case .decrement: if rating > 1 { rating -= 1 }   // an unrated control stays unrated
            @unknown default: break
            }
        }
    }
}
```

- **Close the switch with `@unknown default: break`.** `AccessibilityAdjustmentDirection` is not frozen (27.3
  SwiftUICore interface), so in the Swift 6 language mode a switch that lists only `.increment` and `.decrement`
  is an error, not a warning; Apple's sample on the
  [accessibilityAdjustableAction(_:)](https://developer.apple.com/documentation/swiftui/view/accessibilityadjustableaction(_:))
  page omits it and does not compile as written.
- **Keep a double tap from changing the value.** VoiceOver activates the selected element on a double tap
  ([accessibilityActivate()](https://developer.apple.com/documentation/objectivec/nsobject-swift.class/accessibilityactivate())).
  A combined element over tappable parts has no activation of its own (`accessibilityActivate()` returns `false`),
  so the gesture lands on its activation point, which comes from a descendant or the centre of the frame
  ([accessibilityActivationPoint](https://developer.apple.com/documentation/swiftui/view/accessibilityactivationpoint(_:isenabled:))):
  here the third star, so a double tap sets the rating to 3.
- A default action that does nothing ([accessibilityAction(_:_:)](https://developer.apple.com/documentation/swiftui/view/accessibilityaction(_:_:)),
  kind `.default`) answers the double tap itself (`accessibilityActivate()` returns `true`) in every state, the
  unrated one included; people change the value by swiping up and down.
- An activation point on the selected star keeps ratings 1 to 5, but an unrated control has no star to aim at, so
  a double tap there sets the rating to 1. Prefer the empty default action. Confirm by hand with VoiceOver on a
  device: Apple says that Simulator does not have it.
- The filled and outlined symbols carry the state without relying on colour.
- **A control people drag (a slider, a fill level): move the activation point with the value.** Assistive
  technologies start gestures at the activation point, otherwise taken from a descendant or the frame's centre
  ([accessibilityActivationPoint(_:)](https://developer.apple.com/documentation/swiftui/view/accessibilityactivationpoint(_:))),
  so a VoiceOver drag would jump to the middle. Set it from the normalised value; keep the adjustable action for
  single steps:

```swift
.accessibilityActivationPoint(UnitPoint(x: 0.5, y: 1 - level))   // level 0…1: a drag starts at the fill line
```

## Rotors (`@ContentBuilder` entries, 27)

- `accessibilityRotor(_:entries:)` adds a custom rotor, for example "Unread" messages. In SDK 27 its `entries`
  closure is a `@ContentBuilder`, and `TupleContent` and `Optional` conform to `AccessibilityRotorContent`, so you
  can list several entries and use `if` directly. Builder type errors after the move: Apple's
  `swiftui-whats-new-27` (content builder).
- Use the system rotors (`.headings`, `.links`, …) by marking the elements, before writing custom ones.

```swift
.accessibilityRotor("Unread") {
    ForEach(messages) { message in
        if message.isUnread {
            AccessibilityRotorEntry(message.subject, id: message.id)
        }
    }
}
```

## Custom content

- `.accessibilityCustomContent(_:_:importance:)` moves secondary details (price, rating, date) out of the label;
  with the default importance VoiceOver offers them on request through More Content, so the label stays short;
  `.high` reads them at once (the modifier's documentation).

## Pronunciation

When VoiceOver mispronounces text (a name, a foreign word, a code), keep the visible text and do not respell the
label; attach speech attributes instead (Accessibility attribute scope, 27.3 interface):

| If … | Use … |
|---|---|
| A word needs a pronunciation | `accessibilitySpeechPhoneticNotation` (IPA) on the `AttributedString` you show |
| A code or serial number should be read character by character | `.speechSpellsOutCharacters()` on the `Text` or view, or the `accessibilitySpeechSpellsOutCharacters` attribute |
| You need more control over a range | `accessibilitySpeechSSML` (27), an SSML fragment for how the range is spoken |

```swift
var dishName: AttributedString {
    var name = AttributedString("Gnocchi")
    name.accessibilitySpeechPhoneticNotation = "ˈɲɔkki"
    return name
}

Text(dishName)
Text(order.code).speechSpellsOutCharacters()
```

See also `focus-and-announcements.md`, `input.md`, `testing.md` and `interface-swiftui`.
