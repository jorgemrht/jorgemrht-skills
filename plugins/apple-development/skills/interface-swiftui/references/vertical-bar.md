# The vertical bar on iPhone Duo (27.1)

Read this when toolbar or tab bar items can land in iPhone Duo's vertical bar: where the bar sits, which items move
there, an item that changes between states, a custom view in the bar, a split view's columns, sheets, overflow and
turning the bar off. Folds, arrangements and reserved regions are in `foldables.md`; safe areas, uneven side insets
and reading the bar's edge to inset content are in Apple's `app-resizability`.

## Availability (27.1)

| API | iOS, iPadOS | macOS | tvOS | watchOS | visionOS |
|---|---|---|---|---|---|
| `toolbarVerticalBehavior(.automatic / .disabled)`, `\.toolbarVerticalEdge`, `axisBehavior(.automatic)`, `toolbarVerticalCompressionBehavior(.automatic)` | ✓ | ✓ | ✓ | ✓ | ✓ |
| `axisBehavior(.horizontalOnly / .verticalPreferred)`, `toolbarVerticalCompressionBehavior(.prefersToolbarItems / .prefersTabBar)` | ✓ | – | – | – | – |

- All are `anyAppleOS 27.1` and Mac Catalyst follows the iOS column: with a 27.0 deployment target, or on Xcode 27.1
  and 27.2 with Catalyst, follow `foldables.md`, "Availability (27.1)". Shared code wraps the second row in
  `#if os(iOS)`.
- They change bars only on a device that shows a vertical bar, so they need no device check. Visibility priority is
  the exception: it applies wherever a toolbar shows (`system-chrome.md`, "Keep the important actions in the bar")
  ([Adjusting bar behavior on iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/adjusting-bar-behavior-on-iphone-duo)).

## Where the bar sits
On iPhone Duo the system shows navigation and toolbar items, then tab bar items, in one column at the side: on the
outer display, and on the inner display in landscape; the inner display in portrait keeps horizontal bars. Builds
from Xcode 27.1 or later get it.

- **Never assume the trailing edge.** On the outer display the bar sits on the camera's side, so a device closed in
  landscape with the camera on the left has it on the left. In Split View each app has it on its own outer edge, so
  the left app has it on the left. And it keeps its physical side in right-to-left languages
  ([Vertical controls](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo#Vertical-controls)).
  Place a custom bar or palette beside it from `\.toolbarVerticalEdge` and the safe area (Apple's
  `app-resizability`): a hard-coded `.trailing` puts it on the far side from the bar in all three cases.
- **Only container bars move**: `.toolbar` on a view inside a `NavigationStack` or `NavigationSplitView` (a tab's
  content needs its own stack, `navigation.md`), and the `TabView`'s own tab bar
  ([Optimize bars for vertical presentation](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo#Optimize-bars-for-vertical-presentation)).
  In a tab with no stack, the items for the top do not show at all and `.bottomBar` items stay in a horizontal bar.
  A bar of your own in an `overlay` or `safeAreaBar` never moves; for a hero image under the vertical bar, use
  `backgroundExtensionEffect()`.
- **Sheets, inspectors and split views.** On the inner display a `.center` or `.leading` sheet
  (`presentationPlacement(_:)`) gets horizontal bars and a `.trailing` one a vertical bar; on the outer display
  sheets get vertical bars. Inspectors keep horizontal bars; in a split view, the sidebar and content columns get
  horizontal bars and the detail column a vertical one (same page).
- **Keep a pane's actions with its pane.** Attach each column's actions to that column's view: filter on the list,
  archive and reply on the message. Do not lift the list's actions into the detail's toolbar to get them into the
  side column: above the list they show what they act on
  ([Vertical controls](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo#Vertical-controls)).

```swift
NavigationSplitView {
    MessageList()
        .toolbar {                                   // acts on the list: stays above it
            Button("Filter", systemImage: "line.3.horizontal.decrease") { isFiltering.toggle() }
        }
} detail: {
    MessageView()
        .toolbar {                                   // acts on the message: can go to the side
            Button("Archive", systemImage: "archivebox") { archive() }
            Button("Reply", systemImage: "arrowshape.turn.up.left") { reply() }
        }
}
```

## Which items move there
- With `.automatic` axis behaviour, items with an image can go vertical; title-only items and custom views (a
  `ProgressView`, a custom `HStack`) stay in a horizontal bar
  ([automatic](https://developer.apple.com/documentation/swiftui/toolbaritemaxisbehavior/automatic)). Give actions
  a title and a symbol (`Button("Sync", systemImage: …)`): the vertical bar shows the symbol, the overflow menu
  both. A `Menu` with a title and a symbol is a standard item too and moves like a `Button`
  ([Present custom views vertically](https://developer.apple.com/documentation/technologyoverviews/adjusting-bar-behavior-on-iphone-duo#Present-custom-views-vertically)).
- **Prefer a symbol; keep text only where it is the information.** Text keeps an item horizontal, so keep text-only
  items few. Drop text that repeats the symbol, and carry a count as `.badge(_:)` on the button rather than text in
  its label. Keep text that says something of its own (a basket's total), and with it the item in the horizontal
  bar, where text buttons and segmented pickers stay too.
- **Keyboard items stay with the keyboard.** Keep a field's accessory items in `.keyboard` placement, attached to the
  keyboard; do not move them into the screen's toolbar to reach the side column.

```swift
.toolbar {
    ToolbarItem(placement: .topBarTrailing) {
        Menu("Format", systemImage: "textformat") {   // title and symbol: can go vertical
            Button("Bold", systemImage: "bold") { toggleBold() }
        }
    }
    ToolbarItem(placement: .keyboard) {               // stays with the keyboard
        Button("Insert Link", systemImage: "link") { insertLink() }
    }
}
```

## An item that changes between states
An item whose states differ in kind (Select and a checkmark Done, Sync and a spinner) jumps between the horizontal
bar and the column as it changes
([Keep controls in place](https://developer.apple.com/documentation/technologyoverviews/adjusting-bar-behavior-on-iphone-duo#Keep-controls-in-place-as-their-state-changes)):
- **First give both states a symbol** (and a title), so the item can stay in the column in both.
- **When one state must be text**, keep both states in one `ToolbarItem` with `.axisBehavior(.horizontalOnly)`. A
  `.horizontalOnly` item is not shown at all where no horizontal bar is present
  ([ToolbarItemAxisBehavior](https://developer.apple.com/documentation/swiftui/toolbaritemaxisbehavior)).
- **When one state is a custom view** that works in a narrow column, use `.axisBehavior(.verticalPreferred)` (next
  section).
- Items that do not depend on each other need neither: a symbol item next to a text item may sit on different axes.

```swift
ToolbarItem(placement: .topBarTrailing) {          // a symbol in both states: stays vertical
    Button(isSelecting ? "Done" : "Select",
           systemImage: isSelecting ? "checkmark.circle.fill" : "checkmark.circle") {
        isSelecting.toggle()
    }
}
ToolbarItem(placement: .topBarTrailing) {
    if isReordering {
        Button("Done", systemImage: "checkmark") { isReordering = false }
    } else {
        Button("Reorder") { isReordering = true }  // must stay text: never vertical
    }
}
.axisBehavior(.horizontalOnly)                     // both states stay in the horizontal bar
```

## A custom view in the bar
- **Give it a narrow form.** A custom view goes vertical only with `.axisBehavior(.verticalPreferred)`, and then it
  must fit the column's fixed width: hide its text or shrink it there. Switch on
  `@Environment(\.toolbarVerticalEdge)`, which is set wherever items can be vertical and `nil` where the system never
  places a vertical bar. It names the preferred edge even when no vertical bar is showing, and an item drawn in the
  horizontal bar reads it too: the value tells where a column can appear, not which bar the item is in
  ([toolbarVerticalEdge](https://developer.apple.com/documentation/swiftui/environmentvalues/toolbarverticaledge)),
  so the narrow form must also look right in a horizontal bar.
- **Keep it legible on its own.** The column has no scroll edge effect or background of its own: content shows through
  between its items. With Reduce Transparency on, each item's glass turns opaque, but an item with
  `.sharedBackgroundVisibility(.hidden)` still has nothing behind it (iOS 27.3). Check a custom view there over light,
  dark and busy content, with Reduce Transparency and Increase Contrast (`accessibility-swiftui`,
  `references/visual-settings.md`); a standard `Button` or `Menu` with a symbol is drawn by the system.
- **Add no spacing inside a group.** In the column a flexible `ToolbarSpacer` and a fixed one leave the same small gap and both split
  the glass in two, so items that a flexible spacer pushes apart in a horizontal bar sit close there; padding or a
  `Spacer()` inside an item is wrong on either axis. Between two groups, put a
  `ToolbarSpacer(.fixed)`, or they share one glass background (`system-chrome.md`, "Group by function").

```swift
struct SyncStatus: View {
    @Environment(\.toolbarVerticalEdge) private var barEdge
    let progress: Double

    var body: some View {
        HStack {
            ProgressView()                           // a spinner fits the column
            if barEdge == nil {
                Text(progress, format: .percent)     // the figure only where no column can appear
            }
        }
    }
}

ToolbarItem(placement: .topBarTrailing) {
    SyncStatus(progress: progress)
}
.axisBehavior(.verticalPreferred)
```

## Order, overflow and compression
- **Order.** Keep the top of the column for Back or Close (`.cancellationAction` for a custom one), then the
  prominent action (`.topBarPinnedTrailing` for Done). Keep the other items in their groups; the system puts space
  between the items of the top bar and those of the bottom bar.
- **Overflow.** Items overflow from the bottom up; the Back button and a Close button in `.cancellationAction`
  never overflow. Priority, pinning, `ToolbarOverflowMenu` and the ellipsis rule are in `system-chrome.md`, "Keep
  the important actions in the bar"; where to look for overflow is in `foldables.md`, "Checking a fold".
- **Toolbar and tab bar on one edge**: the toolbar compresses first, which suits a screen people navigate from. A
  task screen (an editor) that needs its tools writes `toolbarVerticalCompressionBehavior(.prefersToolbarItems)`,
  and the tab bar shrinks to the selected tab instead.

## Turning it off
- `toolbarVerticalBehavior(.disabled)` falls back to horizontal bars. Keep it for screens that gain nothing from a
  side column: a full-screen video player, a non-scrolling calculator, a full-width single page, a sheet whose only
  control is Close. Set it once per screen, never from that screen's state, and use `toolbarVisibility(_:for:)` to
  hide bars instead
  ([toolbarVerticalBehavior](https://developer.apple.com/documentation/swiftui/view/toolbarverticalbehavior(_:))).
- **Where it is read**: a `NavigationStack` uses its top view, a `TabView` the selected tab, a `NavigationSplitView`
  the trailing-most column, and a sheet its own content, so put it there.

```swift
.sheet(isPresented: $showsTip) {
    NavigationStack {
        TipView()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { showsTip = false }
                }
            }
            .toolbarVerticalBehavior(.disabled)   // read from the sheet's content
    }
}
```

See also `foldables.md`, `system-chrome.md`, `navigation.md` and Apple's `app-resizability`.
