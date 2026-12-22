# System chrome: toolbars, tabs, sheets, scroll edges

Read this for toolbars, titles, minimizing bars on scroll, tab views, sheets and full-screen covers, `safeAreaBar`,
scroll edge effects or `backgroundExtensionEffect`: what the system draws, how to feed it, and what to leave alone.
Search is in `search.md`; menus and the menu bar are in `menus-and-commands.md`.

## Toolbars
- New 27 toolbar APIs (overflow menu, visibility priority, pinned item, content margins, status bar) are in
  `swiftui-whats-new-27`'s `references/toolbar.md`; read it with two corrections. Write the minimize modifier as in
  "Minimizing bars on scroll (27)" below. And a `.topBarPinnedTrailing` item does overflow: Apple's
  [page](https://developer.apple.com/documentation/swiftui/toolbaritemplacement/topbarpinnedtrailing) says pinned
  items move to the overflow menu when search is active and there is not enough room, so an action that must stay
  reachable while searching needs another way in.
- **Title and symbol on every action**: `Button("Share", systemImage: "square.and.arrow.up") { … }`. The bar shows
  the symbol; the title serves the overflow menu, VoiceOver, the Mac's toolbar customization and any bar too narrow
  for icons. An icon-only `Image` label loses all of that. A reusable icon button takes its title as a required
  `LocalizedStringResource`, so no call site can build an unnamed control.
- **Semantic placements first**: `.confirmationAction`, `.cancellationAction`, `.primaryAction`, `.navigation`,
  `.principal`. Each platform puts them where its people expect; `.topBarTrailing` and `.bottomBar` are positions
  and do not exist on macOS. On watchOS `.navigation` and `.principal` do not exist. The system never moves Back, or
  a Close in `.cancellationAction`, into the overflow menu.
- **Roles for standard buttons**: `Button(role: .close) { dismiss() }` and `Button(role: .confirm) { save() }` (26
  and later). Apple's examples give them no label: the system supplies the standard one. A close role keeps the
  person's progress; a cancel role discards it.
- **Group by function, not by spacing.** Items in the same logical grouping share one glass background
  ([sharedBackgroundVisibility(_:)](https://developer.apple.com/documentation/swiftui/toolbarcontent/sharedbackgroundvisibility(_:))).
  Group what acts on the same thing (Undo with Redo) and aim for at most three groups (HIG
  [Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars)). Declare each as a
  `ToolbarItemGroup` with a `ToolbarSpacer(.fixed)` of the same placement between them: on iOS 27.3 two adjacent
  groups in one placement share one glass background, in horizontal bars and in iPhone Duo's vertical bar, although
  the HIG says that groups get room on their own ([Designing for iPhone
  Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo#Vertical-controls)).
  `ToolbarSpacer(.flexible)` pushes items apart in a horizontal bar, as in a bottom bar; in the vertical bar it leaves
  the same small gap as a fixed one. `.sharedBackgroundVisibility(.hidden)` puts one item in a grouping of its own. No
  padding or `Spacer()` inside items. `ToolbarSpacer` is not on watchOS, tvOS or visionOS, and
  `sharedBackgroundVisibility` is only on iOS, iPadOS, Mac Catalyst and macOS.
- **Keep text labels apart.** Do not mix text and icon items in one shared background, and put a fixed spacer between
  an action labelled with text (Select, Edit) and its neighbours: side by side they read as one button (HIG
  Toolbars; [Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)).
- **Customizable toolbars take only `ToolbarItem(id:)`.** Inside `toolbar(id:)` each item needs a stable string id,
  which is what saves the person's changes; a `ToolbarItemGroup` there fails with "requires that
  'ToolbarItemGroup<…>' conform to 'CustomizableToolbarContent'". Keep related controls together with a
  `ControlGroup` inside one `ToolbarItem(id:)`.
- **Keep the important actions in the bar.** When room runs out, the system moves items to the overflow menu without
  knowing which matter. Set `visibilityPriority(_:)` on whole groups first, then on single items: `.high` for the
  actions people use most (Compose, New Note), for items that show status with a badge, and for your own Back and
  Forward in a custom flow, so they stay like the system's Back; `.low` for what can leave first;
  `ToolbarItemVisibilityPriority(higherThan:)` or `(lowerThan:)` for a finer order. Priority applies on every
  device with a toolbar; `.high`, `.low` and the custom values exist only on iOS, iPadOS, Mac Catalyst and macOS.
  Pin Done with `.topBarPinnedTrailing`, and put extra actions in `ToolbarOverflowMenu` instead of a `Menu` of your
  own, which becomes a submenu when it overflows. Never use the `ellipsis` symbol for a toolbar item: it reads as
  the overflow button
  ([Adjusting bar behavior on iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/adjusting-bar-behavior-on-iphone-duo#Change-which-items-overflow-first)).
- **A count on an action is a badge**: `.badge(unreadCount)` on the item's button; `0` (or `nil` for text) hides it
  (see `off-switches.md`). Not on watchOS or tvOS.
- **On iPhone Duo (27.1)** symbol items can move to a vertical bar at the side, while text-only items and custom
  views stay in horizontal bars; an item that swaps between the two needs care. See `vertical-bar.md`.
- **Hide the item, not its content**: `.hidden(_:)` on the `ToolbarItem` (see `off-switches.md`). On watchOS and
  tvOS it needs a 27.2 deployment target; on the other platforms 27.0 is enough.
- **Attach `.toolbar` and `.navigationTitle` to the view inside the stack**, as Apple's examples do, so each pushed
  view brings its own items and title, and they change as the person navigates.
- **No custom bar backgrounds or tinted controls.** The HIG asks to reduce them because they interfere with the
  system's effects; let the content colour the scene.

This compiles for iOS, iPadOS and macOS:

```swift
Form { … }
    .navigationTitle("Settings")
    .toolbar {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close) { dismiss() }
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Select") { select() }
        }
        ToolbarSpacer(.fixed, placement: .primaryAction)   // a text label stays apart from the symbols
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Share", systemImage: "square.and.arrow.up") { share() }
            Button("Notifications", systemImage: "bell") { showNotifications() }
                .badge(unreadCount)   // 0 hides the badge
        }
        .visibilityPriority(.high)   // the badge stays in view: priority on the whole group
    }
```

## Titles
- **Secondary context under the title** (a count, "Updated just now") is `navigationSubtitle(_:)`, not a custom title
  view; it takes `LocalizedStringResource`. iOS, iPadOS, Mac Catalyst and macOS only.
- **A leading or centred inline title** is `toolbarTitleAlignment(.leading)` or `.center` beside `navigationTitle` on
  the view inside the stack ([page](https://developer.apple.com/documentation/swiftui/view/toolbartitlealignment(_:))).
  Never fake it with `navigationTitle("")` and a `Text` in a `.principal` or `.navigation` item. The modifier is
  27.2 and exists only on iOS, iPadOS and Mac Catalyst: with a 27.0 deployment target, raise the target or check
  for the newer release, as `foldables.md` does for 27.1.
- **A screen whose design shows no title** (a photo viewer, a hero header) keeps a real `navigationTitle` and hides
  it with `.toolbar(removing: .title)`, which removes the title and subtitle from the bar. The navigation title also
  names the window: in the iPadOS App Switcher, and in the macOS title bar, Window menu and Mission Control
  ([navigationTitle(_:)](https://developer.apple.com/documentation/swiftui/view/navigationtitle(_:)-avgj)), which
  `navigationTitle("")` leaves empty. iOS, iPadOS, Mac Catalyst, macOS and visionOS. On iOS the Back button's menu
  still lists the title, and the modifier also hides a `.principal` item, so it does not make room for a custom title.
- `toolbarTitleDisplayMode(.inlineLarge)` on iOS moves every leading or centred item into the overflow menu
  ([page](https://developer.apple.com/documentation/swiftui/toolbartitledisplaymode/inlinelarge)): keep essential
  actions trailing or pinned. It has no effect on macOS.

```swift
struct LeadingTitle: ViewModifier {
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 27.2, *) {   // a newer release, not an old one
            content.toolbarTitleAlignment(.leading)
        } else {
            content
        }
        #else
        content
        #endif
    }
}

List { … }
    .navigationTitle("Inbox")
    .modifier(LeadingTitle())
    #if os(iOS) || os(macOS)
    .navigationSubtitle("\(unread) unread")
    #endif
```

## Close, Cancel and unsaved edits
[`ButtonRole.close`](https://developer.apple.com/documentation/swiftui/buttonrole/close) promises that nothing is
lost, so unsaved edits decide the buttons:

| If the edits … | Use … |
|---|---|
| do not exist (read-only content) or persist as they are made | Close alone |
| are kept only by Save | Cancel (`role: .cancel`, `.cancellationAction`) with Done or Save (`.confirmationAction`), and ask before closing throws edits away (HIG [Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets)): a `confirmationDialog` from Cancel, and `interactiveDismissDisabled(hasUnsavedChanges)` so a swipe cannot skip it (see below for the swipe) |

**A swipe with unsaved edits.** The HIG asks to keep swipe-to-dismiss and, when the swipe starts with unsaved
changes, confirm with an action sheet. SwiftUI 27 has no hook for that attempt on a sheet:
- [`dismissalConfirmationDialog(_:shouldPresent:actions:)`](https://developer.apple.com/documentation/swiftui/view/dismissalconfirmationdialog(_:shouldpresent:actions:))
  confirms closing a *window* (macOS 15 and later; iOS, iPadOS and Mac Catalyst 27, where it fires only for a
  dismissal the person starts, never for `dismiss()`). On a sheet it does not fire, inside or outside the sheet's
  `NavigationStack`: a swipe closes the sheet and drops the edits, and with `interactiveDismissDisabled(true)` the
  swipe is blocked with no dialog. Do not use it to protect a sheet.
- So in SwiftUI, block the swipe only while edits are unsaved and confirm from Cancel. The one difference from the
  HIG is that the swipe itself does not ask; say so when you choose this.
- When the swipe must ask, present the editor from UIKit: `isModalInPresentation = hasChanges` and the presentation
  delegate's `presentationControllerDidAttemptToDismiss(_:)` shows the action sheet
  ([Disabling the pull-down gesture for a sheet](https://developer.apple.com/documentation/uikit/disabling-the-pull-down-gesture-for-a-sheet)).

## Minimizing bars on scroll (27)
From [Apple's page](https://developer.apple.com/documentation/swiftui/view/toolbarminimizationbehavior(_:for:)):

```swift
ScrollView { … }
    .navigationTitle("Library")
    .toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)
```

- The name is `toolbarMinimizationBehavior(_:for:)`, type `ToolbarMinimizationBehavior`. The
  `toolbarMinimizeBehavior` that `swiftui-whats-new-27` teaches (its SKILL.md and `references/toolbar.md`) does not
  compile.
- The supported placement is `.navigationBar`. When it minimizes, an integrated top tab bar minimizes too.
- **Write the value; `.automatic` differs per bar.** For the navigation bar on iOS, `.automatic` (and leaving the
  modifier out) minimizes only when the screen has a `searchable` with the `.toolbarPrincipal` placement
  ([page](https://developer.apple.com/documentation/swiftui/toolbarminimizationbehavior/automatic)): an ordinary
  list keeps its full bar, and a principal search field shrinks the bar to the field. Write `.onScrollDown` or
  `.onScrollUp` when the bar should recede, and `.never` when a principal search field must leave the title and
  actions in place.
- By default the safe area follows the bar as it shrinks; `toolbarMinimizationSafeAreaAdjustment(_:for:)`
  (`.automatic`, `.enabled`, `.disabled`) changes that. `toolbarMinimizationRestoration(.atScrollEdge, for:
  .navigationBar)` brings the bar back only at the top, for a screen whose bar is mostly chrome; only the navigation
  bar honours it, and only with `.onScrollDown`
  ([page](https://developer.apple.com/documentation/swiftui/view/toolbarminimizationrestoration(_:for:))). Elsewhere
  it compiles and does nothing.
- `.onScrollDown`, `.onScrollUp`, `.never`, `.enabled`, `.disabled` and `.atScrollEdge` exist only on iOS, iPadOS
  and Mac Catalyst, and `.navigationBar` does not exist on macOS, so a shared view wraps the modifier in
  `#if os(iOS)` (true for iPhone, iPad and Mac Catalyst). `#if !os(macOS)` is not enough: with those values the
  modifier fails on watchOS, tvOS and visionOS (see `platforms.md`).
- The tab bar has its own modifier, from 26: `tabBarMinimizeBehavior(_:)` with `TabBarMinimizeBehavior`
  (`.onScrollDown`, `.onScrollUp`, `.never` on iOS, iPadOS and Mac Catalyst; `.automatic` everywhere). Its
  `.automatic` never minimizes on iOS, iPadOS, tvOS and watchOS, minimizes when the person looks away on visionOS
  and when the window is short of space on macOS
  ([page](https://developer.apple.com/documentation/swiftui/tabbarminimizebehavior/automatic)). On iPhone and iPad
  write `.onScrollDown` or `.onScrollUp`; each bar needs its own modifier.

```swift
List(results) { ResultRow(result: $0) }
    .navigationTitle("Library")
    .searchable(text: $query, placement: .toolbarPrincipal)
    #if os(iOS)
    .toolbarMinimizationBehavior(.never, for: .navigationBar)   // the search field does not hide the title
    #endif
```

## Tab views
- **One `NavigationStack` inside each `Tab`**, never one around the `TabView` (see `navigation.md`).
- **Tabs navigate; they do not act.** Actions go in the toolbar (HIG
  [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)).
- **Search is a tab role**: `Tab(role: .search)`, never a plain tab titled Search (see `search.md`).
- **Do not hide or disable a tab because its section is empty**: the HIG asks to keep tabs stable and explain the
  empty state, for example with `ContentUnavailableView`. Use `Tab.hidden(_:)` only for a section that does not
  exist in the current context; it is not on watchOS or tvOS. Move the selection off a tab before hiding it: with
  the 27 SDKs `TabView` requires its selection to be a visible tab and can crash when it points at a hidden one
  ([iOS & iPadOS 27 release notes](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes)).
- **One prominent tab** (27) is still a tab: selecting it shows its content, and the role changes only how the bar
  draws it ([prominent](https://developer.apple.com/documentation/swiftui/tabrole/prominent)). Give it to a place,
  `Tab("Today", systemImage: "sun.max", role: .prominent) { … }`, never to an action such as New: catching its
  selection in `onChange` to open a sheet breaks the rule above, and the action goes in the toolbar. Only one tab
  gets the treatment; without one, a `.search` tab may receive it. On iPhone Duo the bar draws it as a separate circle
  with the symbol alone, even where other tabs show titles: the symbol must be clear by itself, and the title stays as
  the accessibility label.
- **Sidebar or tab bar**: `.tabViewStyle(.sidebarAdaptable)` (not watchOS) adapts on iPadOS. Where the style
  resolves to one representation, `defaultTabBarPlacement(.sidebar)` (27) asks for the sidebar; `.sidebar` is
  available on iOS, iPadOS, Mac Catalyst and visionOS, and on iPadOS the modifier has no effect
  ([page](https://developer.apple.com/documentation/swiftui/view/defaulttabbarplacement(_:))).
- **On iPhone Duo both modifiers are needed for a sidebar**: `.tabViewStyle(.sidebarAdaptable)` alone keeps the tab
  bar on the inner screen. Use the pair in an app with many sections or dense lists; an app with a few plain tabs keeps
  the tab bar. With the pair (iOS 27.3 simulator):

  | Posture | What shows | `isTabViewSidebarAvailable` |
  |---|---|---|
  | Closed | Tab bar | `false` |
  | Open or half open, landscape | Sidebar beside the content | `true` |
  | Open, portrait | Content only, the sidebar hidden | `true` |

  **Give every tab its own `NavigationStack`**: in open portrait its bar holds the button that shows the sidebar.
  Without a stack there is no button: the sidebar still opens with a swipe from the leading edge, but nothing on screen
  says so.

  ```swift
  TabView {
      Tab("Library", systemImage: "books.vertical") {
          NavigationStack { LibraryView() }
      }
      Tab("Notes", systemImage: "note.text") {
          NavigationStack { NotesView() }
      }
  }
  .tabViewStyle(.sidebarAdaptable)
  .defaultTabBarPlacement(.sidebar)
  ```
- **Ask whether a sidebar is available, not which size class you are in**: read
  `@Environment(\.isTabViewSidebarAvailable)` (27) from a view inside the `TabView`'s content. Read from above the
  `TabView`, it is always `false`
  ([page](https://developer.apple.com/documentation/swiftui/environmentvalues/istabviewsidebaravailable)).
- **Bottom accessory** (a mini player, a status line): `tabViewBottomAccessory(isEnabled:content:)`, adapting its
  content to `@Environment(\.tabViewBottomAccessoryPlacement)`. iOS, iPadOS and Mac Catalyst only.

## Sheets and other presentations
- **Keep the system's sheet background.** No `presentationBackground`, no blur or scrim behind the sheet, no fixed
  height: the sheet's glass, corner shape and detents are the system's job.
- Size with `presentationDetents([.medium, .large])` and `presentationSizing(.form)` or `.page`; decide the
  compact-size fallback with `presentationCompactAdaptation(_:)`. Show the grabber with
  `presentationDragIndicator(.visible)` when the sheet resizes.
- **One sheet that adapts, not a choice between modifiers.** Content that covers the screen in narrow windows and
  is a card in wide ones is one `.sheet` whose content sets `presentationCompactAdaptation(horizontal:
  .fullScreenCover, vertical: .fullScreenCover)`: the horizontal value applies in a horizontally compact size class
  ([page](https://developer.apple.com/documentation/swiftui/view/presentationcompactadaptation(horizontal:vertical:))),
  and without it a sheet becomes a full-screen cover only when vertically compact. An `if` on the size class or
  idiom between `.sheet` and `.fullScreenCover` is two presentations: when the window crosses a size class (Split
  View, iPhone Duo, a Mac Catalyst window) the branch flips under the presented view and its state goes with it.
  `fullScreenCover` does not exist on macOS; the adaptation compiles on every platform. On an iPhone in landscape both
  classes are compact and the vertical value decides: with `horizontal: .fullScreenCover, vertical: .sheet` the cover
  turns into a sheet on rotation. **Closed iPhone Duo in landscape is the exception** (iOS 27.3): the sheet stays a card
  inset 8 pt whatever the adaptation says, while an iPhone 18 Pro fills the screen. Content that must fill it there needs
  `fullScreenCover`.
- **A sheet as tall as its content** needs a measured detent: `PresentationDetent` has no value that fits the
  content. Measure it with `onGeometryChange` and pass `.height(h)`, keeping `.large` so accessibility text sizes
  still reach everything. Measure content that has an ideal height (`fixedSize(horizontal: false, vertical: true)`,
  no `List`, `ScrollView` or `Spacer` at its root), since those take whatever height the sheet offers. A measured
  detent is not the fixed height ruled out above. `presentationSizing(.fitted)` shrinks the sheet to its content on iPad
  and changes nothing on an iPhone in portrait.
- **Control settings stop at a sheet or popover.** With the 27 SDKs `controlSize(_:)`, `buttonSizing(_:)`,
  `buttonRepeatBehavior(_:)`, `menuIndicator(_:)` and `buttonBorderShape(_:)` reset to their defaults inside
  presented content (iOS & iPadOS 27 release notes). Set them at the root of the sheet's view, not on the presenter.
- **Pair a confirm with a way out.** The HIG pairs Done with Cancel; `interactiveDismissDisabled(_:)` only while
  there are unsaved changes, and only when a Cancel button is there.
- `presentationPlacement(_:)` (27) puts a sheet on the `.leading` or `.trailing` edge or the `.center`; only sheets
  honour it, and those values exist only on iOS, iPadOS and Mac Catalyst. Use it when the design asks.
- `navigationTransition(.crossFade)` (27) on the sheet's content fades it in instead of sliding it up; not on macOS.

```swift
.sheet(isPresented: $isFiltering) {
    FilterControls()
        .padding()
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        .presentationDetents([.height(contentHeight), .large])
        .controlSize(.large)   // inside: the presenter's control size does not reach the sheet
}
```

## Custom bars and scroll edges (26)
- A bar of your own over scrolling content (a composer, a filter strip, a bottom action) goes in
  `safeAreaBar(edge:alignment:spacing:content:)`: it insets the content's safe area and extends the scroll edge
  effect under the bar. An `overlay` or `ZStack` covers content and leaves the edge effect wrong. The `edge:` label
  is required: `.safeAreaBar(edge: .bottom) { … }`.
- Use `safeAreaInset(edge:)` for fixed content that is not a bar.
- **Leave the edge effect automatic.** The `.automatic` style of `scrollEdgeEffectStyle(_:for:)` already gives the
  more opaque separation that a bar full of controls, text outside glass or a pinned header needs, so do not reach
  for `.hard`; test `.soft` over varied content before choosing it. Use an edge effect only where floating controls
  sit over the scroll view, one per view; in a split view each pane may have its own, at matching heights (HIG
  [Scroll views](https://developer.apple.com/design/human-interface-guidelines/scroll-views)).
  `scrollEdgeEffectHidden(_:for:)` turns it off. Neither modifier exists on visionOS.

## Background extension (26)
- `backgroundExtensionEffect()` mirrors and blurs a view into the safe area around it, typically the hero image of
  a detail column so it continues under the sidebar or inspector.
- Use it once per screen: Apple asks for discretion for clarity and performance, and the modifier clips the view
  ([page](https://developer.apple.com/documentation/swiftui/view/backgroundextensioneffect())).
- Prefer it to stretching the image with `ignoresSafeArea`. `backgroundExtensionEffect(isEnabled:)` switches it by
  state.

See also `mac.md`, `search.md`, `menus-and-commands.md`, `liquid-glass.md`, `navigation.md`, `vertical-bar.md`,
`foldables.md`, `platforms.md`, `off-switches.md` and Apple's `swiftui-whats-new-27`.
