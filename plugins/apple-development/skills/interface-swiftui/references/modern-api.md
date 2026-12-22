# Current API that Apple's lists leave out

Read this when reviewing or modernizing code, when a view owns a model or runs async work, or when it wraps a UIKit
or AppKit view; a plain new view does not need it.

## Deprecated with a warning
Apple's `soft-deprecated-apis.md` lists APIs marked for a far-future deprecation (`NavigationView`,
`foregroundColor`, `cornerRadius`, `ScrollView(_:showsIndicators:)` and the rest). It does not list the hard
deprecations below; the compiler warns about all of them but the two noted under the table.

| Old | Deprecated | Write instead |
|---|---|---|
| `Text("a") + Text("b")` | 26 on iOS, macOS, tvOS, watchOS | interpolation: `Text("Hello, \(Text(name).bold())!")` |
| `PreviewProvider`, `previewDisplayName(_:)`, `previewLayout(_:)`, `previewDevice(_:)`, `previewInterfaceOrientation(_:)` | 27.0, every platform | `#Preview("Name", traits: .sizeThatFitsLayout)` (or `.fixedLayout(width:height:)`, `.landscapeLeft`), with `@Previewable @State` for preview state; the device from the canvas's device picker |
| `.animation(_:)` without `value:` on a non-`Equatable` view | iOS and tvOS 15, macOS 12, watchOS 8, visionOS 1 | `.animation(_:value:)` or `withAnimation` |
| `onChange(of:perform:)`, one parameter | iOS 17, macOS 14 and aligned releases | `onChange(of:initial:_:)` with `oldValue` and `newValue` |
| a `TimelineView` closure typed `TimelineView<…>.Context` | every platform | type the context `TimelineViewDefaultContext` |
| a `Bool`, or another type with no localized interpolation, inside a `Text` literal | 27 SDK | two complete literals (see `text.md`) |

- Interpolating a `Text` keeps its styling and stays one localizable string, so translators see the whole sentence;
  concatenation splits it into pieces they cannot reorder.
- **`PreviewProvider` and `previewInterfaceOrientation(_:)` build without a warning** (Xcode 27.3): the SDK and
  Apple's pages mark them deprecated in 27.0, but their per-platform `@available` hides that from the compiler.
  Replace them when you review previews; the other preview modifiers do warn.
- `animation(_:)` without `value:` stays undeprecated on views that conform to `Equatable`; elsewhere the compiler
  steers to `animation(_:value:)`, which animates only the changes you name.
- **The new `onChange` does not see the old value through a capture.** The one-parameter closure came from the
  previous render, so a capture list such as `[track]` held the old value; the new modifier calls the closure built
  for the new render, so the same capture list now holds the new value
  ([page](https://developer.apple.com/documentation/swiftui/view/onchange(of:initial:_:)-4psgg)). Take the previous
  value from `oldValue`. With `initial: true` the first call passes the current value as both.
- Soft-deprecated with the 27 SDKs and missing from Apple's list: `.textFieldStyle(.roundedBorder)` and
  `.squareBorder`, replaced by `.bordered` with `textInputBorderShape(_:)` (see `text.md`).

```swift
#Preview("Empty inbox") {
    @Previewable @State var filter = Filter.all
    InboxView(filter: $filter)
}

// was: .onChange(of: track) { [track] newTrack in player.crossfade(from: track, to: newTrack) }
.onChange(of: track, initial: true) { old, new in
    if old == new { player.prepare(new) } else { player.crossfade(from: old, to: new) }
}
```

## Newer choices
- **Fonts that scale**: `.custom(_:size:)` already scales, at the rate of `.body`; `.custom(_:size:relativeTo:)`
  scales at the rate of the style you name (a heading that grows like `.title`, less than `.body` at the
  accessibility sizes); only `.custom(_:fixedSize:)` and `.system(size:)` keep their size at every Dynamic Type
  setting (Apple's `Font.custom` pages). Text styles over point sizes is Apple's rule (`swiftui-specialist`,
  `localization.md`). `Font.scaled(by:)` (26) derives a larger or smaller version of any font, multiplicatively.
- **Previews from data**: `#Preview("Counts", arguments: [0, 1, 99]) { count in Badge(count: count) }` makes one
  preview per element of an array (iOS 26, macOS 27). For an expensive shared dependency (an in-memory store, sample
  data loaded once), write a `PreviewModifier` whose `makeSharedContext()` builds it and apply it with
  `#Preview(traits: .modifier(SampleData())) { … }`. The context is cached and passed to every preview that applies
  a modifier of that type ([page](https://developer.apple.com/documentation/swiftui/previewmodifier)), so scenarios
  that need different data (empty, full) get one type each.
- **`.task(id:)`** for work tied to a value: it starts when the view appears, is cancelled when it disappears, and
  restarts when `id` changes to a different value. `onAppear { Task { … } }` does none of the cancelling. For a
  search field it is also the debounce (see `search.md`). A sheet or a `fullScreenCover` on top does not make the
  presenter disappear: no `onDisappear`, and its `.task` keeps running, while a push stops both. To pause work under a
  presentation, use the state that presents it.
- **`Label(_:systemImage:)`** for icon and text together, not an `HStack` of `Image` and `Text`: toolbars, menus,
  lists and accessibility then present it the right way for the context.
- **`ContentUnavailableView`** for empty and no-results states; for a search, `ContentUnavailableView.search(text:
  query)`, which shows the query so a typo is visible.
- **`sensoryFeedback(_:trigger:)`** for haptics, declared on the view.
- **`Image(.assetName)`**: generated asset symbols catch missing images at compile time.
- **A container that animates only its own effect** puts it in `animation(_:body:)`: the animation then applies
  only to the modifiers inside the closure ([page](https://developer.apple.com/documentation/swiftui/view/animation(_:body:))).
  `animation(_:value:)` would also animate the caller's content that changes with the same value.
- **Animation steps in sequence**: start the next step in the `completion:` of
  `withAnimation(_:completionCriteria:_:completion:)`, which runs exactly once, at once when nothing animated
  ([page](https://developer.apple.com/documentation/swiftui/withanimation(_:completioncriteria:_:completion:))), or
  describe the steps with `phaseAnimator(_:trigger:content:animation:)` (discrete phases) or
  `keyframeAnimator(initialValue:trigger:content:keyframes:)` (values over time)
  ([Controlling the timing and movements of your animations](https://developer.apple.com/documentation/swiftui/controlling-the-timing-and-movements-of-your-animations)).
  Never a `DispatchQueue.main.asyncAfter` or `Task.sleep` that guesses the duration: a spring's `duration` is
  perceptual, not the time it takes to settle. Reduce Motion for animators is in `accessibility-swiftui`.
- **`TimelineView` only when the drawing itself depends on time.** Derive everything from `context.date`, pick the
  coarsest schedule that works, and for continuous motion use `.animation(minimumInterval:paused:)` with `paused`
  true whenever the effect is not running. Read `context.cadence`: the system may update less often than asked, and
  `cadence > .live` means not continuous, so drop detail it cannot show
  ([TimelineView](https://developer.apple.com/documentation/swiftui/timelineview)). A label that only shows time
  passing needs no `TimelineView` (see `text.md`); many moving elements share one timeline and one `Canvas`
  (`graphics-effects.md`).
- **`Slider`** (26): `neutralValue:` when the resting value is inside the range (playback speed 1×), so the filled
  track starts there; `enabledBounds:` limits what the thumb can reach instead of clamping afterwards;
  `currentValueLabel:` shows the value; `ticks: { SliderTick(…) }`, or `step:` with a `tick:` closure, marks values.
  Not on tvOS. On iOS, `Slider(value:in:step:)` with a label draws a tick at every step even without `tick:`; the form
  without a label draws none, so for a fine step use that one with `accessibilityLabel(_:)`.
- **Web pages and file previews have SwiftUI views**: `WebView(url:)`, or `WebView(page)` with
  `@State private var page = WebPage()` when you need the title, navigation or JavaScript; `quickLookPreview($url)`
  or `quickLookPreview($selection, in: urls)` for local files. No representable around `WKWebView` or
  `QLPreviewController`. Both come from cross-import overlays, so the file imports `WebKit` or `QuickLook` as well as
  SwiftUI (`platforms.md`, "Availability of the APIs in this skill"). Not on watchOS or tvOS; PDFKit has no SwiftUI
  view.
- **`WebPage.callJavaScript` takes a function body, and values through `arguments:`.** Write `return …`, not a
  function literal; each key of `arguments:` becomes a variable in the body. Never interpolate a Swift value (a
  search term, a name) into the script: a quote breaks it and the page can inject code. The result is `Any?`: `nil`
  when the body returns nothing, `NSNull` for an explicit `null`; a returned promise is awaited. `contentWorld:`
  keeps your script's globals apart from the page's
  ([callJavaScript](https://developer.apple.com/documentation/webkit/webpage/calljavascript(_:arguments:in:contentworld:))).
- **`AsyncImage` caches by HTTP from 27** (Apple's `async-image.md`), so an image that changes behind the same URL
  can stay stale. Use a URL that changes when the image does (a version from the API, never a random query, which
  defeats the cache); if the URL cannot change, request with `.reloadRevalidatingCacheData`; keep
  `.reloadIgnoringLocalCacheData` for images that must never come from the cache.
- **A `private var` with a default no longer hides a view's memberwise initializer** (Swift 6.4, SE-0502): it is
  left out of the initializer, so do not write an `init` only for that. A `private let` without a value still makes
  the initializer private.
- **`some View?` and `any Transferable?` need no parentheses** (Swift 6.4, SE-0521): write `var badge: some View?`, not
  `(some View)?`.

```swift
Slider(value: $rate, in: 0.5...2, neutralValue: 1) {
    Text("Playback speed")
} currentValueLabel: {
    Text(rate, format: .number.precision(.fractionLength(1)))
} ticks: {
    SliderTick(1.0) { Text("1×") }
    SliderTick(1.5)
}

WebView(page)                                              // import WebKit
    .searchable(text: $query)
    .task(id: query) {
        guard !query.isEmpty else { matchCount = 0; return }
        let found = try? await page.callJavaScript(
            "return document.body.innerText.split(term).length - 1",
            arguments: ["term": query])                    // a value, never part of the script
        guard !Task.isCancelled else { return }            // a newer query owns the count
        matchCount = (found as? Double).map(Int.init) ?? 0
    }
```

## UIKit and AppKit views in SwiftUI
- **SwiftUI sizes a represented view.** It owns the `frame` and `bounds` of a `UIViewRepresentable`'s or
  `NSViewRepresentable`'s view (on UIKit also `center` and `transform`); setting them is undefined behaviour
  ([UIViewRepresentable](https://developer.apple.com/documentation/swiftui/uiviewrepresentable),
  [NSViewRepresentable](https://developer.apple.com/documentation/swiftui/nsviewrepresentable)). Return a size from
  `sizeThatFits(_:uiView:context:)` or `sizeThatFits(_:nsView:context:)`, which can run several times per layout
  pass; `nil` keeps the default sizing.
- **To tell a represented view why it is updating**, define a `TransactionKey`, write the state inside
  `withTransaction(\.key, value) { … }` and read `context.transaction` in `updateUIView`. A write after an `await` no
  longer carries it.
- **A hosting controller reports its size through `sizingOptions`.** A `UIHostingController` has none by default,
  so its `preferredContentSize` stays zero: set `.preferredContentSize` for a popover, or `.intrinsicContentSize`
  when Auto Layout places its view and the content can change size, instead of measuring the content
  ([UIHostingControllerSizingOptions](https://developer.apple.com/documentation/swiftui/uihostingcontrollersizingoptions)).
  `NSHostingController` and `NSHostingView` default to `.standardBounds` and, as a window's content, set its
  `contentMinSize` and `contentMaxSize` from the SwiftUI content; a value written to the window is replaced, so put
  the limits in SwiftUI frames ([sizingOptions](https://developer.apple.com/documentation/swiftui/nshostingcontroller/sizingoptions)).
- An existing `UIGestureRecognizer` joins SwiftUI through `UIGestureRecognizerRepresentable` and `.gesture(_:)`
  (iOS, iPadOS, Mac Catalyst); the AppKit counterpart and other Mac window topics are in `mac.md`.

## Data-flow gotchas
Apple's `dataflow.md` covers `@Observable`, `@State` and bindings. Also:

- **A `@State` model is built once only from the declaration's default.** `@State private var model = Model()`
  becomes a closure that SwiftUI runs once per view identity, however often the parent re-renders; without `private`
  it runs on every initialization (Apple's `dataflow.md`, "`private` is required for lazy initialization of
  @State"). A value assigned in `init` (`self.model = Model(origin: origin)` or `_model = State(initialValue: …)`) is
  built before SwiftUI sees it: it is built on every initialization of the view, that is on every update of the
  parent, and SwiftUI keeps only the first one, so later parent values never reach it.

| If the model's starting value … | Write … |
|---|---|
| needs nothing from the parent | `@State private var model = Model()`. When reviewing, replace a `Model?` created in `.task` only to avoid repeated work with this |
| needs a parent value and must follow it | `@State private var model: Model?`, created in `.task(id: input)`: once per input value, and again when it changes (plain `.task` keeps the first input). Apple's [State()](https://developer.apple.com/documentation/swiftui/state()) page fills an optional the same way |
| needs a parent value and must exist before the view appears | assignment in `init`, with a model whose `init` only stores values or reads a cache; start any loading from `.task` |

```swift
struct RouteScreen: View {
    let origin: String
    @State private var model: RouteModel?

    var body: some View {
        Group {
            if let model { RouteList(model: model) } else { ProgressView() }
        }
        .task(id: origin) { model = RouteModel(origin: origin) }   // rebuilt when origin changes
    }
}
```

- **`@AppStorage`, `@SceneStorage` and SwiftData's `@Query` belong in views.** They are dynamic properties that
  SwiftUI updates only on a `View`. Inside an `@Observable` class they clash with the macro, and marking them
  `@ObservationIgnored` to compile also stops the updates.
- A struct stored in an `@Observable` property is one dependency: Apple's `dataflow.md` ("Expose struct fields as
  individual @Observable properties") has the rule and the fix.
- **Which writes notify.** Assigning an equal `Equatable` value does not (Apple's `dataflow.md`, "Make @Observable
  property types Equatable"). The generated setter compares a class instance that is not `Equatable` by identity
  (`!==`) and notifies on every assignment of any other value that is not `Equatable`. A class that conforms to
  `Equatable` is compared with `!=` instead: assigning a new instance equal to the old one stores it without
  notifying, and views go on tracking the old object. So never add `Equatable` to a class (for a test, say) that an
  `@Observable` model stores. In-place mutations (`append`, `sort()`, `+=`, `model.address.city = …`) go through
  `_modify`, which notifies without comparing: when the result may equal the old value, compute it separately and
  assign it (`items = items.sorted()`).
- **Where `@State` survives.** A tab of a `TabView` keeps its state across tab switches; a `NavigationStack`
  destination keeps it while it is in the stack and loses it when popped; a row of a `List` or `LazyVStack` can lose
  it once it scrolls well off screen (about a screen and a half) and back. Keep row state that must survive
  scrolling in the model, keyed by the row's id.
- **`.refreshable` can be cancelled by its own update.** When the refresh mutates state that the body of the view
  declaring `.refreshable` reads, or removes the scrolling view, SwiftUI cancels the refresh task (a `URLSession`
  call then throws `URLError.cancelled`); a `List` that stays on screen is not affected. Read that state in a child
  view, mutate it only after the last `await`, or wrap the work in `withTaskCancellationShield` (Swift 6.4,
  `anyAppleOS 27.0`): the refresh then runs to its end in the same task, with its priority and task-locals, and the
  spinner stays until it does. Do not use `await Task { … }.value` for this; `concurrency-swift` replaces that form
  with the shield.

```swift
List(mailbox.conversations) { ConversationRow(conversation: $0) }
    .refreshable {
        await withTaskCancellationShield {   // finishes even if SwiftUI cancels the refresh
            await mailbox.reload()
        }
    }
```

- **Undo and Redo buttons need observable state.** `UndoManager` (`@Environment(\.undoManager)`) is not
  `Observable`, so `.disabled(!(undoManager?.canUndo ?? false))` is read when the body runs and then goes stale.
  Keep `canUndo` and `canRedo` in an `@Observable` object, refresh it from the manager's main-actor messages
  `.didCloseUndoGroup`, `.didUndoChange` and `.didRedoChange` (and after `removeAllActions()`), and follow the
  manager with `onChange(of: undoManager, initial: true)`, since it belongs to the window and can change.

```swift
@Observable final class UndoAvailability {
    private(set) var canUndo = false
    private(set) var canRedo = false
    @ObservationIgnored private weak var manager: UndoManager?
    @ObservationIgnored private var tokens: [NotificationCenter.ObservationToken] = []

    func track(_ manager: UndoManager?) {
        self.manager = manager
        tokens.removeAll()
        refresh()
        guard let manager else { return }
        let center = NotificationCenter.default
        tokens = [
            center.addObserver(of: manager, for: .didCloseUndoGroup) { [weak self] _ in self?.refresh() },
            center.addObserver(of: manager, for: .didUndoChange) { [weak self] _ in self?.refresh() },
            center.addObserver(of: manager, for: .didRedoChange) { [weak self] _ in self?.refresh() },
        ]
    }

    func refresh() {
        canUndo = manager?.canUndo ?? false
        canRedo = manager?.canRedo ?? false
    }
}

// In the view: @Environment(\.undoManager) private var undoManager
//              @State private var availability = UndoAvailability()
// .onChange(of: undoManager, initial: true) { _, manager in availability.track(manager) }
```

- **A view sent up through a preference is built where it is drawn.** A view that `overlayPreferenceValue` or
  `backgroundPreferenceValue` places reads the host's environment, not the child's: a `tint`, a `font`, an `@Entry`
  value or an `@Environment(Model.self)` set around the child does not reach it. Send values up (an `Equatable`,
  `Sendable` struct) instead of `AnyView`, build the view at the host, and inject what it reads at or above the
  host, outside the overlay.
- **`@Environment(Model.self)` stops the app when no ancestor injected the model**, with a fatal error, not an error
  you can catch: a `#Preview` without `.environment(model)`, a view reused under another root. Inject it in every
  preview that reads it, and declare `@Environment(Model.self) private var model: Model?` where it may be absent:
  SwiftUI then returns `nil` ([Environment](https://developer.apple.com/documentation/swiftui/environment)).
- **A modifier's `content` is only for its own body.** SwiftUI resolves `content` against the nearest application of
  the same modifier type, so handing it to another instance of that type (a card modifier that re-applies itself)
  draws the inner content in both places and drops the view passed along, with no warning. When a modifier must
  pass its content on, the receiver is a different type: a generic modifier or a `@ViewBuilder` parameter.
- **Window state belongs to the scene.** Selection, navigation path and inspector visibility go in `@State` or
  `@SceneStorage` at the scene's root: iPadOS, macOS and visionOS open several windows of one app, each with its own
  state (Apple's `app-resizability` covers the multi-window side).

See also `text.md`, `search.md`, `layout.md`, `navigation.md`, `concurrency-swift` and Apple's `swiftui-specialist`
(`soft-deprecated-apis.md`, `dataflow.md`).
