# Layout without fighting the system

Read this for spacing, sizing, alignment, safe areas, adapting to the space, geometry, custom containers, or
isolation in layout closures. Scroll views and lazy stacks are in `scrolling.md`.

- [Spacing](#spacing): default spacing, the design's scale, the screen-edge inset of a mockup
- [Sizing](#sizing): filled images, `fixedSize`, `layoutPriority`, full-width buttons
- [Alignment](#alignment) · [Safe areas](#safe-areas) · [Adapting to the space](#adapting-to-the-space)
- [Geometry](#geometry) · [Custom containers](#custom-containers)
- [Isolation in layout and scrolling code](#isolation-in-layout-and-scrolling-code-swift-64): `nonisolated` values,
  IDs and tokens

## Spacing
- Fixed-size text frames, `.leading` over `.left` and text styles over point sizes are in Apple's
  `swiftui-specialist` (`localization.md`, "Layout for Localization"); this file covers the rest.
- **Omit the number.** `VStack { … }`, `HStack { … }` and `.padding()` take the platform's default spacing, which
  differs between iOS, macOS, watchOS, tvOS and visionOS and between pairs of views. A literal fixes one platform's
  value on all of them.
- Write a literal only when it comes from the project's central spacing scale (declared once, see
  `shapes-and-styles.md`), never as a fresh number in a view.
- **From a design file, the screen-edge inset is the system margin.** The 16 or 20 pt between a mockup's edge and its
  content, and a 343-pt card in a 375-pt frame, mean "full width minus the margins": write
  `.frame(maxWidth: .infinity)` and inset with the container margin, `.contentMargins(for: .container, edges:
  .horizontal)`, which follows the device (larger on tvOS, uneven beside iPhone Duo's vertical bar). Apple asks to
  apply the guide instead of writing those values
  ([container](https://developer.apple.com/documentation/swiftui/contentmarginguide/container)). It is 27.1: on a
  27.0 target follow `foldables.md`, or use the default `.padding(.horizontal)`. The design's scale is for spacing
  inside components (a card's padding, gaps).

```swift
ProfileCard(profile: profile)
    .padding(Spacing.card)                                  // inside the card: the design's scale
    .frame(maxWidth: .infinity, alignment: .leading)        // "343 of 375" means full width
    .background(.fill.tertiary, in: .rect(cornerRadius: Radius.card))
    .contentMargins(for: .container, edges: .horizontal)   // to the screen edge: the system margin (27.1)
```
- Leave list, form and grouped-section insets to the container's style; change the style rather than the padding.
- **Section headers in title-style capitalization** (`Section("Account Settings")`): Apple's convention for lists,
  tables and forms, so not in capitals and with no `.textCase(.uppercase)`
  ([Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass),
  "Check capitalization in section headers"). iOS, iPadOS and macOS show the string as written; a tvOS form sets it
  in capitals.
- [`Divider`](https://developer.apple.com/documentation/swiftui/divider) draws a line 1 pixel thick, while list row
  separators are 1 point thick: do not mix the two where they should look the same.

## Sizing
Fix the child that reports the wrong size, not the views it pushes around.

| If … | Use … |
|---|---|
| a filled image (`scaledToFill()`) widens its stack and pushes text off screen | `.frame(minWidth: 0)` after its frame, then `.clipped()` |
| text must show every line where its height is limited | `.fixedSize(horizontal: false, vertical: true)` |
| one child must keep its full size first (a title that must not truncate) | `.layoutPriority(1)` on it, a `minWidth` on the others |
| a capsule, badge or card must take the size of its label | `.background(_:in:)` on the label, not a `ZStack` |
| a shape or colour must keep a natural size under `fixedSize()` | `.frame(idealWidth:idealHeight:)` before it |
| a bordered button must span the width, or match its neighbours | `.frame(maxWidth: .infinity)` on the label inside the button |

- A filled image keeps its aspect ratio, so a wide photo reports a width larger than the screen and the stack takes
  it. A frame with only a minimum takes the offered width whenever its child is wider
  ([frame(minWidth:…)](https://developer.apple.com/documentation/swiftui/view/frame(minwidth:idealwidth:maxwidth:minheight:idealheight:maxheight:alignment:))).
- `fixedSize(horizontal: false, vertical: true)` keeps the width from the parent and makes the height the text's
  full wrapped height. On an `HStack` it makes the stack as tall as its tallest child at that width, so a bar beside
  a note matches the note. Use it only where the container can grow: a fixed view can report more than it is
  offered and then overlaps its neighbours. Plain `.fixedSize()` on text in a narrow space puts the whole string on
  one line past the edges.
- A stack offers its highest-priority children all its space minus the minimum its other children need
  ([layoutPriority(_:)](https://developer.apple.com/documentation/swiftui/view/layoutpriority(_:))), so give those a
  sensible minimum or they shrink to nothing.
- Bordered button styles draw their bezel as a background of the label, so a frame after the button widens its slot
  and leaves the bezel at the label's size; a frame on the label content grows both
  ([Creating a tvOS media catalog app](https://developer.apple.com/documentation/swiftui/creating-a-tvos-media-catalog-app-in-swiftui)):
  `Button(action: signUp) { Text("Sign Up").frame(maxWidth: .infinity) }.buttonStyle(.borderedProminent)`.
  The glass styles behave the same. `.buttonSizing(.flexible)` on the button fills the width with no frame on the label.
- A `ZStack` that holds a shape takes the whole space offered, because a shape fills any proposal; a `ZStack`'s
  highest-priority children set its size. `fixedSize()` proposes nothing, and a shape or colour then takes its ideal
  size, 10 × 10 points.

```swift
VStack(alignment: .leading) {
    Image(.harbour)
        .resizable()
        .scaledToFill()
        .frame(height: 240)
        .frame(minWidth: 0)   // report the offered width, not the photo's
        .clipped()            // and draw nothing past it
    Text(trip.title).font(.title)
}
```

## Alignment
- **Align views in different stacks with a custom guide.** Define a `VerticalAlignment` (or `HorizontalAlignment`)
  from your own `AlignmentID` whose default suits the other children, make it the outer stack's alignment, and put
  `.alignmentGuide(_:computeValue:)` on the one nested view that defines the point; the nested stack passes it on
  ([Aligning views across stacks](https://developer.apple.com/documentation/swiftui/aligning-views-across-stacks)).
  Mark one view per nested stack. SF Symbols carry their own optical baseline: an explicit guide is for custom
  artwork.
- **Hang a view off an edge with a guide, not an offset.** A timestamp under a line or a badge above a corner goes
  in an `overlay(alignment:)` with `alignmentGuide` moving its alignment point. The guide works from the view's real
  size and the overlay does not change the layout of the view it decorates; an `offset` with a guessed number breaks
  with Dynamic Type and other languages.

```swift
extension VerticalAlignment {
    private enum EventTitle: AlignmentID {
        static func defaultValue(in d: ViewDimensions) -> CGFloat { d[.firstTextBaseline] }
    }
    static let eventTitle = VerticalAlignment(EventTitle.self)
}

HStack(alignment: .eventTitle) {
    Text(event.start, format: .dateTime.hour().minute()).font(.caption)
    VStack(alignment: .leading) {
        Image(systemName: event.symbol)
        Text(event.title).font(.headline)
            .alignmentGuide(.eventTitle) { $0[.firstTextBaseline] }   // the one view that defines the point
        Text(event.room)
    }
}

Text(line.text)
    .overlay(alignment: .bottomLeading) {
        Text(line.timestamp)
            .font(.caption)
            .alignmentGuide(.bottom) { $0[.top] }   // its top edge sits on the line's bottom edge
    }
```

## Safe areas
Apple's `app-resizability` (`safe-area-task.md`, Rule 13 "SwiftUI safe areas") covers scoping `ignoresSafeArea`,
bars stacked in an `overlay`, padding that stands in for an inset and reading insets from a `GeometryProxy`; this
section adds the choice by intent. Pick by intent:

| Intent | Use |
|---|---|
| A bar of your own over scrolling content | `safeAreaBar(edge:)` (see `system-chrome.md`) |
| Other fixed content beside the main view | `safeAreaInset(edge:)` |
| A deliberate margin that content may scroll into | `safeAreaPadding(_:_:)` |
| Inset what scrolls but keep the scroll indicator at the edge | `contentMargins(_:_:for: .scrollContent)` |
| A background that reaches the screen edge | `.background { … .ignoresSafeArea(…) }` on the background only |
| A fixed-size view that extends into the safe area and must stay against its neighbour | `ignoresSafeArea(_:edges:alignment:)` (27) |
| A floating control over full-bleed content, clear of window controls and rounded corners | `containerCornerOffset(_:sizeToFit:)` |

- Put `ignoresSafeArea` on backgrounds, not on content, and name the edges you mean. Passing the `.container` region
  (`ignoresSafeArea(.container, edges: .top)`) leaves the keyboard region alone, so text fields still move above the
  keyboard.
- A shape-style background (`.background(.indigo)`) already ignores the safe area on every edge; pass
  `ignoresSafeAreaEdges: []` to keep it inside
  ([background(_:ignoresSafeAreaEdges:)](https://developer.apple.com/documentation/swiftui/view/background(_:ignoressafeareaedges:))).
- `padding` on a scroll view shrinks the scrolling region itself, so content no longer scrolls under the bars;
  `contentMargins` with `.scrollContent` insets the content and leaves the indicator where it was
  ([contentMargins(_:_:for:)](https://developer.apple.com/documentation/swiftui/view/contentmargins(_:_:for:))).
- `safeAreaPadding` moves the scroll indicator in with the content. A shape-style background (`.background(.indigo)`)
  still reaches through that padding; a view background (`.background { … }`) stops at it.
- A view that ignores the safe area is offered the larger size; a view with a fixed size does not fill it and can
  leave a gap beside its neighbour. `alignment:` decides where it sits
  ([ignoresSafeArea(_:edges:alignment:)](https://developer.apple.com/documentation/swiftui/view/ignoressafearea(_:edges:alignment:))).
- `containerCornerOffset(_:sizeToFit:)` moves a view off the container's corner insets: window and sheet corner
  radii and system UI such as the iPad and Mac window controls; `sizeToFit: true` shrinks it into the space left. For
  custom layout, `GeometryProxy.containerCornerInsets` gives the insets, zero in a full-screen window without window
  controls ([containerCornerOffset(_:sizeToFit:)](https://developer.apple.com/documentation/swiftui/view/containercorneroffset(_:sizetofit:))).
- Never read the insets from a `GeometryReader` and add them back as padding: the system updates the safe area for
  bars, keyboards, minimizing toolbars and window shapes, and a copied value goes stale.

```swift
content
    .background {
        Color.indigo.ignoresSafeArea(.container, edges: .top)
    }

VStack(spacing: 0) {
    Color.indigo
        .frame(height: 120)
        .ignoresSafeArea(.container, edges: .top, alignment: .bottom)   // stays against Summary
    Summary()
}

CanvasView()
    .ignoresSafeArea()
    .overlay(alignment: .topLeading) {
        ToolPalette().containerCornerOffset(.horizontal)   // clear of window controls and rounded corners
    }
```

## Adapting to the space
Screen, orientation, idiom and scene APIs are in Apple's `app-resizability`. An iPhone app resizes like any window
on iPad, in iPhone Mirroring and on iPhone Duo, so the idiom says nothing about the space; Apple points to size
classes and the container's bounds instead (`app-resizability`, `idiom-task.md`;
[Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo)).

| If … | Use … |
|---|---|
| the same children change between a row and a column | `AnyLayout(HStackLayout())` versus `AnyLayout(VStackLayout())` |
| one of several alternatives must fit | `ViewThatFits` |
| a sidebar may or may not be available | `isTabViewSidebarAvailable` |
| there may be room for two columns | `ViewThatFits` or the container's size |

- **Switch the stack, keep the view**: `AnyLayout` keeps the children's identity and state, and animates between the
  two; `if wide { HStack { … } } else { VStack { … } }` rebuilds them.
- **`ViewThatFits`** picks the first child whose ideal size fits the proposed size on the axes you give
  ([page](https://developer.apple.com/documentation/swiftui/viewthatfits/init(in:content:))). Order the children by
  preference, and make sure the last one always fits (often a scrollable or compact form): the documentation
  promises nothing for the case where none fits. It builds and measures each candidate until one fits, so in the rows
  of a long list keep the candidates few and cheap.
- **Size classes are optional.** Compare with `== .regular` or `== .compact` and treat `nil` deliberately;
  `!= .compact` silently counts `nil` as regular (Apple's `app-resizability`, `idiom-task.md`, "SwiftUI"). Never
  override the size class in the environment to force a layout: the system and the views below read it too.
- **Ask the question you have.** "Is a sidebar available" is `isTabViewSidebarAvailable`; "is there room for two
  columns" is `ViewThatFits` or the container's size. The size class is a coarse proxy for both.
- Keep state above a container that changes with size (a `TabView` that becomes a `NavigationSplitView`, a stack
  that changes axis), so the change does not drop it. Window and scene state lives in `@State` or `@SceneStorage` at
  the scene's root: iPadOS, macOS and visionOS can show several windows of one app.
- iPhone Duo, folds and container margins are in `foldables.md`; its vertical bar is in `vertical-bar.md`.

```swift
@Environment(\.horizontalSizeClass) private var sizeClass

var body: some View {
    let layout = sizeClass == .regular ? AnyLayout(HStackLayout()) : AnyLayout(VStackLayout())
    layout {
        Summary()
        Details()
    }
}
```

## Geometry
Reach for these before `GeometryReader`, which takes all the space offered and changes the layout it measures:

- `containerRelativeFrame(_:count:span:spacing:)`: size a view as a fraction of its scroll view or container, for
  carousels and grids (spacing and paging rules in `scrolling.md`).
- `onGeometryChange(for:of:action:)`: read one `Equatable` value from the geometry (a `Bool`, a rounded width). The
  action runs only when that value changes, so reduce to the smallest value you need. Do not change the observed
  view's size from the action in a way that changes the value back: that loops.
- `visualEffect { content, proxy in … }` and `scrollTransition`: offsets, scales, opacity and blur that depend on
  position, without layout passes.
- A custom `Layout` when the arrangement itself is custom, or when one child's size must set another's (an image as
  tall as two lines of its caption): an `onGeometryChange` that writes `@State` for that costs another update and
  layout pass.
- Scroll position, visibility and scroll geometry are in `scrolling.md`.

## Custom containers
To build a container that numbers, decorates or arranges whatever children it is given:

| If the container needs … | Use … |
|---|---|
| the count, an index or a slice of the children | `Group(subviews:)`: random access, built on demand, so touch only what you need |
| each child handled on its own | `ForEach(subviews:)` |
| the caller's `Section`s with header, content and footer kept apart | `ForEach(sections:)` |
| a child to describe itself (a note, a highlight) | a container value |

- `Group(subviews:)` hands over a section's header and footer as ordinary children, counted and numbered with the rows;
  use `ForEach(sections:)` when they must stay apart.
- Declare it as `extension ContainerValues { @Entry var … }` with a stable default (Apple's `dataflow.md`), set it
  with `.containerValue(\.key, value)` and read it as `subview.containerValues.key`.
- A container value does not escape its closest container: a stack between the child and your container swallows it,
  even a stack with one child ([containerValue(_:_:)](https://developer.apple.com/documentation/swiftui/view/containervalue(_:_:))).
- A subview is a proxy that may already be styled, so a style applied to it can have no effect
  ([Group(subviews:)](https://developer.apple.com/documentation/swiftui/group/init(subviews:transform:))).
- **Store the built view, not the closure.** Take the content as `@ViewBuilder content: () -> Content`, call it in
  `init` and keep the result, or declare `@ViewBuilder var content: Content` as `Steps` does below; never store the
  closure or mark it `@escaping`. A stored closure can capture the parent's state, and SwiftUI then recomputes it
  whenever that state changes ([Understanding and improving SwiftUI performance](https://developer.apple.com/documentation/xcode/understanding-and-improving-swiftui-performance)).
  Action closures (a `Button`'s) and closures that take a parameter (a `ForEach`'s) need not follow this.

```swift
extension ContainerValues {
    @Entry var isStepNote = false
}

struct Steps<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Group(subviews: content) { subviews in
            VStack(alignment: .leading) {
                ForEach(subviews.enumerated(), id: \.element.id) { offset, subview in
                    let number = subviews.prefix(offset).count { !$0.containerValues.isStepNote } + 1
                    HStack(alignment: .firstTextBaseline) {
                        if subview.containerValues.isStepNote {
                            Image(systemName: "info.circle")
                        } else {
                            Text(number, format: .number)
                        }
                        subview
                    }
                }
            }
        }
    }
}

Steps {
    Text("Boil the water")
    Text("Salt it well").containerValue(\.isStepNote, true)   // not numbered
    Text("Add the pasta")
}
```

## Isolation in layout and scrolling code (Swift 6.4)
In the SDK interfaces, the `of` transform of `onGeometryChange` and the closure of `visualEffect` are `@Sendable`,
`Layout` is a `Sendable` protocol and `Shape` a `nonisolated`, `Sendable` one whose `path(in:)` is `nonisolated`
([Shape](https://developer.apple.com/documentation/swiftui/shape)). SwiftUI may call them outside the main actor,
which is what those declarations allow.

- In a target whose default isolation is `MainActor`, declare a custom shape `nonisolated struct Name: Shape`;
  without it the conformance "crosses into main actor-isolated code" and the file does not compile. With it the
  shape compiles under either default. A custom `Layout` compiles without the annotation, because the SDK declares
  `Layout` `@preconcurrency`; so do custom `ShapeStyle` and `ViewModifier` types.
- Inside them, use only the parameters (proxy, subviews, rect) and values captured by copy (`[depth]`).
- Do not read or write `@MainActor` state there; send the result out through the `action` closure, which runs on the
  main actor, or through the view's state. Design tokens read there (radii, spacing) are a `nonisolated enum`
  (`shapes-and-styles.md`, "Design tokens and colours").
- **Your own value and ID types handed to these APIs are `nonisolated` too.** Under default isolation `MainActor` a
  plain `struct Fit: Equatable` or `enum Anchor: Hashable` gets a main-actor conformance, and every API below fails
  with "main actor-isolated conformance of 'Anchor' to 'Hashable' cannot satisfy conformance requirement for a
  'Sendable' type parameter". `nonisolated struct` or `nonisolated enum` fixes it; `UUID`, `Int`, `String` and
  other standard types need nothing. The general rule is in `concurrency-swift`.

| API | Your type must be |
|---|---|
| `onGeometryChange(for:of:action:)` | the value: `Equatable & Sendable` |
| `ScrollPosition(id:)`, `ScrollPosition(idType:)`, `scrollTo(id:anchor:)` | the ID: `Hashable & Sendable` |
| `reorderable(collectionID:)`, `reorderContainer(for:in:isEnabled:move:)` | the collection ID: `Hashable & Sendable` |
| `draggable(containerItemID:)`, `dragContainerSelection(_:)`, `dragContainer(for:itemID:…)` | the item ID: `Hashable & Sendable` |
| `Transferable` (drag and drop, sharing) | the conformance in a `nonisolated extension` (see `drag-and-drop.md`) |
| `.id(_:)`, `scrollPosition(id:)`, `onScrollGeometryChange`, `onScrollTargetVisibilityChange` | anything: they ask only `Hashable` or `Equatable`, so the error shows first at a call above |

```swift
Image(.hero)
    .visualEffect { [depth] content, proxy in
        content.offset(y: -proxy.frame(in: .scrollView).minY * depth)
    }

nonisolated struct ColumnFit: Equatable {   // without `nonisolated` the call below does not compile
    var columns: Int
}

Color.clear
    .onGeometryChange(for: ColumnFit.self) { proxy in
        ColumnFit(columns: max(1, Int(proxy.size.width / 160)))
    } action: { fit = $0 }
```

See also `scrolling.md`, `system-chrome.md`, `shapes-and-styles.md`, `platforms.md`, `concurrency-swift`
(isolation, `Sendable` and task rules beyond this) and Apple's `app-resizability`.
