# Navigation and presentation

Read this for `NavigationStack` per tab, navigation destinations, sheets from an enum and `onDismiss`, drafts that
outlive a layout change, dismissing, dialogs and error alerts, and zoom or cross-fade transitions: how the pieces fit.

## Stacks and tabs
- `NavigationView` is soft-deprecated (Apple's `soft-deprecated-apis.md`).
- **One `NavigationStack` per `Tab`**, inside the tab. A stack around the whole `TabView` pushes over the tab bar and
  shares one path between sections that should each keep their own.
- Hold the path as state (`@State private var path: [Recipe]` or `NavigationPath`) when code needs to push, pop or
  restore; keep it at the tab's root, above anything that changes with size.
- On iPad and Mac, `NavigationSplitView` is the native sidebar and detail; do not build one from stacks.

## Destinations
- **`navigationDestination(for:destination:)` once per data type per stack**, and push with
  `NavigationLink(value:)`. Several modifiers for several types are fine.
- **Put it outside lazy containers.** Apple's page says not to place it inside `List` or `LazyVStack`, which create
  children only when on screen, so the stack might not see it
  ([page](https://developer.apple.com/documentation/swiftui/view/navigationdestination(for:destination:))). Attach it
  to the `List` itself or above.
- Do not mix value-based links with `NavigationLink(destination:)` in the same stack: the view-based link cannot be
  represented in the path, so restoring or popping programmatically stops matching what is shown.

## Sheets from one enum
- **One optional enum instead of several Booleans**: `@State private var sheet: Sheet?` with an `Identifiable` enum
  and `.sheet(item: $sheet)`. Two Booleans can both be true; the enum says only one sheet shows at a time, which is
  also what the HIG asks.
- **Close from inside with `@Environment(\.dismiss)`**, not by passing the parent's binding down.
- In the sheet's toolbar, `Button(role: .close)` or `.cancellationAction` to leave and `.confirmationAction` for
  Done; with unsaved edits, Cancel plus Done and a confirmation before discarding. See `system-chrome.md` for that
  rule, sizing, placement and the sheet's background.
- **The choice lives in the sheet's buttons; `onDismiss` runs for every dismissal.** It runs when the person swipes
  the sheet away, when code sets the item to `nil`, and when the item changes to another value, which dismisses the
  sheet and presents a new one ([sheet(item:onDismiss:content:)](https://developer.apple.com/documentation/swiftui/view/sheet(item:ondismiss:content:))).
  It cannot tell these apart, so Save and Cancel do their work in their own actions
  and `onDismiss` keeps only what is right however the sheet left, such as reloading a list. Never clear the item, a
  selection or a draft there: on a replacement it can wipe what the new sheet opened with.
- **`fullScreenCover(item:)` replaces its item differently** (measured on iOS and iPadOS 27.3): `onDismiss` does not run,
  and the new item's content keeps the old one's `@State`, so a draft typed for one item shows up in the next. Put
  `.id(item.id)` on the content.

```swift
enum Sheet: Identifiable {
    case newRecipe
    case edit(Recipe)

    var id: String {
        switch self {
        case .newRecipe: "new"
        case .edit(let recipe): "edit-\(recipe.id)"
        }
    }
}

@State private var library = Library()
@State private var sheet: Sheet?

List(library.recipes) { … }
    .sheet(item: $sheet, onDismiss: { library.reload() }) { sheet in   // right however the sheet left
        switch sheet {
        case .newRecipe: RecipeEditor(onSave: { library.add($0) })
        case .edit(let recipe): RecipeEditor(recipe: recipe, onSave: { library.save($0) })   // Save does the work
        }
    }
```

## Drafts that outlive a layout change
When the same editor shows as a sheet in narrow windows and as a column in wide ones, the sheet and the column are
two views: crossing between them on a resize or a fold starts the editor afresh and drops what was typed (SKILL.md,
"Switching modifiers by state"). Keep the selection and the unsaved draft in the screen's model, keyed by the item's
ID, not in `@State` inside the editor: store which item and its draft, and derive where it shows from the space.

```swift
@Observable final class LibraryModel {
    var selection: Recipe.ID?
    var drafts: [Recipe.ID: RecipeDraft] = [:]   // survives the editor moving between sheet and column
}
```

## Dialogs
- `alert` and `confirmationDialog` with an `item:` binding are in `swiftui-whats-new-27`.
- Attach `confirmationDialog` to the button that triggers it, not to the whole screen. In regular widths on iOS the
  dialog shows as a popover (Apple's page); attaching it to the button keeps it beside what triggered it, as in
  Apple's example. The exception is a button inside a `ToolbarOverflowMenu`, which has no place on screen to anchor
  to; attach the dialog to the view that owns the toolbar.
- Give destructive choices `role: .destructive`. Dialogs include a standard dismiss action by default; a button with
  `role: .cancel` replaces it
  ([page](https://developer.apple.com/documentation/swiftui/view/confirmationdialog(_:ispresented:titlevisibility:actions:))).
  On iOS, tvOS and watchOS the buttons' labels must be `Text`; other views are omitted.
- **The Cancel button only dismisses.** Where the dialog shows as a popover (regular widths on iOS), the system draws
  no dismiss button and a tap outside closes it, so a `role: .cancel` button may not appear at all. A real choice
  (Save Draft, Keep Editing) is an ordinary button with no role.

```swift
Button("Delete All", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
    .confirmationDialog("Delete all recipes?", isPresented: $isConfirmingDelete) {
        Button("Delete All", role: .destructive) { deleteAll() }
    }

Button("Close Draft") { isConfirmingClose = true }
    .confirmationDialog("Save the draft?", isPresented: $isConfirmingClose) {
        Button("Save Draft") { saveDraft() }
        Button("Discard Draft", role: .destructive) { discardDraft() }
        Button("Cancel", role: .cancel) { }   // dismissal only: may not be drawn
    }
```

- **An error alert binds to the optional error**: `alert(error: $error)` (27 for any `Error`) shows while the error is
  not `nil` and sets it back to `nil` when an action dismisses the alert. The title is the error's
  `errorDescription` when it is a `LocalizedError`, otherwise its `localizedDescription`
  ([page](https://developer.apple.com/documentation/swiftui/view/alert(error:actions:)-dxc7)). With `message:`, both
  closures receive the error; without it, `actions` takes no parameter.

```swift
enum ExportError: LocalizedError {
    case diskFull

    var errorDescription: String? { String(localized: "Export failed") }
    var recoverySuggestion: String? { String(localized: "Free some space and try again.") }
}

@State private var exportError: ExportError?

ExportForm(error: $exportError)
    .alert(error: $exportError) { _ in
        Button("OK") {}
    } message: { error in
        Text(error.recoverySuggestion ?? "")
    }
```

## Zoom and cross-fade transitions
- **Zoom from a source**: `matchedTransitionSource(id:in:)` on the source, `navigationTransition(.zoom(sourceID:in:))`
  on the destination, sharing one `@Namespace`. Names like `navigationTransitionSource` or
  `navigationZoomTransition` do not exist. Zoom is not on macOS.
- **A sheet that zooms out of a toolbar button**: mark the item, `ToolbarItem { … }.matchedTransitionSource(id:in:)`
  (the `ToolbarContent` overload of Apple's example), and put `navigationTransition(.zoom(sourceID:in:))` on the
  sheet's content ([page](https://developer.apple.com/documentation/swiftui/toolbarcontent/matchedtransitionsource(id:in:))).
  That overload exists on iOS, iPadOS and Mac Catalyst only: in shared code wrap it and the zoom in `#if os(iOS)`.
- **Put `navigationTransition(_:)` on the root view** of the destination or the sheet, outside containers such as
  `VStack` ([page](https://developer.apple.com/documentation/swiftui/view/navigationtransition(_:))).
- **Cross-fade a sheet** (27): `navigationTransition(.crossFade)` on the sheet's content, with a capital F
  (`.crossfade` does not exist). Not on macOS. Apple documents it for sheets; on a `NavigationStack` destination it
  has no effect: the push and the pop still slide.
- **A transition chosen by state** (27) wraps each choice in `AnyNavigationTransition` and keeps one
  `navigationTransition(_:)`: the transitions are different types, so a ternary between `.crossFade` and
  `.automatic` does not compile, and two branches would split the view's identity
  ([AnyNavigationTransition](https://developer.apple.com/documentation/swiftui/anynavigationtransition)). The eraser
  exists on every platform; `.zoom` and `.crossFade` still need `#if !os(macOS)`.

```swift
@Namespace private var zoom

NavigationLink(value: recipe) { RecipeRow(recipe: recipe) }
    .matchedTransitionSource(id: recipe.id, in: zoom)

// in navigationDestination:
RecipeDetail(recipe: recipe)
    .navigationTransition(.zoom(sourceID: recipe.id, in: zoom))

// a sheet that cross-fades only when it opens from a link:
InfoSheet()
    .presentationDetents([.medium])
    .navigationTransition(openedFromLink ? AnyNavigationTransition(.crossFade)
                                         : AnyNavigationTransition(.automatic))
```

See also `system-chrome.md`, `layout.md` and Apple's `swiftui-specialist` and `swiftui-whats-new-27`.
