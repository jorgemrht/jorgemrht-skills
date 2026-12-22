# Search

Read this when a screen searches: where `.searchable` goes, the search tab, search in a bottom toolbar, empty
results, focusing the field from code and running the query. The field's look and position are the system's job; a
hand-built search bar loses the platform placement and the search tab's behaviour.

## Where search goes
Decide the place before writing `.searchable`:

| If … | Use … |
|---|---|
| the app has a `TabView` | one `Tab(role: .search) { … }` with `.searchable` on the `NavigationStack` inside it. Without a search tab, `.searchable` on the `TabView` applies to every tab and resets each time the selected tab changes ([TabRole.search](https://developer.apple.com/documentation/swiftui/tabrole/search)); the role also lets the system set the tab apart at the trailing end |
| the search tab exists only to start a search | add `.tabViewSearchActivation(.searchTabSelection)` to the `TabView`: selecting the tab activates the field, and on iPhone the tab sits in its own circle instead of the shared capsule ([page](https://developer.apple.com/documentation/swiftui/view/tabviewsearchactivation(_:))). iOS, iPadOS, Mac Catalyst and macOS only |
| a stack or split view searches its content | `.searchable` on the `NavigationStack` or `NavigationSplitView`, or on a view inside it; the system places the field ([Adding a search interface to your app](https://developer.apple.com/documentation/swiftui/adding-a-search-interface-to-your-app)) |
| search covers one column of a split view | `.searchable` on that column's root view, not on the split view |
| an iPhone screen has its own bottom toolbar | `DefaultToolbarItem(kind: .search, placement: .bottomBar)` places the field among the items, with `ToolbarSpacer` between groups |
| search is secondary and the bar is crowded | `.searchToolbarBehavior(.minimize)` after `.searchable`: the field rests as a button until tapped |

- **`.searchable` on the `TabView` shows the field in the other tabs too**, even with a search tab (measured on iOS and
  iPadOS 27.3; Apple's `tabViewSearchActivation` example writes it there). Inside the search tab only that tab has the
  field, and tapping the tab still activates it. Use the outer place only when every tab is searchable.
- On iPhone a `.bottomBar` item of your own sends the search field up to the navigation bar, collapsed, unless the bar
  also has the `DefaultToolbarItem` of the table.
- `searchToolbarBehavior`'s page example writes `.searchable($searchText)` and `.minimized`; neither compiles. The
  SDK has `searchable(text:…)` and `.minimize`.
- Platform gaps: `.minimize` exists only on iOS, iPadOS, Mac Catalyst and visionOS; `.bottomBar` not on macOS;
  `ToolbarSpacer` not on watchOS, tvOS or visionOS; `DefaultToolbarItem(kind: .search)` not on watchOS or tvOS;
  `searchScopes` not on watchOS.

This compiles for every platform:

```swift
TabView {
    Tab("Library", systemImage: "books.vertical") {
        NavigationStack { LibraryView() }
    }
    Tab(role: .search) {
        NavigationStack { SearchLanding(query: query) }
            .searchable(text: $query, prompt: "Artists, songs and albums")
    }
}
#if os(iOS) || os(macOS)
.tabViewSearchActivation(.searchTabSelection)   // only when the tab exists just to start a search
#endif
```

And on iPhone, search among the bottom-bar items:

```swift
NavigationStack {
    MessageList()
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                Button("Filter", systemImage: "line.3.horizontal.decrease") { showFilters() }
            }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            DefaultToolbarItem(kind: .search, placement: .bottomBar)
            ToolbarSpacer(.fixed, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button("New Message", systemImage: "square.and.pencil") { compose() }
            }
        }
}
.searchable(text: $query)
.searchToolbarBehavior(.minimize)
```

## What the field says and shows
- **Name what is searched in `prompt:`** ("Songs in your library", "Departments and products"): the placeholder tells
  people what search covers (HIG [Search fields](https://developer.apple.com/design/human-interface-guidelines/search-fields)).
- **No results shows the query**: `ContentUnavailableView.search(text: query)`, so a typo is visible
  ([page](https://developer.apple.com/documentation/swiftui/contentunavailableview/search(text:))).
- **Scopes for clear categories, tokens with suggestions.** A scope bar (`searchScopes`) filters among clearly
  defined categories, starting broad. People may not know which tokens exist, so pair tokens with search
  suggestions (HIG Search fields).
- **Search and the bars.** A principal search field (`placement: .toolbarPrincipal`) minimizes the navigation bar
  by default, and a `.topBarPinnedTrailing` item can move to the overflow menu while search is active (see
  `system-chrome.md`).

## Focusing the field from code
- **Put the cursor in the system field with `searchFocused`** (a Find command on ⌘F, a Search button in an empty
  state, after clearing a filter): bind `.searchFocused($isSearchFocused)` next to `.searchable`, which it pairs with
  as the nearest searchable modifier. Setting `true` moves focus into the field and `false` dismisses it; the binding
  also follows people tapping in and leaving ([page](https://developer.apple.com/documentation/swiftui/view/searchfocused(_:))).
  `searchFocused(_:equals:)` matches a value instead of a `Bool`.
- `searchable(text:isPresented:)` presents or dismisses the whole search interface; on iOS and macOS presenting it
  also focuses the field, and the field can lose focus while search stays presented
  ([Managing search interface activation](https://developer.apple.com/documentation/swiftui/managing-search-interface-activation)).
  Focus alone is `searchFocused`.
- Neither exists on watchOS or tvOS, nor does `keyboardShortcut`.

```swift
@FocusState private var isSearchFocused: Bool

NavigationStack {
    RecipeList(query: query)
        .searchable(text: $query, prompt: "Recipes and ingredients")
        .searchFocused($isSearchFocused)
        .toolbar {
            Button("Find", systemImage: "magnifyingglass") { isSearchFocused = true }
                .keyboardShortcut("f")                 // ⌘F with a keyboard
        }
}
```

## Running the query
- **Drive the search from `.task(id: query)`** and start the task with `try await Task.sleep(for:)` as the debounce:
  the next keystroke changes `query`, SwiftUI cancels the task, the sleep throws and no request starts. A `Task`
  per keystroke instead lets a slow old request overwrite newer results.
- Set the loading flag after the sleep, so typing does not flash a spinner, and call `try Task.checkCancellation()`
  before writing results, in case the client ignores cancellation.
- **In the `catch`, return early when `Task.isCancelled`**: the newer task owns the loading and error state, and
  resetting it would hide that task's spinner or show a false error. Do not test for `CancellationError` there: a
  cancelled `URLSession` call throws `URLError` with code `.cancelled` (`concurrency-swift` covers cancellation).
- Clear the results without a request when the trimmed query is empty.
- **When a model owns the search** instead of the view, cancelling its stored `Task` and starting a new one per
  keystroke, debounce with `do { try await Task.sleep(for: .milliseconds(300)) } catch { return }`, never
  `try? await Task.sleep(…)`: a cancelled sleep throws at once, `try?` swallows the error and the cancelled task
  searches anyway, so every keystroke still sends a request. In a view, `.task(id:)` does the cancel-and-replace
  for you.

```swift
List(hits) { SongRow(hit: $0) }
    .overlay {
        if hits.isEmpty && !query.isEmpty && !isLoading {
            ContentUnavailableView.search(text: query)
        }
    }
    .searchable(text: $query, prompt: "Songs in your library")
    .task(id: query) { await run(query) }

private func run(_ raw: String) async {
    let term = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !term.isEmpty else { hits = []; isLoading = false; return }
    do {
        try await Task.sleep(for: .milliseconds(300))   // debounce: the next keystroke cancels this
        isLoading = true
        failed = false
        let found = try await client.search(term)
        try Task.checkCancellation()                    // the client may ignore cancellation
        hits = found
        isLoading = false
    } catch {
        guard !Task.isCancelled else { return }         // a newer task owns the state
        isLoading = false
        failed = true
    }
}
```

See also `system-chrome.md`, `navigation.md`, `modern-api.md` (`.task(id:)`) and `concurrency-swift`.
