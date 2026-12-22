# Scroll views and lazy stacks

Read this when the code reads or sets a scroll position, reacts to what is visible, pages, builds a carousel, loads
more at the end, chooses between a stack and a lazy stack, or tracks which row's swipe actions are open. Insets of
scroll content are in `layout.md` ("Safe areas"); row identity and `ForEach` rules are in Apple's
`swiftui-specialist` (`foreach.md`).

## Stack or lazy stack
- **Start with `VStack` or `HStack`** inside the `ScrollView`, and switch to `LazyVStack` or `LazyHStack` when
  profiling shows a gain. A stack builds and measures every child, so its layout is exact; a lazy stack builds rows
  as they come on screen and computes their geometry only then
  ([Creating performant scrollable stacks](https://developer.apple.com/documentation/swiftui/creating-performant-scrollable-stacks)).
- **Building a row does not mean it is visible.** While a person scrolls, a lazy stack builds the next row early: its
  `init` and `body` can run several frames before `onAppear` and `.task`. Keep both free of side effects.
- **In a lazy stack, decide by what is visible, not by offset.** The content size and the offsets of rows not built
  yet are estimates, so a threshold such as `contentOffset.y > 600` drifts while the person scrolls. Ask which rows
  are visible (below) instead.
- **Give lazy rows a predictable size.** The stack has measured only the rows it has built, so a row that grows
  once its content arrives, or a card taller than the ones before it, changes a layout already on screen. Reserve
  the space: `lineLimit(_:reservesSpace:)` for text, a fixed frame on the cross axis for media.
- **A `LazyHStack` in a horizontal scroll view takes its height from its first item** (iOS 27.3). Taller items after it are cut off,
  even when they are on screen: give the items one height, or use `HStack`.
- **Keep what a lazy row draws inside its frame.** An overlay or offset that reaches past it disappears as soon as the
  row's own frame leaves the screen.

```swift
ScrollView(.horizontal) {
    LazyHStack(alignment: .top) {
        ForEach(photos) { photo in
            VStack(alignment: .leading) {
                Thumbnail(photo: photo)
                Text(photo.caption).lineLimit(2, reservesSpace: true)   // every card as tall as two lines
            }
            .frame(width: 160)
        }
    }
}
```

## Position
- Create the position with the row's ID type and mark the stack `.scrollTargetLayout()`; only then does
  `viewID(type:)` follow the person's scrolling
  ([ScrollPosition](https://developer.apple.com/documentation/swiftui/scrollposition)). After they scroll, read
  `viewID(type:)` and `isPositionedByUser`; `edge`, `point`, `x` and `y` describe a position you set.
- The `anchor` of `scrollPosition(_:anchor:)` picks the row it reports and how `scrollTo(id:)` aligns: `.bottom`
  reports the bottom-most visible row, which suits a chat.
- `defaultScrollAnchor(_:)` sets where the view starts; `defaultScrollAnchor(_:for:)` sets it per role
  (`.initialOffset`, `.sizeChanges`, `.alignment` of content smaller than the view)
  ([defaultScrollAnchor(_:for:)](https://developer.apple.com/documentation/swiftui/view/defaultscrollanchor(_:for:))).
- A custom ID type (an enum of sections) is `nonisolated` under default isolation `MainActor`: see `layout.md`,
  "Isolation in layout and scrolling code".

```swift
@State private var position = ScrollPosition(idType: Message.ID.self)

var body: some View {
    let isAtLatest = position.viewID(type: Message.ID.self) == messages.last?.id
    ScrollView {
        LazyVStack {
            ForEach(messages) { MessageRow(message: $0) }
        }
        .scrollTargetLayout()                          // without it, viewID never updates
    }
    .scrollPosition($position, anchor: .bottom)        // reports and aligns the bottom-most row
    .defaultScrollAnchor(.bottom)                      // opens at the latest message
    .defaultScrollAnchor(.top, for: .alignment)        // a short thread stays at the top
    .safeAreaBar(edge: .bottom) {
        Button("Latest", systemImage: "arrow.down") {
            guard let last = messages.last else { return }
            withAnimation { position.scrollTo(id: last.id, anchor: .bottom) }
        }
        .opacity(isAtLatest ? 0 : 1)                   // hidden, so also out of reach and out of VoiceOver
        .allowsHitTesting(!isAtLatest)
        .accessibilityHidden(isAtLatest)
    }
}
```

## Visibility
- **One item**: `onScrollVisibilityChange(threshold:)` on it. The action runs when the visible share crosses the
  threshold (0.5 by default), and once on appearance if it is already past it
  ([onScrollVisibilityChange(threshold:_:)](https://developer.apple.com/documentation/swiftui/view/onscrollvisibilitychange(threshold:_:))).
  Use it to start and stop a video or an effect on a card.
- **The set of visible rows**: `onScrollTargetVisibilityChange(idType:threshold:)` on the scroll view, with
  `.scrollTargetLayout()` on the stack. Apple's page example writes `for:`; the SDK label is `idType:`.
- Both are cheaper and steadier than deriving visibility from `onScrollGeometryChange`, which runs its transform on
  every offset change.

```swift
ScrollView {
    LazyVStack {
        ForEach(clips) { ClipRow(clip: $0) }
    }
    .scrollTargetLayout()
}
.onScrollTargetVisibilityChange(idType: Clip.ID.self, threshold: 0.8) { visible in
    player.play(only: visible)   // the rows at least 80 % on screen
}
```

## Scroll geometry
`onScrollGeometryChange(for:of:action:)` runs its action only when the value you derive changes: reduce the
geometry to that value.

- **At the top**: `contentOffset.y + contentInsets.top <= 1`.
- **Near the end**: `contentSize.height + contentInsets.bottom - visibleRect.maxY` is the distance left, zero or
  less at the end and also when the content is too short to scroll. For load-more, put the content height in the
  value beside the `Bool`: a lone "near the end" stays `true` after a page is appended while the person is still
  there, so the action never runs again. For one known row, `onScrollVisibilityChange` is simpler.

```swift
.onScrollGeometryChange(for: Bool.self) { geometry in
    geometry.contentOffset.y + geometry.contentInsets.top <= 1
} action: { _, isAtTop in
    showsJumpToTop = !isAtTop
}

struct NearEnd: Equatable {
    var isNear: Bool
    var contentHeight: CGFloat   // grows when a page arrives, so the action runs again
}

.onScrollGeometryChange(for: NearEnd.self) { geometry in
    let remaining = geometry.contentSize.height + geometry.contentInsets.bottom - geometry.visibleRect.maxY
    return NearEnd(isNear: remaining < 400, contentHeight: geometry.contentSize.height)
} action: { _, new in
    if new.isNear { loader.loadNextPage() }   // returns at once while a page is loading
}
```

Scroll offset through preference keys predates these modifiers and is not needed.

## Paging and carousels
- **Full pages**: `.scrollTargetBehavior(.paging)` stops at multiples of the container's size, so the stack takes
  `spacing: 0` and each page `.containerRelativeFrame(.horizontal)`. A stack spacing pushes every page a little
  further from its stop; put the visible gap inside the page, before `containerRelativeFrame`
  ([PagingScrollTargetBehavior](https://developer.apple.com/documentation/swiftui/pagingscrolltargetbehavior)).
- **Several cards per screen**: in `containerRelativeFrame(_:count:span:spacing:)` the spacing only enters the size
  formula; the stack draws the gaps. Pass the same value to both, or the cards no longer divide the container.
- The container is the nearest scroll view, `List`, tab, `NavigationStack`, split-view column or window, minus its
  safe area, so inset a carousel with `safeAreaPadding` rather than padding the cards
  ([containerRelativeFrame(_:count:span:spacing:alignment:)](https://developer.apple.com/documentation/swiftui/view/containerrelativeframe(_:count:span:spacing:alignment:))).

```swift
ScrollView(.horizontal) {
    LazyHStack(spacing: 0) {                       // paging stops at multiples of the container's width
        ForEach(pages) { page in
            PageView(page: page)
                .padding(.horizontal)              // the visible gap lives inside the page
                .containerRelativeFrame(.horizontal)
        }
    }
}
.scrollTargetBehavior(.paging)

ScrollView(.horizontal) {
    LazyHStack(spacing: Spacing.card) {           // the stack draws the gaps…
        ForEach(photos) { photo in
            PhotoCard(photo: photo)
                .containerRelativeFrame(.horizontal, count: 3, span: 2, spacing: Spacing.card)   // …the frame only subtracts them
        }
    }
}
.safeAreaPadding(.horizontal)                      // inset the carousel, not the cards
```

## Swipe actions outside a list
`swiftui-whats-new-27` has the API (`swipeActionsContainer()`). When another row opens, `onPresentationChanged` calls the
new row with `true` before the old one with `false`, so its `revealed = isPresented ? id : nil` ends as `nil` with a row
open (measured on iOS 27.3). Clear the value only if it is still that row's:

```swift
ScrollView {
    LazyVStack {
        ForEach(messages) { message in
            MessageRow(message: message)
                .swipeActions {
                    Button("Archive", systemImage: "archivebox") { archive(message) }
                } onPresentationChanged: { isPresented in
                    if isPresented { revealed = message.id } else if revealed == message.id { revealed = nil }
                }
        }
    }
}
.swipeActionsContainer()
```

See also `layout.md` (safe areas, geometry, isolation), `foldables.md` (a carousel at the container margins),
`drag-and-drop.md` (lazy containers as drag sources) and Apple's `swiftui-whats-new-27` (`swipe-actions.md`,
`reorderable.md`).
