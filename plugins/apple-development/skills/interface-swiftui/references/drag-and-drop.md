# Drag and drop from a container (27)

Read this when several items, or a selection, are dragged out of a list, stack or grid, when a drop must be refused,
when reordering needs more than Apple's `reorderable.md` says, or when a `Transferable` type or a custom ID type
fails to compile.

## Drag containers
In a drag container each view carries only its item's identifier, and the container builds the payload when a drag
starts. SwiftUI need not render a view to reach its payload, so lazy containers work, and dragging a selected view
drags the whole selection
([draggable(containerItemID:containerNamespace:)](https://developer.apple.com/documentation/swiftui/view/draggable(containeritemid:containernamespace:))).

| Modifier | Goes on | Does |
|---|---|---|
| `draggable(containerItemID:containerNamespace:)` | each draggable view | marks it with its item's identifier |
| `dragContainer(for:in:_:)`; `dragContainer(for:itemID:in:_:)` when the type is not `Identifiable` | the container | receives the dragged identifiers and returns the items; an empty collection cancels the drag |
| `dragContainerSelection(_:containerNamespace:)` | the container or above | the selected identifiers: a selected view drags them all, an unselected one drags alone |
| `dragConfiguration(DragConfiguration(allowMove: true))` | the source | offers move as well as copy, which is the only operation by default |

```swift
ScrollView {
    LazyVStack {
        ForEach(tickets) { ticket in
            TicketCard(ticket: ticket)
                .draggable(containerItemID: ticket.id)
        }
    }
}
.dragContainer(for: Ticket.self) { ids in
    let dragged = Set(ids)
    return tickets.filter { dragged.contains($0.id) }
}
.dragContainerSelection(selectedIDs)
```

- With several containers of the same item type, give each a `@Namespace` and pass it as `in:` to the container and
  as `containerNamespace:` to its views and selection.
- `dragContainer` takes no `selection:` argument; the selection is always `dragContainerSelection(_:)`.
- `DragConfiguration` only proposes operations; the destination picks one. To remove the source after a move, watch
  `onDragSessionUpdated(_:)` for `.ended(.move)`
  ([DragConfiguration](https://developer.apple.com/documentation/swiftui/dragconfiguration)).
- Not on watchOS or tvOS (`platforms.md`): shared code puts these modifiers behind
  `#if os(iOS) || os(macOS) || os(visionOS)`.
- A drag is never the only way to an action: offer a button, menu or accessibility action as well
  (`accessibility-swiftui`).

## Mac-only pieces
Drag to the Trash (`DragConfiguration(allowMove:allowDelete:)` and `.ended(.delete)`), the shape of the dragged and
dropped previews (`dragPreviewsFormation(_:)`, `dropPreviewsFormation(_:)`: `.pile`, `.list`, `.stack`) and
`DropConfiguration(operation:destination:)` exist only on macOS; on iOS, Mac Catalyst and visionOS they do not
compile. Put them behind `#if os(macOS)`; elsewhere use `DragConfiguration(allowMove:)`.

```swift
PhotoGrid(photos: photos)
    .dragContainer(for: Photo.self) { ids in photos.filter { ids.contains($0.id) } }
    #if os(macOS)
    .dragConfiguration(DragConfiguration(allowMove: false, allowDelete: true))   // drag to the Trash
    .dragPreviewsFormation(.stack)
    .onDragSessionUpdated { session in
        if session.phase == .ended(.delete) { trash(session.draggedItemIDs(for: Photo.ID.self)) }
    }
    #endif
```

- In Mac apps built with the 27 SDK, `dropDestination(for:isEnabled:action:)` on a `List` row performs the drop, as
  on iOS, and reorderable list content accepts drags of a compatible transferable type
  ([macOS 27 release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27-release-notes)).
  One drop target per row serves both platforms; drop any Mac-only workaround.

## Refusing a drop
Attach `dropConfiguration { session in … }` to the destination and return the operation for that moment: `.move`
only when `session.suggestedOperations` contains it, `.copy` as the usual fallback, and `.forbidden` (not allowed at
this time or location) when the drop would break the app's rules. SwiftUI calls the closure often, so that each
location can get its own operation: keep it cheap
([dropConfiguration(_:)](https://developer.apple.com/documentation/swiftui/view/dropconfiguration(_:))).
In a reorder container, `session.reorderDestination(for:in:)` tells where the drop would land.

## Reordering
`reorderable()` and `reorderContainer(for:)` are in Apple's `swiftui-whats-new-27` (`reorderable.md`).
`ReorderDifference` has no `apply(difference:)` or any other method to apply it: write the extension, as that
reference does.

- `reorderable()` enables reordering of the views of the `ForEach` it is on
  ([reorderable()](https://developer.apple.com/documentation/swiftui/dynamicviewcontent/reorderable())). Items that
  must stay put (face-down cards, a pinned row) go in their own `ForEach` without it.

```swift
VStack {
    ForEach(game.faceDown) { CardBack(card: $0) }      // no .reorderable(): these stay put
    ForEach(game.faceUp) { CardFace(card: $0) }
        .reorderable(collectionID: Pile.discard)
}
.reorderContainer(for: Card.self, in: Pile.self) { game.move($0) }
.dropConfiguration { session in
    let target = session.reorderDestination(for: Card.self, in: Pile.self)
    let allowed = session.suggestedOperations.contains(.move) && game.accepts(target)
    return DropConfiguration(operation: allowed ? .move : .forbidden)
}
```

## Types that cross isolation (Swift 6.4)
In a target whose default isolation is `MainActor` (every app target from the Xcode 26 and 27 templates):

- **IDs.** The ID types of `draggable(containerItemID:)`, `dragContainerSelection(_:)`,
  `dragContainer(for:itemID:…)` and the collection ID of `reorderable(collectionID:)` and `reorderContainer(for:in:…)`
  must be `Hashable & Sendable`. Declare your own ID type `nonisolated` (`nonisolated enum Pile: Hashable { … }`);
  `UUID`, `Int` and `String` need nothing. The table is in `layout.md`, "Isolation in layout and scrolling code".
- **`Transferable`** refines `Sendable`. Write the conformance in a `nonisolated extension`: a plain
  `extension Card: Transferable` "crosses into main actor-isolated code" even when the struct is `nonisolated`,
  because a plain extension stays on the main actor. A custom `UTType` constant goes in a `nonisolated extension
  UTType`, or `CodableRepresentation(contentType:)` cannot read it. The general rule is in `concurrency-swift`.
- List the representations from the most faithful to the fallbacks, and declare an exported type in Info.plist
  (`UTExportedTypeDeclarations`) ([Transferable](https://developer.apple.com/documentation/coretransferable/transferable)).

```swift
nonisolated extension UTType {
    static let recipeCard = UTType(exportedAs: "com.example.recipe-card")
}

nonisolated struct RecipeCard: Codable, Identifiable {
    var id: UUID
    var title: String
}

nonisolated extension RecipeCard: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .recipeCard)   // the full card, for apps that know the type
        ProxyRepresentation(exporting: \.title)           // plain text everywhere else
    }
}
```

See also `layout.md`, `scrolling.md`, `platforms.md`, `accessibility-swiftui`, `concurrency-swift` and Apple's
`swiftui-whats-new-27`.
