# Foldables and reserved regions (27.1)

Read this when the app runs on iPhone Duo or the task mentions a fold, the hinge, a two-pane arrangement, reserved
regions, container margins or which half of the display a window is on, or when these APIs meet Mac Catalyst or
previews. Toolbar and tab bar items in the vertical bar are in `vertical-bar.md`.

- [Availability (27.1)](#availability-271) · [Pick the highest level that works](#pick-the-highest-level-that-works)
  · [Two related views: ArrangementView](#two-related-views-arrangementview-271)
- [Reserved regions](#reserved-regions-keeping-content-off-the-fold-271) ·
  [Container margins](#container-margins-that-follow-the-device-271) · [The hinge](#the-hinge-input-never-layout-271)
- [Which half a window is on](#which-half-a-window-is-on-271) · [Checking a fold](#checking-a-fold)

## Availability (27.1)
- Apple's `app-resizability` covers resizing, scenes and multiple windows, iPhone Duo included, and names only
  `toolbarVerticalEdge` of what follows. This file adds the SwiftUI layout APIs of the 27.1 SDKs for a display that
  folds; `vertical-bar.md` adds the bar APIs and their table, under the same rules.
- All of these are `anyAppleOS 27.1`, but 27.1 is a deployment target only on iOS, iPadOS and Mac Catalyst: the
  other SDKs list 27.0, 27.2 and 27.3 (`ValidDeploymentTargets` in `SDKSettings.json`), and Apple warns that 27.1
  there may misbehave ([Xcode 27.2 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes), SDK).
  So from 27.0 either raise the target (27.1 on iOS, iPadOS and Catalyst, 27.2 elsewhere), or keep 27.0, mark the
  type `@available(anyAppleOS 27.1, *)` and show it behind `if #available(anyAppleOS 27.1, *)`, which compiles for
  all six destinations (`iOS 27.1, macOS 27.1, *` fails on watchOS, tvOS and visionOS): a check for a newer release,
  not a fallback for an old one.
- **Mac Catalyst follows the iOS column.** With Xcode 27.3 these APIs build for Catalyst as for iPhone, at a 27.1
  deployment target or behind the same check at 27.0: do not wrap them in `#if !targetEnvironment(macCatalyst)`.
  That wrapper was the workaround for a known issue of Xcode 27.1 and 27.2, which fail to find these APIs for
  Catalyst ([Xcode 27.2 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes),
  Mac Catalyst); on those versions keep Catalyst's deployment target at 27.0 and isolate the code, or move to 27.3.

| API | iOS, iPadOS | macOS | tvOS | watchOS | visionOS |
|---|---|---|---|---|---|
| `ArrangementView`, `arrangementViewStyle`, `overlayArrangementEdge`, `\.overlayArrangementZIndex`, `\.splitArrangementAxis` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `splitArrangementLayoutRatio`, `splitArrangementLayoutSize`, `splitArrangementFixedLayoutSize` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `GeometryProxy.reservedRegions(kind:options:layoutDirectionBehavior:)` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `contentMargins(for: .container, …)`, `GeometryProxy.contentMargins(for:edges:)` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `onHingeChange(isEnabled:_:)`, `DeviceHingeContext` | ✓ | ✓ | ✓ | ✓ | ✓ |

## Pick the highest level that works
- **One layout per width class, not per pose.** Design a compact-width layout for the outer display and a
  regular-width one for the inner display, and let each stretch; do not design a layout for each pose or pick one
  from the hinge. Where the content has levels, the inner display shows one more (list and detail side by side),
  which a `NavigationSplitView` already does
  ([Device poses](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo#Device-poses)).
- **Every pose keeps every function.** People open and close the device while they work, so each pose shows the
  same controls and content: a pose may move or resize them, never remove one.

Most screens need no fold code. Go down this list only as far as the screen requires
([Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo)):

1. System containers and chrome (`NavigationSplitView`, `NavigationStack`, `TabView`, toolbars, sheets, alerts,
   menus) already resize and keep clear of the fold and the cameras.
2. Two related views side by side or layered: `ArrangementView`.
3. A custom view that places its own content (a floating control, explicit frames, a custom `Layout`): reserved
   regions.
4. The hinge angle: only as input, never for layout.

An editor that shows as a sheet when folded and as a column when open keeps its draft above both
(`navigation.md`, "Drafts that outlive a layout change").

## Two related views: ArrangementView (27.1)
- [ArrangementView](https://developer.apple.com/documentation/swiftui/arrangementview) lays out a primary and a
  secondary view from the size class, the orientation and the reserved regions, such as the fold: side by side in
  landscape, stacked in portrait, and resized when the display folds, with no branching code.
- It is a container, so Apple advises against putting it inside another layout container (a scroll view, a list,
  a navigation split view, a grid) and against putting a navigation split view or a tab view inside it.
- **Pick the style from the layout you would write without it.** Two views side by side or stacked (`HStack`,
  `VStack`) are a `.split`; one view layered over another (`ZStack`) is an `.overlay`
  ([Arrangement views](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo#Arrangement-views)).
  With no such layout to start from, go by how the views relate: a split for main and detail, where neither may
  ever be covered; an overlay for a foreground over a background that may be partly covered because it scrolls or
  plays underneath.
- The default style, `.automatic`, resolves to `.split`
  ([automatic](https://developer.apple.com/documentation/swiftui/arrangementviewstyle/automatic)).
  `\.splitArrangementAxis` reads the axis the split chose (`nil` outside a split).
- **Make the primary the view that must work alone.** A split shows only the primary on a closed iPhone Duo held in
  landscape, and either style shows only the primary on every axis left out of `axes(_:)`
  ([SplitArrangementViewStyle](https://developer.apple.com/documentation/swiftui/splitarrangementviewstyle),
  [OverlayArrangementViewStyle](https://developer.apple.com/documentation/swiftui/overlayarrangementviewstyle)).
  When the secondary holds something people need, keep a way to it from the primary (a button that opens it in a
  sheet).

```swift
ArrangementView {
    LibraryList()   // primary: the view that must work alone
} secondary: {
    BookDetail()
        .splitArrangementLayoutRatio(idealHorizontal: 0.6, idealVertical: 0.5)
}
.arrangementViewStyle(.split)
```

- **Limit the axes only when the secondary is optional there.** `.split.axes(.horizontal)` splits in landscape and
  shows only the primary in portrait; that is what it is for.
- **Overlay**: on a flat display the primary sits on top of the secondary; folded, the secondary goes leading (or
  top) and the primary trailing (or bottom). So the primary is the layer in front (the controls), not the backdrop
  (the video). `overlayArrangementEdge(_:)` on a view moves it to the other side when folded: a `HorizontalEdge`
  for a fold in landscape, a `VerticalEdge` for one in portrait, so set both when the arrangement takes both axes.
- `\.overlayArrangementZIndex` gives the view's z-order (higher draws on top) and changes as the device folds, so a
  front layer can switch to a compact form while it covers the backdrop and expand when the fold puts it beside it.
  No page lists the values each layout gets: check them on the iPhone Duo simulator.

```swift
ArrangementView {
    PlaybackControls()                      // primary: on top while the display is flat
        .overlayArrangementEdge(.leading)   // folded in landscape: leading, not trailing
        .overlayArrangementEdge(.top)       // folded in portrait: top, not bottom
} secondary: {
    VideoSurface()
}
.arrangementViewStyle(.overlay)
```

- **Size a split from one pane, or not at all.** With no modifier a split gives both views equal shares.
  `splitArrangementLayoutRatio(_:)` sets one share for both axes, its `minHorizontal:idealHorizontal:…` overload
  different shares side by side and stacked, `splitArrangementLayoutSize(minWidth:…)` a size in points, and
  `splitArrangementFixedLayoutSize(horizontal:vertical:)` the view's ideal size. All are preferences: the
  arrangement uses the values of the view with the highest `layoutPriority`, clamps them to the space left and grows
  the higher-priority view to fill
  ([splitArrangementLayoutRatio(_:)](https://developer.apple.com/documentation/swiftui/view/splitarrangementlayoutratio(_:))).
  Widths in `splitArrangementLayoutSize` apply only side by side and heights only stacked, so give both when the
  split can take either axis; a fixed size can still shrink by priority
  ([Adjust layout sizing](https://developer.apple.com/documentation/swiftui/splitarrangementviewstyle#Adjust-layout-sizing-in-a-split-arrangement)).

```swift
ArrangementView {
    MessageList()
        .splitArrangementLayoutSize(minWidth: 280, idealWidth: 320, minHeight: 240, idealHeight: 300)
        .layoutPriority(1)                  // the higher priority: the split sizes from these values
} secondary: {
    MessageView()
}
.arrangementViewStyle(.split)
```

- A custom `ArrangementViewStyle` applies its changes to `ArrangementView(configuration)` and leaves the arrangement,
  fold included, to that view ([init(_:)](https://developer.apple.com/documentation/swiftui/arrangementview/init(_:))).

## Reserved regions: keeping content off the fold (27.1)
- `GeometryProxy.reservedRegions(kind:options:layoutDirectionBehavior:)` (the last two have defaults) returns the
  [ReservedRegion](https://developer.apple.com/documentation/swiftui/reservedregion) values that intersect the view:
  `.division` where content splits (a hinge's fold), `.occlusion` where hardware or window controls cover content
  (Dynamic Island, camera).
- On iPhone Duo the outer camera is always an active occlusion and grows into the Dynamic Island for Live
  Activities; the inner camera is hidden and is an active occlusion only while a camera is in use, when the
  interface moves aside; the fold is a division that is active only while the device is partly open
  ([Reserved regions](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo#Reserved-regions)).
- Each has `frame`, `margins` and `isActive`. **The frame already includes the margins**: use it as is; adding the
  margins again doubles the gap.
- The frame is in the coordinates of the view whose proxy you read, (0, 0) at its top-leading corner, and can start
  below zero or run past the view's size. Read the regions in the view that places the content, so both use the same
  coordinates. In a custom `Layout`, compute from (0, 0) and add `bounds.origin` only when placing a subview.
- Frames come mirrored for right-to-left layouts, which matches content that flips. Pass
  `layoutDirectionBehavior: .fixed` only for content you place without flipping.
- **An inactive fold has a place, not a width.** By default only active regions come back; `.includeInactive` adds
  the others, and an inactive region still has a frame. While the device is fully open the fold comes back zero
  wide: it tells that a fold exists and where it will fall, not how much room it takes. Use it for decisions that
  must not flip as the device folds, such as an even number of grid columns; leave room only for an inactive region
  with a size, such as the inner camera, so the layout does not jump when it turns on.
- `ReservedRegion` is `Identifiable`, `Hashable` and `Sendable`: pass the regions straight to `ForEach` and return
  `[ReservedRegion]` from an `onGeometryChange` transform, with no wrapper type or index IDs. Its `id` tells whether
  a region from an earlier query is the same one ([id](https://developer.apple.com/documentation/swiftui/reservedregion/id-swift.property)),
  which is what lets a marker that follows the fold animate.

```swift
@State private var folds: [ReservedRegion] = []

ZStack(alignment: .topLeading) {
    Color.clear
    ForEach(folds) { fold in                  // no wrapper: the region is Identifiable
        FoldMarker()
            .frame(width: fold.frame.width, height: fold.frame.height)
            .offset(x: fold.frame.minX, y: fold.frame.minY)
    }
}
.onGeometryChange(for: [ReservedRegion].self) { proxy in
    proxy.reservedRegions(kind: .division, options: .includeInactive)
} action: { folds = $0 }
.animation(.default, value: folds)

ScrollView {
    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: columns)) { … }
}
.onGeometryChange(for: Int.self) { [minCellWidth] proxy in
    let fit = max(1, Int(proxy.size.width / minCellWidth))
    let fold = proxy.reservedRegions(kind: .division, options: .includeInactive)
    return fold.isEmpty ? fit : max(2, fit - fit % 2)   // even: the fold falls between columns
} action: { columns = $0 }
```

### Where to check, and how
- Split views, tab bars, sheets, alerts and context menus already adjust for the fold and the camera. Lists and
  scroll views do not split their rows around the fold; check the division yourself only where that hurts
  ([Choose where to check](https://developer.apple.com/documentation/swiftui/reservedregion#Choose-where-to-check-for-regions)).
- **A fold runs either way.** Partly open like a book it runs top to bottom and the halves sit side by side; set on
  a table like a laptop it runs side to side and they stack. Read the direction from the frame (taller than wide is
  a book), keep each view wholly on one side, leave the frame empty, and fall back to one pane when no active
  division comes back. Prefer `ArrangementView` when the two panes are related views.
- **An occlusion can be anywhere in the view.** For a strip or a floating control, keep only the `.occlusion`
  regions whose frames intersect the rectangle the control will take and move it past the lowest of them; include
  inactive regions when the control must not move as the inner camera turns on
  ([Keep content visible](https://developer.apple.com/documentation/swiftui/reservedregion#Keep-content-visible-around-occlusion-regions)).

```swift
GeometryReader { proxy in                                // two panes, one on each side of the fold
    if let fold = proxy.reservedRegions(kind: .division).first?.frame {
        if fold.height > fold.width {                    // book: the fold runs top to bottom
            HStack(spacing: fold.width) {
                FirstPane().frame(width: max(fold.minX, 0))
                SecondPane().frame(width: max(proxy.size.width - fold.maxX, 0))
            }
        } else {                                         // laptop: it runs side to side
            VStack(spacing: fold.height) {
                FirstPane().frame(height: max(fold.minY, 0))
                SecondPane().frame(height: max(proxy.size.height - fold.maxY, 0))
            }
        }
    } else {
        FirstPane()                                      // flat or closed: one pane
    }
}

GeometryReader { proxy in                                // a strip that clears the cameras
    let strip = CGRect(x: 0, y: 0, width: proxy.size.width, height: stripHeight)
    let cameras = proxy.reservedRegions(kind: .occlusion, options: .includeInactive)
    let clearance = cameras.reduce(0) { lowest, camera in
        camera.frame.intersects(strip) ? max(lowest, camera.frame.maxY) : lowest
    }
    VStack(spacing: 0) {
        ControlStrip()
            .frame(height: stripHeight)
            .padding(.top, clearance)
        Spacer(minLength: 0)
    }
}
```

### Moving content for the fold
- **Move only what must move.** Leave scrolling content (lists, feeds, articles) where it is: moving it between the
  halves breaks its flow. Move fixed elements that would land in the fold, favour small shifts over rearranging, and
  move elements that work together (a menu and the item it belongs to) as one and only a short way, so the link
  stays visible
  ([Split your content](https://developer.apple.com/documentation/swiftui/reservedregion#Split-your-content-at-a-division)).
- **Send each element you place where its purpose fits.** Partly open like a book, transient interface goes to the
  trailing side, near where it shows once the device closes; set on a table, what people watch goes in the top half
  and what they touch in the bottom half.
- **A grid gets an even number of columns** so it divides cleanly at the fold; keep its outer margins and widen only
  the gap at the fold, so each cell sits in one half.

## Container margins that follow the device (27.1)
`contentMargins(for: .container, edges:)` insets content by the system layout margins, 16 to 20 pt on iPhone, larger
on tvOS, and asymmetric on iPhone Duo next to a vertical bar
([container](https://developer.apple.com/documentation/swiftui/contentmarginguide/container)). Use it, or read it
with `proxy.contentMargins(for: .container, edges: .horizontal)`, instead of a fixed horizontal padding; a mockup's
16 or 20 pt from the screen edge is this margin (`layout.md`, "Spacing").

- **A floating control in a corner**: add `alignment:`. The view keeps the size it is proposed and is placed inside
  the margins ([contentMargins(for:edges:alignment:)](https://developer.apple.com/documentation/swiftui/view/contentmargins(for:edges:alignment:))),
  which replaces an `overlay` with a fixed padding.
- **A carousel that rests at the margin but scrolls to the edges**: read the guide and pass the insets to the
  scroll-content margins. `ContentMarginGuide.container` and `ContentMarginPlacement.scrollContent` are different
  types: `contentMargins(for: .scrollContent)` does not exist.

```swift
ZStack {
    MessageList()
    Button("Compose", systemImage: "square.and.pencil") { compose() }
        .buttonStyle(.glassProminent)
        .contentMargins(for: .container, alignment: .bottomTrailing)
}

GeometryReader { proxy in
    ScrollView(.horizontal) {
        LazyHStack { ForEach(cards) { CardView(card: $0) } }
    }
    .contentMargins(.horizontal, proxy.contentMargins(for: .container, edges: .horizontal), for: .scrollContent)
}
```

## The hinge: input, never layout (27.1)
`onHingeChange(isEnabled:_:)` calls its action with the starting context and then on every change, at a pace the
system sets. `context.hinge` is `nil` on a device without one; `status` is `.closed`, `.partiallyOpen` or
`.fullyOpen` (a struct, so a `switch` needs `default`), and `angle` an `Angle`. Use it where the hinge is input: an
effect that follows the folding motion, a game control, an angle readout. Layout follows the fold through
`ArrangementView` and reserved regions, which update during layout
([onHingeChange(isEnabled:_:)](https://developer.apple.com/documentation/swiftui/view/onhingechange(isenabled:_:))).

Pass `isEnabled: false` while the view does not need updates. Turning it off calls the action once more with no
hinge (when the last context had one), so a `nil` hinge does not always mean the device has none: skip that call by
checking your own state, or the readout jumps to its no-hinge value.

```swift
@State private var tracksHinge = true   // false while the view needs no updates

LidIllustration(openness: lidOpenness)
    .onHingeChange(isEnabled: tracksHinge) { _, context in
        guard tracksHinge else { return }                                  // the extra call after turning it off
        guard let hinge = context.hinge else { lidOpenness = 1; return }   // a device without a hinge
        lidOpenness = switch hinge.status {
        case .closed: 0
        case .partiallyOpen: min(max(hinge.angle.degrees / 180, 0), 1)
        default: 1
        }
    }
```

## Which half a window is on (27.1)
- Layout needs the window's size and the regions above, never its position: ask why before working out which half
  of the inner display a Split View window occupies. Pointing at something on the hardware is a reason; arranging
  content is not.
- The hinge cannot tell: `DeviceHingeContext` carries only the hinge's `status` and `angle`.
- Read the fold at the window's root with `reservedRegions(kind: .division, options: .includeInactive,
  layoutDirectionBehavior: .fixed)`: the regions that overlap the view, in its coordinates, inactive ones included
  (the fold is inactive while the device is fully open), unmirrored so left and right do not swap in right-to-left
  languages ([reservedRegions](https://developer.apple.com/documentation/swiftui/geometryproxy/reservedregions(kind:options:layoutdirectionbehavior:))).
  A fold at the window's right edge makes it the left half as drawn.
- Apple's pages do not say what a window that ends at the fold, rather than crossing it, receives: keep a case for
  no region and check on the iPhone Duo simulator before relying on it.

```swift
nonisolated enum FoldPosition: Equatable, Sendable { case atRightEdge, atLeftEdge, inside, noFold }

WindowContent()
    .onGeometryChange(for: FoldPosition.self) { proxy in
        let fold = proxy.reservedRegions(kind: .division, options: .includeInactive,
                                         layoutDirectionBehavior: .fixed).first?.frame
        guard let fold else { return .noFold }                    // no fold reported for this window
        if fold.maxX >= proxy.size.width { return .atRightEdge }  // this window is the left half
        if fold.minX <= 0 { return .atLeftEdge }                  // this window is the right half
        return .inside                                            // the window spans the fold
    } action: { foldPosition = $0 }
```

## Checking a fold
Go through each screen, sheet and popover on the iPhone Duo simulator in Device Hub, or on a device, in every pose
and rotation ([Address common layout and resizing considerations](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo#Address-common-layout-and-resizing-considerations),
[Audit your app in each pose](https://developer.apple.com/documentation/technologyoverviews/adjusting-bar-behavior-on-iphone-duo#Audit-your-app-in-each-pose)):
- Closed in portrait; closed in landscape with the camera on the left and on the right; standing on its edges like
  a tent; partly open like a book; fully open in landscape and in portrait; partly open in portrait on a table.
- On the inner display: Split View with the app on the left and on the right (its bar moves to its outer edge),
  Picture in Picture docked above the app in portrait (the app's height changes), and the keyboard up.
- Look for important items in the overflow menu, controls in the fold, and views, sheets or popovers that sit
  awkwardly after folding or opening. Toolbar items overflow most on the outer display in landscape, and when the
  keyboard or Picture in Picture takes room.

From Xcode 27.3 the preview canvas has an iPhone Duo device category and previews render correctly on it, and the
RenderPreview tool can pick variants such as the inner display partly open
([Xcode 27.3 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_3-release-notes),
Previews). On Xcode 27.1 and 27.2, check fold layouts on the iPhone Duo simulator instead.

See also `vertical-bar.md`, `layout.md`, `system-chrome.md` and Apple's `app-resizability`.
