# Platforms

Read this when the code uses an API that some destination of the target lacks, must branch by platform, adds
visionOS 3D layout or hover, keyboard focus or key handling to a custom view, or tvOS lockups. Mac and visionOS
windows, Settings, menu bar extras and SwiftUI in an AppKit app are in `mac.md`.

- [Branching at compile time](#branching-at-compile-time) · [Availability](#availability-of-the-apis-in-this-skill)
- [Keyboard focus and keys](#keyboard-focus-and-keys): custom controls, `onKeyPress`, exit and move commands
- [visionOS](#visionos): depth, clipping, hover by eye · [tvOS lockups and shelves](#tvos-lockups-and-shelves)
- [Default control sizes](#default-control-sizes-hig)
- [Type-checking a call per destination](#type-checking-a-call-per-destination)

## Branching at compile time
SwiftUI is one framework on seven targets: iOS, iPadOS, Mac Catalyst, macOS, watchOS, tvOS and visionOS. Most of
this skill applies to all of them; this file lists where they differ for the APIs the skill uses.

| If … | Use … |
|---|---|
| an API is missing on a platform | `#if os(...)` around that one modifier or view |
| Mac Catalyst must differ from iPad | `#if targetEnvironment(macCatalyst)`: `os(iOS)` is true for iPhone, iPad **and Mac Catalyst** |
| visionOS must differ | `#if os(visionOS)` |
| the layout depends on the space | size classes, `ViewThatFits`, `isTabViewSidebarAvailable`, not `os(...)` or the device idiom |

- Keep the branch to the one modifier or view that differs. Shared structure stays outside, so a fix lands on every
  platform.
- Layout is not a platform question: an iPad window can be narrow and an iPhone app runs on a Mac. Apple's
  `app-resizability` skill covers idiom, screen and scene APIs.
- Do not test the platform at run time to pick an API; there is nothing to pick at run time on a single target.
- `#if` works inside a modifier chain:

```swift
var body: some View {
    content
        #if os(iOS)   // iPhone, iPad and Mac Catalyst: the only places .onScrollDown exists
        .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
        #endif
}
```

## Availability of the APIs in this skill
With a deployment target of 27.0: "✓" compiles, "–" is unavailable. iOS includes iPadOS.

| API | iOS | Catalyst | macOS | watchOS | tvOS | visionOS |
|---|---|---|---|---|---|---|
| `glassEffect`, `Glass`, `GlassEffectContainer`, glass button styles | ✓ | ✓ | ✓ | ✓ | ✓ | – |
| `glassBackgroundEffect()` | – | – | – | – | – | ✓ |
| `safeAreaBar(edge:)`, `backgroundExtensionEffect()` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `scrollEdgeEffectStyle`, `scrollEdgeEffectHidden` | ✓ | ✓ | ✓ | ✓ | ✓ | – |
| `ConcentricRectangle`, `containerShape`, `AnyShape` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `toolbarMinimizationBehavior(.automatic, for: .navigationBar)` | ✓ | ✓ | – | ✓ | ✓ | ✓ |
| `.onScrollDown`/`.onScrollUp`/`.never`, `.atScrollEdge`, `.enabled`/`.disabled` | ✓ | ✓ | – | – | – | – |
| `tabBarMinimizeBehavior(.onScrollDown)` | ✓ | ✓ | – | – | – | – |
| `tabViewBottomAccessory(isEnabled:)` | ✓ | ✓ | – | – | – | – |
| `ToolbarItem.hidden(_:)` | ✓ | ✓ | ✓ | 27.2 | 27.2 | ✓ |
| `Tab.hidden(_:)` | ✓ | ✓ | ✓ | – | – | ✓ |
| `ToolbarSpacer` | ✓ | ✓ | ✓ | – | – | – |
| `sharedBackgroundVisibility(_:)` | ✓ | ✓ | ✓ | – | – | – |
| `ToolbarOverflowMenu`, `.topBarPinnedTrailing` | ✓ | ✓ | – | – | – | ✓ |
| `visibilityPriority(.high / .low)`, `ToolbarItemVisibilityPriority(higherThan:)`, `(lowerThan:)` | ✓ | ✓ | ✓ | – | – | – |
| `.topBarTrailing`, `.bottomBar` placements | ✓ | ✓ | – | ✓ | ✓ | ✓ |
| `.navigation`, `.principal` placements | ✓ | ✓ | ✓ | – | ✓ | ✓ |
| `ButtonRole.close`, `.confirm` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `toolbarVisibility(_:for: .statusBar)` | ✓ | ✓ | – | – | – | – |
| `TabRole.prominent`, `isTabViewSidebarAvailable` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `.tabViewStyle(.sidebarAdaptable)` | ✓ | ✓ | ✓ | – | ✓ | ✓ |
| `defaultTabBarPlacement(.sidebar)` (no effect on iPadOS) | ✓ | ✓ | – | – | – | ✓ |
| `presentationPlacement(.leading/.center/.trailing)` | ✓ | ✓ | – | – | – | – |
| `navigationTransition(.crossFade)` | ✓ | ✓ | – | ✓ | ✓ | ✓ |
| `navigationTransition(.zoom(sourceID:in:))` | ✓ | ✓ | – | ✓ | ✓ | ✓ |
| `inspector(isPresented:)` | ✓ | ✓ | ✓ | – | – | – |
| `listRowSeparator(_:)` | ✓ | ✓ | ✓ | – | – | ✓ |
| `hoverEffectDisabled(_:)` | ✓ | ✓ | – | – | ✓ | ✓ |
| `dropDestination(for:isEnabled:)` | ✓ | ✓ | ✓ | – | – | ✓ |
| `draggable(containerItemID:)`, `dragContainer`, `dragContainerSelection`, `dragConfiguration` | ✓ | ✓ | ✓ | – | – | ✓ |
| `DragGesture` | ✓ | ✓ | ✓ | ✓ | – | ✓ |
| `dropConfiguration(_:)`, `onDragSessionUpdated(_:)`, `List` row `dropDestination` | ✓ | ✓ | ✓ | – | – | ✓ |
| `DragConfiguration(allowMove:allowDelete:)`, `dragPreviewsFormation`, `dropPreviewsFormation`, `DropConfiguration(operation:destination:)` | – | – | ✓ | – | – | – |
| `navigationSubtitle(_:)` | ✓ | ✓ | ✓ | – | – | – |
| `searchToolbarBehavior(.minimize)` | ✓ | ✓ | – | – | – | ✓ |
| `menuActionDismissBehavior(.disabled)` | ✓ | ✓ | – | – | ✓ | ✓ |
| `contextMenu(forSelectionType:menu:primaryAction:)` | ✓ | ✓ | ✓ | – | – | ✓ |
| `Commands`, `CommandMenu`, `keyboardShortcut(_:)` | ✓ | ✓ | ✓ | – | – | ✓ |
| `searchFocused(_:)`, `searchable(text:isPresented:)`, `toolbar(removing: .title)` | ✓ | ✓ | ✓ | – | – | ✓ |
| `onKeyPress(_:action:)` | ✓ | ✓ | ✓ | – | ✓ | ✓ |
| `onExitCommand(perform:)`, `onMoveCommand(perform:)`, `focusSection()` | – | – | ✓ | – | ✓ | – |
| `hoverEffect(.highlight)` | ✓ | ✓ | – | – | ✓ | ✓ |
| `hoverEffect { effect, isActive, proxy in … }`, `hoverEffectGroup()` | – | – | – | – | – | ✓ |
| `.buttonStyle(.card)` | – | – | – | – | ✓ | – |
| `isSceneCaptured` | ✓ | ✓ | – | – | – | ✓ |
| `WebView`, `quickLookPreview` (with the second import) | ✓ | ✓ | ✓ | – | – | ✓ |
| `ShaderLibrary`, `colorEffect`, `distortionEffect`, `layerEffect` | ✓ | ✓ | ✓ | – | ✓ | ✓ |
| `containerCornerOffset`, `concentricCornerRadii`, `ignoresSafeArea(_:edges:alignment:)`, `contentMargins(_:_:for:)` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ |
| `Window`, `restorationBehavior(_:)`, `defaultLaunchBehavior(_:)`, `windowStyle(.plain)` | – | – | ✓ | – | – | ✓ |
| `openWindow`, `dismissWindow`, `commandsRemoved()`, `InspectorCommands`, `ToolbarCommands` | ✓ | ✓ | ✓ | – | – | ✓ |
| `windowResizeAnchor(_:)`, `windowToolbarStyle(_:)`, `windowToolbarFullScreenVisibility(.onHover)` | – | – | ✓ | – | – | – |
| `UtilityWindow`, `Settings`, `SettingsLink`, `MenuBarExtra`, `windowLevel(_:)`, `WindowDragGesture`, `onDeleteCommand(perform:)` | – | – | ✓ | – | – | – |
| `rotation3DLayout`, `depthAlignment`, `scaledToFit3D`, `spatialOverlay`, `perspectiveRotationEffect`, `transform3DEffect` | – | – | – | – | – | ✓ |
| `preferredWindowClippingMargins`, `\.windowClippingMargins`, `scrollInputBehavior(_:for: .look)` | – | – | – | – | – | ✓ |

"27.2" means the API arrives in that release on that platform: raise that platform's deployment target to 27.2, or
leave the item visible there. The iPhone Duo APIs of 27.1 have their own tables in `foldables.md` and
`vertical-bar.md`.

- **"Cannot find 'X' in scope" for a SwiftUI view usually means a missing second import.** Views and modifiers that
  join SwiftUI with another framework (`WebView` (WebKit), `Map` (MapKit), `VideoPlayer` (AVKit), `PhotosPicker`
  (PhotosUI), `quickLookPreview` (QuickLook), `ProductView` (StoreKit), `Model3D` and others) come from cross-import
  overlays, which load only in a file that imports both modules; another file of the target importing the framework
  does not help. The grep in SKILL.md, "Check a symbol", misses them: search
  `.../Frameworks/_*_SwiftUI.framework/Modules/*.swiftmodule/*.swiftinterface`. A per-destination probe of such a
  symbol imports the framework too.
- `appearsActive` compiles everywhere and varies on macOS and iPad. Its page says that it is always `true` outside macOS
  ([appearsActive](https://developer.apple.com/documentation/swiftui/environmentvalues/appearsactive)), but on iPadOS
  27.3, with two windows on screen, only the front one reads `true`, while `scenePhase` is `.active` in both.

## Keyboard focus and keys
How a custom view takes focus and handles keys. Full Keyboard Access, focus order, labels and traits are in
`accessibility-swiftui`.

- **A swatch, tile or card that acts on a click or tap is a `Button` with a `ButtonStyle`**, not a view with
  `onTapGesture` ([onTapGesture(count:perform:)](https://developer.apple.com/documentation/swiftui/view/ontapgesture(count:perform:))).
  It takes focus as system buttons do: `Button`, `Toggle` and `NavigationLink` need no `focusable`.
- **A view that must stay a gesture view** (a canvas tool built on a gesture) gets
  `.focusable(interactions: .activate)`, plus the button trait and a default accessibility action
  (`accessibility-swiftui`). On iOS, iPadOS and macOS it then takes keyboard focus only when keyboard navigation is
  on for all controls, as system buttons do; on tvOS and watchOS always
  ([activate](https://developer.apple.com/documentation/swiftui/focusinteractions/activate)). A bare `.focusable()`
  turns on every interaction, `.edit` included, so the view also takes focus on a tap or click: keep it for views
  that receive typing or the Digital Crown
  ([focusable(_:interactions:)](https://developer.apple.com/documentation/swiftui/view/focusable(_:interactions:))).
- **Keys reach only a focused view.** `onKeyPress` runs while its view has focus, so a view that handles keys (Space
  to play, arrows to move) is focusable too; return `.handled` to consume the key and `.ignored` to pass it on
  ([onKeyPress(_:action:)](https://developer.apple.com/documentation/swiftui/view/onkeypress(_:action:))).
- **Exit and move commands** have their own modifiers, on macOS and tvOS only: `onExitCommand` (Escape on the Mac,
  Menu on the Siri Remote) and `onMoveCommand`. Menu commands keep `keyboardShortcut` (`menus-and-commands.md`).

```swift
struct SwatchStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)   // the look only; focus and traits stay the Button's
    }
}

Button { select(swatch) } label: {
    SwatchTile(swatch: swatch)
}
.buttonStyle(SwatchStyle())                      // not onTapGesture: a Button takes focus by itself
.accessibilityLabel(swatch.name)                 // a colour alone has no name

PlayerSurface(player: player)
    .focusable()                                 // keys reach only a focused view
    .onKeyPress(.space) {
        player.togglePlayback()
        return .handled                          // consumed; .ignored passes it on
    }
    #if os(macOS) || os(tvOS)
    .onExitCommand { isShowingInfo = false }     // Escape on the Mac, Menu on the Siri Remote
    #endif
```

## visionOS
- No Liquid Glass: `glassEffect` and the glass button styles are unavailable; see `liquid-glass.md`.
- Secondary windows (`Window` with its restoration and launch behaviour, `windowStyle(.plain)`) are in `mac.md`,
  "Scenes and windows"; those rules hold on visionOS too.
- **Effects do not move neighbours.** `rotation3DEffect`, `scaleEffect` and `offset` change only the drawing. When
  the layout must make room for the rotated bounds, use
  `rotation3DLayout(_:axis:)`, which sizes the view to a box that contains the rotation
  ([rotation3DLayout(_:axis:)](https://developer.apple.com/documentation/swiftui/view/rotation3dlayout(_:axis:))).
  Shared code with flat platforms: `graphics-effects.md`, "3D rotation across platforms".
- **Depth alignment.** A layout places its children in depth by its `depthAlignment(_:)`: `.front` brings a caption
  in front of a model. `scaledToFit3D()` after `resizable()` keeps a `Model3D` in proportion in its space, and
  `spatialOverlay(alignment:content:)` adds views inside a view's 3D bounds.
- **Clipping margins** (`preferredWindowClippingMargins(_:_:)`) work only in volumetric windows. They are a request:
  content there gets no events and may be clipped at any time, so size the effect from
  `@Environment(\.windowClippingMargins)`
  ([preferredWindowClippingMargins(_:_:)](https://developer.apple.com/documentation/swiftui/view/preferredwindowclippingmargins(_:_:))).
- **Scroll by looking** in reading-heavy scroll views: `.scrollInputBehavior(.enabled, for: .look)`.
- **Eyes do not hover.** `onHover` reports a pointer (trackpad or mouse) over the view, and visionOS never tells the
  app where people look (HIG [Eyes](https://developer.apple.com/design/human-interface-guidelines/eyes)), so a
  control revealed through `onHover` and `@State` never appears for someone using their eyes. Reveal it with a hover
  effect, which the system applies when a pointer is over the view or someone looks at it: the closure form of
  `hoverEffect` on the control and `hoverEffectGroup()` on the row, so looking anywhere on the row shows it
  ([CustomHoverEffect](https://developer.apple.com/documentation/swiftui/customhovereffect),
  [hoverEffectGroup()](https://developer.apple.com/documentation/swiftui/view/hovereffectgroup())). Both exist only
  on visionOS. Without the group the control never appears, not even when aimed at directly (visionOS 27.3
  simulator). The effect runs outside the app's process, so the app cannot read whether it is shown: keep a named
  accessibility action for the control (`accessibility-swiftui`).

```swift
import SwiftUI
import RealityKit   // Model3D comes from the RealityKit overlay

VStackLayout().depthAlignment(.front) {   // the caption sits in front of the model
    Model3D(named: "Rocket") { model in
        model.resizable().scaledToFit3D()
    } placeholder: {
        ProgressView()
    }
    .rotation3DLayout(.degrees(isTilted ? 45 : 0), axis: (x: 0, y: 0, z: 1))   // neighbours make room
    RocketCaption()
}

HStack {
    Text(page.title)
    Spacer()
    Button("Bookmark", systemImage: "bookmark") { page.isBookmarked.toggle() }
        .labelStyle(.iconOnly)
        #if os(visionOS)
        .hoverEffect { effect, isActive, _ in effect.opacity(isActive ? 1 : 0) }   // shown while looked at
        #endif
}
#if os(visionOS)
.hoverEffectGroup()          // looking anywhere on the row reveals the button
#endif
```

## tvOS lockups and shelves
From [Creating a tvOS media catalog app in SwiftUI](https://developer.apple.com/documentation/swiftui/creating-a-tvos-media-catalog-app-in-swiftui):

- **A poster or thumbnail is a `Button` with `.buttonStyle(.borderless)` whose label is an `Image` followed by a
  `Text`**, not a `Label`, which usually lays out in a row. The style lifts the first image with the system focus
  effect and moves the title out of its way; to lift another subview (a symbol with its background, custom artwork),
  put `.hoverEffect(.highlight)` on it. A `.focusable()` view that scales itself on focus gets none of it.
- **Lockups dense with text** take `.buttonStyle(.card)` (tvOS only): a platter, no padding, a subtler motion.
- **In a shelf**, `.scrollClipDisabled()` on the horizontal scroll view lets the focused lockup grow past it; set the
  button style once on the shelf, and size items with `containerRelativeFrame` on the image. Fewer items at
  accessibility text sizes and focus sections are in `accessibility-swiftui`.

```swift
ScrollView(.horizontal) {
    LazyHStack(spacing: 40) {
        ForEach(movies) { movie in
            Button { open(movie) } label: {
                Image(movie.poster)                 // lifted on focus
                    .resizable()
                    .aspectRatio(2 / 3, contentMode: .fit)
                    .containerRelativeFrame(.horizontal, count: 6, spacing: 40)
                Text(movie.title)                   // moves out of the image's way
            }
        }
    }
}
.scrollClipDisabled()        // the focused poster grows past the shelf
.buttonStyle(.borderless)    // one style for the whole shelf
```

## Default control sizes (HIG)
From the HIG ([Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility), "Offer
sufficiently sized controls"):

| Platform | Default control size | Minimum control size |
|---|---|---|
| iOS, iPadOS | 44 × 44 pt | 28 × 28 pt |
| macOS | 28 × 28 pt | 20 × 20 pt |
| tvOS | 66 × 66 pt | 56 × 56 pt |
| visionOS | 60 × 60 pt | 28 × 28 pt |
| watchOS | 44 × 44 pt | 28 × 28 pt |

System controls already meet these. For a custom control, enlarge the hit area without growing the layout
(`contentShape`), not with a `frame(minWidth:minHeight:)` that pushes neighbours; the technique and its checks are
in `accessibility-swiftui`. On macOS a `contentShape` inset does not enlarge a `Button`'s click area past its label;
a larger label frame does (`accessibility-swiftui`, `input.md`).

## Type-checking a call per destination
Type-check a small file per destination. It takes seconds and settles availability for the SDK installed:

```sh
cat > /tmp/probe.swift <<'EOF'
import SwiftUI
struct Probe: View {
    var body: some View { Text("x").toolbarMinimizationBehavior(.automatic, for: .navigationBar) }
}
EOF
for d in iphonesimulator:arm64-apple-ios27.0-simulator macosx:arm64-apple-macos27.0 \
         watchsimulator:arm64-apple-watchos27.0-simulator appletvsimulator:arm64-apple-tvos27.0-simulator \
         xrsimulator:arm64-apple-xros27.0-simulator; do
  sdk=${d%%:*}; target=${d#*:}
  xcrun swiftc -typecheck -sdk "$(xcrun --sdk $sdk --show-sdk-path)" -target $target /tmp/probe.swift \
    >/dev/null 2>&1 && echo "$sdk ok" || echo "$sdk FAIL"
done
```

- On a failure, run the same command without the redirect: the compiler names the unavailable symbol.
- For Mac Catalyst use the `macosx` SDK with target `arm64-apple-ios27.0-macabi` and add
  `-Fsystem "$SDK/System/iOSSupport/System/Library/Frameworks"`.
- For a file of a test target, in this probe or in SKILL.md's "Compiled" check: a test target has no default
  isolation; Swift Testing also needs `-F <platform>/Developer/Library/Frameworks` and
  `-plugin-path <toolchain>/usr/lib/swift/host/plugins/testing`.

See also `mac.md`, `system-chrome.md`, `liquid-glass.md`, `off-switches.md`, `graphics-effects.md`,
`drag-and-drop.md`, `accessibility-swiftui` and Apple's `app-resizability`.
