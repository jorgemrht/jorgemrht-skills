# Focus and announcements

Read this when focus must land somewhere, a custom overlay opens or closes, something changes away from the
focused element, or the app speaks text itself.

## Accessibility focus and keyboard focus

- People who use VoiceOver build a mental map of the screen. Tell them when it changes, and land their focus
  where the task continues (HIG VoiceOver › *Inform VoiceOver when visible content or layout changes occur*,
  https://developer.apple.com/design/human-interface-guidelines/voiceover).
- This file is about accessibility focus; keyboard and remote focus (`@FocusState`, `.focusable()`,
  `defaultFocus`) is a separate system, covered in [input.md](input.md) (Full Keyboard Access and keyboard focus)
  and per platform in [platforms.md](platforms.md).

## Accessibility focus state

`@AccessibilityFocusState` holds which element assistive technologies focus; `.accessibilityFocused(_:equals:)`
binds an element to a value.

```swift
enum Field: Hashable { case title, error }
@AccessibilityFocusState private var focus: Field?

VStack {
    Text(playlist.title)
        .font(.title)
        .accessibilityFocused($focus, equals: .title)
    PlaylistEntries(entries: playlist.entries)
}
.accessibilityDefaultFocus($focus, .title)
```

- Move focus by setting the state after an event the person caused, such as moving to the first error after a
  failed submit. Moving focus on your own disorients (HIG Focus and selection).
- Return focus after dismissing something custom: keep the value of the element that opened it and set it back
  when the overlay closes, then check the result with VoiceOver or `XCUIVoiceOverService`. Prefer this to a
  delayed `Task.sleep` before setting focus, which depends on timing.
- `@AccessibilityFocusState(for: .voiceOver)` (or `.switchControl`) binds a `Bool` focus state to one technology
  ([init(for:)](https://developer.apple.com/documentation/swiftui/accessibilityfocusstate/init(for:))):

```swift
@AccessibilityFocusState(for: .voiceOver) private var isErrorFocused: Bool

Text(errorMessage)
    .accessibilityFocused($isErrorFocused)
// after the failed submit the person caused:
isErrorFocused = true
```

## Default focus (26)

- `accessibilityDefaultFocus(_:_:)` (from the 26 releases, all platforms) decides where focus lands when a scene
  appears, when a focus binding change moves focus automatically, and when the layout changes and VoiceOver must
  refocus (https://developer.apple.com/documentation/swiftui/view/accessibilitydefaultfocus(_:_:)).
- Use it for the first focus of a screen instead of setting the state in `onAppear`.
- Keyboard and remote focus has its own `defaultFocus`, bound to a `@FocusState` ([input.md](input.md)). Set each
  where it belongs: VoiceOver can start on a title that takes no keyboard focus, as in Apple's example on the page
  above, while the keyboard starts on a control or a field.

## Custom modals and overlays

System sheets, alerts, popovers and `confirmationDialog` already trap focus and close with the escape gesture.
For a custom overlay:

- `.accessibilityAddTraits(.isModal)` on the overlay so VoiceOver ignores what is behind it.
- `.accessibilityAction(.escape) { dismiss() }` so the two-finger scrub closes it. On macOS it does not
  answer the Escape key: give the close button `.keyboardShortcut(.cancelAction)`.
- A visible close button, since not everyone knows the gesture.
- Focus moves into the overlay when it opens and back to the opener when it closes.

## Announcements

Announce results that happen away from the focused element: a save that finished, an upload that failed, a
filter that changed the count.

```swift
import Accessibility

var announcement = AttributedString(localized: "Saved")
announcement.accessibilitySpeechAnnouncementPriority = .high
AccessibilityNotification.Announcement(announcement).post()
```

- Use the Accessibility framework's `AccessibilityNotification` in SwiftUI
  (https://developer.apple.com/documentation/accessibility/accessibilitynotification/announcement). Pick it by
  what changed ([LayoutChanged](https://developer.apple.com/documentation/accessibility/accessibilitynotification/layoutchanged),
  [ScreenChanged](https://developer.apple.com/documentation/accessibility/accessibilitynotification/screenchanged)):

| What changed | Post |
|---|---|
| A result the person should hear; focus stays where it is | `Announcement` |
| Part of the screen changed in place | `LayoutChanged()` |
| A new view covers most of the screen | `ScreenChanged()` |
| A page of a paged view turned | `PageScrolled("Page 3 of 12")` |

- `LayoutChanged` and `ScreenChanged` take an optional element to move to, but a SwiftUI view is not one: move
  focus with `@AccessibilityFocusState`, and only when the person must act there.
- Pick the priority (UIKit's `UIAccessibilityConstants.h`, which defines the same three priorities), and keep
  high priority for what the person must hear:

| Priority | Behaviour |
|---|---|
| `.high` | Interrupts other speech and cannot be interrupted |
| `.default` | Interrupts but yields to new speech |
| `.low` | Waits until other speech finishes |

- `.speechAnnouncementsQueued(_:)` on a `Text` or view queues its announcements behind current speech instead of
  interrupting.
- Announce once per event, short, localized: `AttributedString(localized:)`, since `AttributedString("…")` is not
  looked up in the String Catalog (Apple's `swiftui-specialist`, localization, for strings outside views).
  Announcing every keystroke or progress tick floods speech.
- A value that changes continuously under the finger (a drag, direct touch, a scrubber): announce only when the
  spoken text changes, and not more often than every few hundred milliseconds, or speech piles up. `Announcement`
  takes a `String` or `AttributedString`, so `Announcement(level)` with a number does not compile:

```swift
@State private var lastSpoken: (value: Int, at: ContinuousClock.Instant)?

.onChange(of: level) { _, newValue in
    let percent = Int((newValue * 100).rounded())
    let now = ContinuousClock.now
    if let last = lastSpoken, last.value == percent || now - last.at < .milliseconds(300) { return }
    lastSpoken = (percent, now)
    AccessibilityNotification.Announcement(String(localized: "\(percent) percent")).post()
}
```

## Speech the app makes itself

- When the app reads text aloud with `AVSpeechSynthesizer` (read-aloud, a pronunciation button), set
  `prefersAssistiveTechnologySettings = true` on each `AVSpeechUtterance` before you enqueue it: when VoiceOver or
  another assistive technology is on, the person's voice, rate and other speech settings replace the utterance's
  ([its page](https://developer.apple.com/documentation/avfaudio/avspeechutterance/prefersassistivetechnologysettings)).
  `AVSpeechSynthesis.h` adds that speech values set after enqueuing have no effect and that reading the
  utterance's properties back does not show the person's settings.

```swift
let utterance = AVSpeechUtterance(string: line)
utterance.prefersAssistiveTechnologySettings = true   // VoiceOver's voice and rate when it is on
synthesizer.speak(utterance)
```

## Scroll status (26)

- VoiceOver says "Page X of Y" while scrolling. `accessibilityScrollStatus(_:isEnabled:)` (from the 26 releases)
  replaces it with something meaningful, such as the month in a calendar
  (https://developer.apple.com/documentation/swiftui/view/accessibilityscrollstatus(_:isenabled:)).

```swift
ScrollView { … }
    .scrollPosition($position)
    .accessibilityScrollStatus("\(monthName(position.viewID)) \(year)")
```

## Time limits

- Prefer explicit dismissal over views that close on a timer: people using assistive technologies need more time
  to reach and read them (HIG Accessibility › Cognitive).
- If a toast must time out, also post its text as an announcement and keep the information reachable elsewhere.

See also `semantics.md`, `platforms.md` and `testing.md`.
