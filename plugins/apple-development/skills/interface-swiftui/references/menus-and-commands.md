# Menus, context menus and commands

Read this when writing a `Menu`, a context menu, the app's menu bar commands (`.commands`, `CommandMenu`,
`CommandGroup`) or keyboard shortcuts. Menus in the toolbar's overflow are in `system-chrome.md`.

## Menu items
- **Write items as `Button(_:systemImage:)` or `Label`**, so each context shows the icon or the title as it should.
- **The title carries the meaning.** With the 27 SDKs the iPadOS and macOS menu bar, and context menus on macOS,
  hide menu items' symbol images by default; non-symbol images stay. Settings, Share and Print keep their system
  icons. Give an item `.labelStyle(.titleAndIcon)` when its icon must show, typically when the item stands for an
  object or a place (a folder, a device, a document) rather than an action
  ([iOS & iPadOS 27 release notes](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes)).
- **Icons for all items of a group or none**, used sparingly; leave an item without an icon when no symbol clearly
  says what it does, and use the system's symbols for standard actions such as Copy, Share and Delete (HIG
  [Menus](https://developer.apple.com/design/human-interface-guidelines/menus)).
- **Subtitles.** A button's or toggle's subtitle is a second `Text` in its label
  ([Menu](https://developer.apple.com/documentation/swiftui/menu)); a value shown in the menu with no action of its
  own is a `LabeledContent`, whose value becomes the item's subtitle (27 SDKs).
- **Repeatable actions keep the menu open** (zoom in and out, a counter): `.menuActionDismissBehavior(.disabled)` on
  those buttons or on the menu. The modifier exists everywhere, but `.disabled` is unavailable on macOS and watchOS,
  although Apple's page lists the modifier for macOS; shared code wraps it in `#if os(iOS) || os(tvOS) ||
  os(visionOS)`.

```swift
Menu("Zoom", systemImage: "magnifyingglass") {
    Section {
        Button("Zoom In", systemImage: "plus.magnifyingglass") { scale += 0.1 }
        Button("Zoom Out", systemImage: "minus.magnifyingglass") { scale -= 0.1 }
    }
    LabeledContent("Scale", value: scale, format: .percent)   // shows as the item's subtitle
}
#if os(iOS) || os(tvOS) || os(visionOS)
.menuActionDismissBehavior(.disabled)   // stays open for repeated taps
#endif
```

## Context menus on a selectable list
- **One `contextMenu(forSelectionType:menu:primaryAction:)` on the `List` or `Table`**, not a menu per row. The
  closure receives the selected identifiers when the menu opens on a selected row, and an empty set when it opens
  over empty space, even while rows are selected: build the "New …" menu from that empty set ([page](https://developer.apple.com/documentation/swiftui/view/contextmenu(forselectiontype:menu:primaryaction:))).
- **Open goes in `primaryAction`**, not in a tap gesture or a `Button` inside the row, which fight selection. On macOS
  a click selects and a double click runs it; on iOS and iPadOS a tap runs it, and rows are selected only in edit
  mode or with Shift or Command held.
- It needs a container that supports selection; on a `ScrollView` or a lazy stack it never opens. Not on tvOS or
  watchOS.
- Put the actions people use most at the top, and match them to the row's swipe actions
  ([Adopting Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)).
- **Hide what does not apply**, unlike the menu bar: a context menu shows only the actions for the content under it
  (on macOS, Cut, Copy and Paste may stay dimmed), its items carry no `keyboardShortcut` (shortcuts belong in the
  menu bar), and it nests at most one level of submenu (HIG
  [Context menus](https://developer.apple.com/design/human-interface-guidelines/context-menus)).

```swift
List(documents, selection: $selection) { document in
    Text(document.name)
}
.contextMenu(forSelectionType: Document.ID.self) { ids in
    if ids.isEmpty {                                         // opened over empty space
        Button("New Document", systemImage: "plus") { create() }
    } else {
        Button("Duplicate", systemImage: "plus.square.on.square") { duplicate(ids) }
        Button("Delete", systemImage: "trash", role: .destructive) { delete(ids) }
    }
} primaryAction: { ids in
    open(ids)                                                // double click on Mac, tap on iPhone and iPad
}
```

## Menu bar commands (iPad and Mac)
- **Declare the app's commands on the scene** with `.commands { … }`: on Mac and iPad they build the menu bar (HIG [The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar)).
  Include the standard sets you support, such as `TextEditingCommands()` and `SidebarCommands()`, and keep the
  system's menus and their order.
- **Add the optional sets your windows need**: `InspectorCommands()` with an inspector (Show Inspector, ⌃⌘I) and
  `ToolbarCommands()` with a toolbar (Show Toolbar, Customize Toolbar…); neither appears until added. On macOS,
  `onDeleteCommand(perform:)` handles the system's Delete command and the Delete and Forward Delete keys while its
  view has focus.
- **Every toolbar action is also a command**, because people can customize or hide the toolbar (HIG Toolbars). Give
  the frequent ones a `keyboardShortcut`.
- **Tabs can be View-menu items** with ⌘1, ⌘2 and so on, one per tab, as another way to switch sections.
- **Disable, never hide.** A command that does not apply right now stays in the menu, dimmed with `.disabled(_:)`;
  removing it with an `if` breaks the place people learned for it, and a menu whose items are all unavailable still
  opens (HIG The menu bar and Menus).
- **Commands act on the window in front.** iPadOS, macOS and visionOS show several windows of one app, each with its
  own model. Publish the window's `@Observable` model at the window's root with `.focusedSceneValue(model)` and read
  it in the `Commands` with `@FocusedValue(Model.self)`: the value stays visible to commands while that scene is
  active, wherever focus is inside it
  ([focusedSceneValue(_:_:)](https://developer.apple.com/documentation/swiftui/view/focusedscenevalue(_:_:))). It is
  `nil` with no window in front, so the command is disabled then. One store handed to the `Commands` initializer
  makes Duplicate act on the same data whichever window is in front.
  - `.focusedValue(model)` instead when the command depends on which view inside the window has focus.
  - `@FocusedObject` and `focusedObject(_:)` take only `ObservableObject` types; with an `@Observable` class they do
    not compile.
  - Publish the model, not an action closure: a closure in a focused value invalidates its readers
    (`swiftui-specialist`, `environment.md`).

This compiles for iOS, iPadOS, macOS and visionOS:

```swift
struct RecipeCommands: Commands {
    @FocusedValue(RecipeBook.self) private var book   // the front window's model, or nil

    var body: some Commands {
        CommandMenu("Recipe") {
            Button("Duplicate", systemImage: "plus.square.on.square") { book?.duplicateSelection() }
                .keyboardShortcut("d")
                .disabled(book?.selectedRecipe == nil)   // dimmed, never removed; also with no window
            Button("Show in Folder", systemImage: "folder") { book?.revealSelection() }
                .labelStyle(.titleAndIcon)               // a place: keep its icon
                .disabled(book?.selectedRecipe == nil)
        }
        CommandGroup(before: .sidebar) {
            Button("Library") { book?.section = .library }.keyboardShortcut("1")
            Button("Search") { book?.section = .search }.keyboardShortcut("2")
        }
        TextEditingCommands()
        SidebarCommands()
    }
}

struct RecipeWindow: View {
    @State private var book = RecipeBook()           // one model per window

    var body: some View {
        RecipeBrowser(book: book)
            .focusedSceneValue(book)                  // seen by the commands while this window is in front
    }
}

// In the App: WindowGroup { RecipeWindow() }.commands { RecipeCommands() }
```

See also `mac.md`, `system-chrome.md`, `off-switches.md`, `accessibility-swiftui` (keyboard access) and Apple's
`swiftui-specialist`.
