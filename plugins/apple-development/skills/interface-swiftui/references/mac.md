# Mac windows, Settings, menu bar extras and AppKit

Read this when a Mac app declares, opens, sizes or styles windows, adds Settings or a menu bar extra, or mixes
SwiftUI with AppKit. `Window` and its launch and restoration modifiers also exist on visionOS. Menus and commands
are in `menus-and-commands.md`; which platform has which API is in `platforms.md`.

- [Scenes and windows](#scenes-and-windows): palettes, opening and closing, Settings
- [Size, chrome and colour](#size-chrome-and-colour): minimum size, toolbar style, inactive windows, accent colour
- [Touch on a Mac](#touch-on-a-mac) · [Menu bar extras](#menu-bar-extras) · [SwiftUI in an AppKit app](#swiftui-in-an-appkit-app)

## Scenes and windows
- **A palette or inspector window that follows the front window is a `UtilityWindow`** (macOS only). It receives
  the `FocusedValues` of the focused main window, so it reads the model with `@FocusedValue` as commands do
  (`menus-and-commands.md`). It floats above the main windows, hides while the app is inactive, closes with Escape
  when it has focus and adds its own show/hide item to the View menu
  ([UtilityWindow](https://developer.apple.com/documentation/swiftui/utilitywindow)). Do not rebuild it from a
  `Window` with `windowLevel(.floating)` and a model passed by hand.
- **Other secondary windows**, and an inspector or palette on visionOS, where `UtilityWindow` does not exist, are a
  `Window` (one instance) with `.restorationBehavior(.disabled)`, so it is not restored alone after a relaunch, and
  `.defaultLaunchBehavior(.suppressed)`, so the app does not open with it. A first-run window takes
  `.defaultLaunchBehavior(.presented)` ([defaultLaunchBehavior(_:)](https://developer.apple.com/documentation/swiftui/scene/defaultlaunchbehavior(_:))).
  macOS and visionOS only.
- **Give the main `WindowGroup` an `id`** (measured on macOS 27.2). Without one, macOS saves the window's frame under the type name of its root
  view. A `private` view or modifier in that type has a different name at each launch, so the window forgets its size and
  position.
- **Open and close windows through the environment** (macOS, iPadOS and visionOS). `openWindow(id:)` orders a
  `Window` to the front and opens a new window of a `WindowGroup`; `openWindow(id:value:)` brings forward the window
  that already shows that value and opens one only for a new value
  ([OpenWindowAction](https://developer.apple.com/documentation/swiftui/openwindowaction)). Scene ids are unique
  across the app. `dismissWindow(id:)` closes a window; `dismiss` inside a sheet or popover closes that
  presentation, not the window ([Window](https://developer.apple.com/documentation/swiftui/window)). Never search
  `NSApplication.shared.windows` to raise a window: `openWindow` does it.
- **A scene that only code opens takes `.commandsRemoved()`.** Otherwise a `WindowGroup` adds a New … Window item
  to File, a `Window` an item to the Window menu and a `UtilityWindow` its item to View
  ([commandsRemoved()](https://developer.apple.com/documentation/swiftui/scene/commandsremoved())).
- **A `Window` as the main scene quits the app when it closes**; after the last `WindowGroup` window closes the app
  keeps running. Prefer a `WindowGroup` as the main scene; a single `Window` suits an app that cannot show two (a
  video call that holds the camera) ([Window](https://developer.apple.com/documentation/swiftui/window)).
- **Settings is a `Settings` scene**, behind `#if os(macOS)`: it turns on Settings… (⌘,) in the app menu
  ([Settings](https://developer.apple.com/documentation/swiftui/settings)). Not a sheet, a `WindowGroup` or a
  settings button in a toolbar (HIG [Settings](https://developer.apple.com/design/human-interface-guidelines/settings)).
  A view opens it with `SettingsLink`, which brings an open Settings window forward, or with
  `@Environment(\.openSettings)`. Panes are tabs of a `TabView` whose selection lives in `@AppStorage`, so the
  window reopens on the last pane (HIG).

This compiles for macOS, iPadOS and visionOS:

```swift
@main
struct EditorApp: App {
    var body: some Scene {
        WindowGroup("Editor", id: "editor") {
            EditorView()                              // publishes its model with .focusedSceneValue
        }
        #if os(macOS)
        .windowToolbarStyle(.unifiedCompact)
        #endif

        WindowGroup("Note", id: "note", for: Note.ID.self) { $id in
            NoteView(id: id)                          // openWindow(id: "note", value: note.id)
        }
        .commandsRemoved()                            // no File > New Note Window

        #if os(macOS)
        UtilityWindow("Inspector", id: "inspector") {
            InspectorView()                           // reads @FocusedValue(EditorModel.self)
        }

        Settings {
            SettingsView()                            // a TabView whose selection is in @AppStorage
        }
        #elseif os(visionOS)
        Window("Inspector", id: "inspector") { InspectorView() }
            .restorationBehavior(.disabled)           // never reopened alone after a relaunch
            .defaultLaunchBehavior(.suppressed)       // never the window the app opens with
        #endif
    }
}
```

- **Asking for Full Disk Access**: macOS 27.3 no longer opens the `x-apple.systempreferences:` link that ends in
  `Privacy_AllFiles`. Say where the setting is in words, and work with the folders granted: people can now give access to
  some folders or apps only ([macOS 27.3 release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes)).

## Size, chrome and colour
- **A Mac window is as small as its content allows.** `WindowGroup`, `Window` and `DocumentGroup` windows take the
  minimum size of their content (`.contentMinSize`, the default; `windowResizability(.contentSize)` also takes the
  maximum) ([WindowResizability](https://developer.apple.com/documentation/swiftui/windowresizability)). So set the
  minimum where it belongs: `navigationSplitViewColumnWidth(min:ideal:max:)` on the sidebar and content columns,
  `inspectorColumnWidth(min:ideal:max:)` on the inspector, and `frame(minWidth:minHeight:)` on the detail's
  content: on the detail column the column modifier is lost as soon as another modifier, such as `.inspector`,
  wraps it. The window's minimum then follows the columns shown and shrinks when one hides; a frame around the whole
  split view stays fixed.
- **Never write `NSWindow.minSize` or `contentMinSize` from an accessor view.** SwiftUI writes its own minimum again
  whenever the content's minimum changes (a column shows or hides), so the value lasts only until then.
- **A window that changes size with its content** (settings tabs of different heights): `windowResizeAnchor(.top)`
  keeps that edge fixed while SwiftUI animates window and content together; an animated shrink often also needs
  `windowResizability(.contentSize)`
  ([windowResizeAnchor(_:)](https://developer.apple.com/documentation/swiftui/view/windowresizeanchor(_:))). macOS
  only.
- **The toolbar's shape is chosen on the scene** with `windowToolbarStyle(_:)`: `.unified` (toolbar and title on one
  row), `.unifiedCompact` (shorter), `.expanded` (title above the toolbar), and the `showsTitle: false` variants.
  macOS only, like `windowToolbarFullScreenVisibility(.onHover)`; `toolbar(removing: .title)` is not (see
  `system-chrome.md`, "Titles").
- **Shape a window with SwiftUI modifiers, not through `NSWindow`** (macOS only). A window whose design shows no
  title bar (a player, an About window) keeps its title and hides it with `.toolbar(removing: .title)` and
  `.toolbarBackgroundVisibility(.hidden, for: .windowToolbar)`: content reaches the top, the window buttons stay, and
  the title still names the window in the Window menu and for VoiceOver. It then needs another place to drag from:
  `.windowBackgroundDragBehavior(.enabled)` on the scene, or `WindowDragGesture()` on a view with
  `.allowsWindowActivationEvents(true)`
  ([Customizing window styles](https://developer.apple.com/documentation/swiftui/customizing-window-styles-and-state-restoration-behavior-in-macos)).
  `containerBackground(_:for: .window)` sets the window's background, `windowStyle(.plain)` drops the chrome (on
  visionOS too, where it drops the glass), `windowLevel(.floating)` keeps a window above the others, and
  `windowMinimizeBehavior(.disabled)`, `windowResizeBehavior(.disabled)` and `windowFullScreenBehavior(.disabled)`
  each turn off one control. An accessor view that edits `view.window` is only for what no modifier covers.
- **An inactive window looks inactive.** System controls and selection dim on their own; a custom view or style that
  uses the accent colour, sits in a sidebar or offers a destructive action reads `@Environment(\.appearsActive)` and
  desaturates the accent, dims sidebar content and disables destructive buttons when it is `false`.
- **The app's accent colour is a default people can replace.** On macOS the `AccentColor` asset shows only when
  people choose Multicolor in System Settings; otherwise their own accent replaces it
  ([accentColor](https://developer.apple.com/documentation/swiftui/color/accentcolor)). Colour that carries meaning
  (an Accept in green) is `tint(_:)`, which is always respected, never `Color.accentColor`; on macOS a `.bordered`
  button does not show it and a `.borderedProminent` one does
  ([tint(_:)](https://developer.apple.com/documentation/swiftui/view/tint(_:))).

```swift
NavigationSplitView {
    Sidebar()
        .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 320)
} detail: {
    Editor()
        .frame(minWidth: 360, minHeight: 300)        // the detail's minimum comes from its content
        .inspector(isPresented: $showsInspector) {
            Inspector()
                .inspectorColumnWidth(min: 200, ideal: 240, max: 360)
        }
}
// the window's minimum follows the columns shown; nothing touches NSWindow

#if os(macOS)
Window("Player", id: "player") {
    PlayerView()
        .toolbar(removing: .title)                                   // still names the window
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)   // content reaches the top
        .windowMinimizeBehavior(.disabled)
}
.windowBackgroundDragBehavior(.enabled)                              // draggable with no title bar
#endif
```

## Touch on a Mac
A Mac with a touch display, or an iPad through Sidecar, sends direct touches, and touch comes second to the pointer
([HIG Gestures, macOS](https://developer.apple.com/design/human-interface-guidelines/gestures#macOS)):
- **Enlarge the area that takes the tap, not the control.** Size and density stay as they are for the pointer. The
  system's controls already do it.
- **Nothing essential appears only on hover.** Touch never hovers: put the action in the context menu too, which a touch
  and hold opens, or reveal it when someone taps its place, keeping the current selection
  ([HIG Pointing devices](https://developer.apple.com/design/human-interface-guidelines/pointing-devices#macOS)). Do not
  keep hidden controls always visible for touch.
- **Every action also works with keyboard and pointer**; touch is never the only way.

The recognizers are in Apple's `macos-touch-gestures`.

## Menu bar extras
- **In an app with windows, bind the extra to a setting**: `MenuBarExtra(_:systemImage:isInserted:content:)` with an
  `@AppStorage` value. Removing the extra from the menu bar sets the binding to `false`, and the setting lets people
  turn it back on.
- **An app that is only a menu bar extra** is terminated when people remove the extra, and sets `LSUIElement` in its
  Info.plist to stay out of the Dock and the app switcher
  ([MenuBarExtra](https://developer.apple.com/documentation/swiftui/menubarextra)). macOS only.
- The default style shows a menu; `.menuBarExtraStyle(.window)` is for content too rich for one (a grid, a chart).
- When the app must come forward (an extra that opens a window), ask with `NSApplication.shared.activate()`, not
  `activate(ignoringOtherApps:)`, which is marked to be deprecated and still compiles without a warning.

## SwiftUI in an AppKit app
- Add SwiftUI scenes (a `Settings` window, a `MenuBarExtra`) to an AppKit-lifecycle app with
  `NSHostingSceneRepresentation`, registered in `applicationWillFinishLaunching(_:)` through
  `NSApplication.shared.addSceneRepresentation(_:)`; open Settings from AppKit with
  `representation.environment.openSettings()`
  ([NSHostingSceneRepresentation](https://developer.apple.com/documentation/swiftui/nshostingscenerepresentation)).
- A main-menu submenu or a context menu written in SwiftUI is an `NSHostingMenu`, an `NSMenu` subclass. An existing
  `NSGestureRecognizer` joins SwiftUI through `NSGestureRecognizerRepresentable` and `.gesture(_:)`.
- Sizing across the bridge (`sizeThatFits(_:nsView:context:)`, the `sizingOptions` of `NSHostingView` and
  `NSHostingController`, and the window's `contentMinSize` they set) is in `modern-api.md`, "UIKit and AppKit views
  in SwiftUI".
- One `@Observable` model can drive both sides, with no `NSObservationTrackingEnabled` or
  `UIObservationTrackingEnabled` key. In AppKit a view's `updateConstraints()`, `layout()` and `draw(_:)` and a view
  controller's `viewWillLayout()` run again when an observable property they read changes, so no manual
  `needsLayout` or `needsDisplay`
  ([AppKit](https://developer.apple.com/documentation/appkit/updating-views-automatically-with-observation-tracking-in-appkit));
  UIKit does the same in `updateProperties()`, `layoutSubviews()`, `updateConstraints()` and `draw(_:)`, so no
  `setNeedsLayout()` or `setNeedsDisplay()` there either
  ([UIKit](https://developer.apple.com/documentation/uikit/automatic-observation-tracking)).

```swift
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = LightModel()
    private var openSettings: (() -> Void)?

    func applicationWillFinishLaunching(_ notification: Notification) {
        let scenes = NSHostingSceneRepresentation {
            MenuBarExtra("Light", systemImage: "lightbulb", isInserted: Bindable(model).showsInMenuBar) {
                LightControls(model: model)
            }
            Settings { LightSettings(model: model) }
        }
        NSApplication.shared.addSceneRepresentation(scenes)
        openSettings = { scenes.environment.openSettings() }
    }

    @objc func showSettings(_ sender: Any?) { openSettings?() }
}
```

See also `menus-and-commands.md`, `system-chrome.md`, `platforms.md`, `modern-api.md`, `accessibility-swiftui` and
Apple's `building-document-based-swiftui-applications` and `macos-touch-gestures`.
