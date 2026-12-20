# Assistive Access

Read this when an iOS or iPadOS app opts into Assistive Access or adjusts for it.

## What Assistive Access is

- An iOS and iPadOS feature for people with cognitive disabilities: a streamlined system with large controls and
  a prominent Back button (HIG Accessibility › Cognitive,
  https://developer.apple.com/design/human-interface-guidelines/accessibility).
- The `AssistiveAccess` scene compiles on every platform, but only iOS and iPadOS use it
  (https://developer.apple.com/documentation/swiftui/assistiveaccess).

## Opting in: the scene (26) or the full screen

Both ways come from *Optimizing your app for Assistive Access*
(https://developer.apple.com/documentation/accessibility/optimizing-your-app-for-assistive-access). Both list the
app as Optimized for Assistive Access in Settings.

| If … | Use … |
|---|---|
| The app offers a streamlined UI | `UISupportsAssistiveAccess` set to `YES` in the Info.plist, and the `AssistiveAccess` scene |
| The existing UI fills the screen | `UISupportsFullScreenInAssistiveAccess` set to `YES` |
| Neither | No key: the system shows the app in a reduced frame the size of a smaller iPhone or iPad, and it still works |

**A streamlined UI**, with the scene:

```swift
@main
struct ExampleApp: App {
    var body: some Scene {
        WindowGroup {
            StandardContentView()
        }
        AssistiveAccess {
            AssistiveAccessContentView()
        }
    }
}
```

- The controls take the prominent Assistive Access style. `assistiveAccessNavigationIcon(systemImage:)` puts an
  icon next to the navigation title in this scene.
- It is a scene of its own: environment objects, model containers and other modifiers on the `WindowGroup`'s
  content do not reach it, so attach them to its content too.
- Build it from `NavigationStack`, `List`, `NavigationLink` and system buttons: the system draws them in the
  Assistive Access style and in the grid or row layout the person chose, with no styling of your own (Xcode's
  *Implementing Assistive Access in iOS* document).
- Show information in more than one way: give every navigation title an icon and every button and link both an
  icon and a title (`Label`).

```swift
AssistiveAccess {
    NavigationStack {
        List {
            NavigationLink { ColorStep() } label: { Label("Draw", systemImage: "hand.draw") }
            NavigationLink { GalleryView() } label: { Label("Gallery", systemImage: "photo.on.rectangle") }
        }
        .navigationTitle("Drawings")
        .assistiveAccessNavigationIcon(systemImage: "paintpalette")
    }
    .environment(store)          // the WindowGroup's modifiers do not reach this scene
}
```

**The existing UI, full screen:**

- The standard UI then fills the space above the Back button, so it must adapt to any size: safe areas, no fixed
  screen sizes. Apple's `app-resizability` covers that adaptation (screen size, safe area and idiom
  assumptions).

## Small adjustments only

- `@Environment(\.accessibilityAssistiveAccessEnabled)` (or `AccessibilitySettings.isAssistiveAccessEnabled`) is
  for small adjustments, such as removing a workflow that cannot work in Assistive Access.
- A separate simplified UI belongs in the `AssistiveAccess` scene, not behind
  `if isAssistiveAccessEnabled { … } else { … }` in the main scene.

## Designing for it

From HIG Accessibility and Xcode's *Implementing Assistive Access in iOS* (in Xcode's `AdditionalDocumentation`):

- keep the core functionality and remove noncritical workflows and elements;
- one interaction per screen: break multistep workflows apart, one decision per screen (pick a colour, then draw);
- ask for confirmation twice before an action that is hard to undo, such as deleting a file; better still, remove
  irreversible actions from this scene where you can;
- no hidden gestures and no timed interactions, such as a view that dismisses itself.

Assistive Access turns off the system edge swipe, so anything reached by an edge swipe (a sidebar, back
navigation) needs a button (Apple's testing article,
https://developer.apple.com/documentation/accessibility/performing-accessibility-testing-for-your-app).

## Previews and device tests

- Preview: `#Preview(traits: .assistiveAccess) { AssistiveAccessContentView() }` (DeveloperToolsSupport, from the
  26 releases).
- Device only: Settings › Accessibility › Assistive Access, add the app, start it. Simulator does not offer
  Assistive Access. Triple-click the side or Home button to leave it.

See also `platforms.md`, `testing.md` and `interface-swiftui`.
