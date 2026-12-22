# Isolation: where code runs

Read it for "crosses into main actor-isolated code" and anything about where code runs. Everything here is in the
Swift 6 language mode, and holds the same on every Apple platform at 27: the declarations involved are identical
across the SDKs.

## Default `MainActor` isolation (Swift 6.2, SE-0466)

With default isolation `MainActor`, every declaration that has no isolation of its own is inferred `@MainActor`. The
exceptions (SE-0466 › Default actor isolation inference): declarations with explicit isolation, isolation inferred from
a superclass, override, protocol or enclosing type, everything inside an `actor`, declarations that cannot be isolated
(typealiases, enum cases, imports), and types nested in a `nonisolated` type. Extensions of a `nonisolated` type are
not on the list (next section).

Apple's Xcode documentation recommends the mode for "apps, scripts, and other executable targets", and SE-0466 rejects
it as a language default because it is wrong for libraries and highly concurrent servers. So:

- App and executable targets: `MainActor` default is a good choice. Most code stays on the main actor and concurrency
  is opted into per type or function.
- Library, framework and package targets: keep `nonisolated` default, and mark the UI-facing types `@MainActor`.
  Expose CPU work as synchronous `nonisolated` functions (or plain `async` ones, which run on the caller's actor), not
  `@concurrent`: only the caller knows whether its input is small enough to stay where it is, and an app wraps the
  call in its own `@concurrent` function when profiling says so. The SDK does the same: `JSONDecoder.decode` is
  synchronous. Keep `@concurrent` for entry points whose whole purpose is long background work.
- Test targets: keep `nonisolated` default ([testing.md](testing.md) has the cost).

SE-0466 also says types whose primary declaration directly conforms to a protocol inheriting `SendableMetatype` (so a
`Sendable`-refining protocol) are not inferred `@MainActor`. That is why `struct OpenNote: AppIntent` is nonisolated
in a `MainActor`-default target, and its `perform()` cannot call main-actor code synchronously (Apple's
`app-intents-specialist`: hop explicitly). Do not lean on the rule elsewhere, because it often does not apply:

- A protocol declared in a `MainActor`-default target is `@MainActor` itself. With `protocol Job: Sendable` there,
  `struct Ping: Job` inherits `@MainActor` from `Job`, and `Ping().run()` from a nonisolated function fails as a call
  to a main actor-isolated method; with `nonisolated protocol Job: Sendable` it compiles.
- A protocol declared there that refines an SDK protocol (`Identifiable`, `Hashable`, `Codable`) makes every conformer
  fail with "conformance of 'User' to protocol 'DatabaseModel' crosses into main actor-isolated code", although the
  target infers isolated conformances, while conforming to the SDK protocol directly works. Declare it `nonisolated protocol
  DatabaseModel: Identifiable`; it then serves main-actor and nonisolated conformers alike.
- A type that conforms to `Sendable` directly (`struct Plain: Sendable`) stays `@MainActor`, and so does a `Shape`
  type (below).

Write `nonisolated` where you mean it, on the protocol as well as the type.

## `nonisolated` on types and members (Swift 6.1, SE-0449)

`nonisolated` can mark a whole type, an extension, or a member, and cuts off inferred global-actor isolation. In a
`MainActor`-default target it is the normal way to say "this works from anywhere": a `nonisolated struct`, a
`nonisolated let id`, a `nonisolated init`. Mixing isolated and nonisolated members in one `@MainActor` or other
`Sendable` type is ordinary.

**It does not reach the type's extensions.** In a `MainActor`-default target, members of a plain `extension` of a
`nonisolated` type are `@MainActor`:

- calling one from `nonisolated` or `@concurrent` code fails ("call to main actor-isolated instance method 'tokens()'
  in a synchronous nonisolated context");
- a witness placed there for a conformance declared on the type fails with `ConformanceIsolation`, even when the
  protocol is `nonisolated`;
- a conformance declared there to a protocol that refines `Sendable` (`Transferable`) fails the same way;
- **a conformance declared there to `Encodable`, `Comparable` or `CustomStringConvertible` with hand-written witnesses is a
  data race that nobody reports** (Swift 6.4.4, Debug and Release, Xcode's template settings): it compiles with no
  diagnostic, and those `@MainActor` witnesses then run off the main actor and can touch its state unchecked.

Write `nonisolated extension T` for every extension whose members or conformances must work off the main actor: it turns
that race into a compile error. Look for plain extensions of `nonisolated` types when you review such a target. (Synthesized
`Codable` encoding and `Shape.path(in:)` in a plain extension happened to compile and work on Swift 6.4.4; do not rely on it.)

```swift
nonisolated struct Tokenizer { var input: String }

nonisolated extension Tokenizer {       // without `nonisolated` here, tokens() is @MainActor
    func tokens() -> [Substring] { input.split(separator: " ") }
}
```

A `nonisolated` member of a `@MainActor` class cannot touch the class's mutable stored properties; it can read `let`
properties of `Sendable` type.

**A class that is not `Sendable` takes one isolation for all its members.** Do not put `@MainActor` (or another
global actor) on some methods of a non-`Sendable` class: every call into such a member from anywhere but the main
actor sends the whole instance there, so an actor that owns it, or a nonisolated function that keeps using it, fails
with "sending 'self.feed' risks causing data races"; `Task { @MainActor in … self … }` inside the class fails the same
way. Decide for the type: UI state makes the whole class `@MainActor` (which also makes it `Sendable`); otherwise keep
every member nonisolated and let main-actor callers do the main-actor work.

**Async helpers that run a caller's closure** (`withScope { … }`, a transaction, a test fixture) must run on the
caller's actor, or callers get "sending value of non-Sendable type '() async -> ()' risks causing data races". Under
NonisolatedNonsendingByDefault a plain `async` function already does. In a module that may build without the feature
(a package that does not enable it), write `nonisolated(nonsending)` on the helper: it means the same with the feature
on or off, as `@concurrent` does for the opposite.

```swift
public nonisolated(nonsending) func withScope<R>(_ operation: () async throws -> R) async rethrows -> R {
    try await operation()                // runs on the caller's actor
}
```

## Where a `Task { }` gets its isolation

- In code isolated to a global actor (the main actor included), the closure is isolated to that actor.
- In an actor method, the closure is isolated to the actor only when it uses `self`. Otherwise it is nonisolated, and
  capturing a non-`Sendable` value the method keeps using is "sending value of non-Sendable type '@concurrent () async
  -> ()' risks causing data races". The same happens in a `nonisolated(nonsending)` function, which is any plain
  `nonisolated async` function under NonisolatedNonsendingByDefault.
- Only a use of `self` in the body counts, an implicit one included (`Task { count += 1 }`). Writing `[self]` in the
  capture list without using `self` does not: the compiler drops the capture ("capture 'self' was never used") and
  the task stays nonisolated. To keep the task on the actor, use the actor's state in it.
- A non-`Sendable` type that starts a task touching `self` gets "passing closure as a 'sending' parameter risks causing
  data races". Prefer making the method `async` and letting the caller create the task. When the type must start it,
  take the caller's isolation and use it inside the closure; without that use the closure is not isolated to it and
  the error stays. The parameter spreads to callers that are generic over isolation, so keep it to the few places that
  need it:

```swift
nonisolated final class Poller {
    var ticks = 0
    func start(isolation: isolated (any Actor)? = #isolation) {
        Task {
            _ = isolation            // makes the task run on the caller's actor
            ticks += 1
        }
    }
}
```

## Models and helpers in a `MainActor`-default target

Every value type in such a target is `@MainActor`, and so are its synthesized conformances:

- `struct Item: Codable` used directly in `@concurrent` code fails:
  `main actor-isolated conformance of 'Item' to 'Encodable' cannot be used in @concurrent context`
  (`IsolatedConformances`). `Hashable` behaves the same in a
  nonisolated function.
- Encoding `[Item]` instead of `Item` compiles and runs with no diagnostic. The checker does not see the
  conformance through the array's conditional conformance, so a clean build does not prove the model is safe.
- Where the single-value form is rejected (with both Approachable Concurrency features on):
  `decode(Item.self, …)` fails in a `@concurrent` function and in a synchronous `nonisolated` one, but compiles in a
  plain `nonisolated async` function, which runs on the caller's actor under NonisolatedNonsendingByDefault. State
  that rule exactly when you explain the error; "it always fails off the main actor" is wrong. So in a plain
  `nonisolated async` method, such as a client's fetch, both forms compile: the array form is not why that code
  compiles, it only hides the problem where the single form would be rejected.

Decide by where the type is used, not by whether the build is clean: a model, DTO, parser, formatter or client that is
used off the main actor (in `@concurrent` functions, actors, background tasks, packages) is declared `nonisolated`:

```swift
nonisolated struct Item: Codable, Hashable, Sendable {
    var name: String
}
```

A `Transferable` model (drag and drop, `ShareLink`, the pasteboard) adds two traps, because `Transferable` refines
`Sendable` and its representations run off the main actor:

- `extension RecipeCard: Transferable { … }` fails with `ConformanceIsolation` even when the struct is `nonisolated`
  (a plain extension is `@MainActor`): write `nonisolated extension`.
- A custom type declared as `extension UTType { static let recipeCard = … }` is main-actor isolated, so
  `CodableRepresentation(contentType: .recipeCard)` fails with "main actor-isolated static property 'recipeCard' can
  not be referenced from a nonisolated context": declare that extension `nonisolated` too.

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
        CodableRepresentation(contentType: .recipeCard)   // the full value first
        ProxyRepresentation(exporting: \.title)           // plain text for every other destination
    }
}
```

## Isolated conformances (Swift 6.2, SE-0470)

A `@MainActor` type can conform to a nonisolated protocol with a conformance that is only usable on the main actor:

```swift
@MainActor final class StickerModel { var items: [Sticker] = [] }

extension StickerModel: @MainActor Exportable {
    func export() { /* touches main-actor state */ }
}
```

- `@MainActor extension StickerModel: Exportable` is a different thing: it isolates the members, not the conformance,
  and fails with `ConformanceIsolation` unless InferIsolatedConformances is on (it always is in a `MainActor`-default
  target).
- An isolated conformance cannot satisfy a `Sendable` or `SendableMetatype` requirement, so it cannot be used by
  generic code that sends the type across isolation. The toolchain notes `isolated-conformances.md` and
  `sendable-metatypes.md` explain both.
- With InferIsolatedConformances, conformances of global-actor types inherit that actor without the `@MainActor`
  spelling. Default isolation `MainActor` turns the feature on by itself (SE-0470 asks for it), so every
  `MainActor`-default target infers isolated conformances whatever its feature settings; a `nonisolated`-default
  target needs the feature ([settings.md](settings.md)). Write the spelling anyway in code that must also build where
  the feature is off (packages consumed by others).
- The inference happens only when the witnesses are isolated. To keep a type on the main actor but make one
  conformance usable anywhere, mark that conformance's witnesses `nonisolated` and spell the conformance
  `: nonisolated P` (SE-0470; the 27 SDKs write `extension ProgressManager: nonisolated Observable`). The compiler then
  checks it at the declaration ("crosses into main actor-isolated code" while a witness is still isolated) instead of
  at a distant use ("main actor-isolated conformance … cannot be used in @concurrent context").

```swift
final class Account: nonisolated Labeled {        // @MainActor through default isolation
    var balance = 0                                // stays main-actor
    nonisolated var label: String { "account" }    // witness usable anywhere
}
```

Do not discover capabilities with a dynamic cast (`as? any Exportable`, `is Exportable`) in code that can run off the
main actor when main-actor types conform through an isolated conformance, written or inferred. The cast checks the
current executor at run time (SE-0470) and returns `nil` off the actor, with no diagnostic: an exporter, logger or
plugin registry silently skips those types. The same `nonisolated` function found the conformance when called on the
main actor and missed it when called from `@concurrent` code. Make that conformance `: nonisolated P` as above, or do
the cast on the main actor.

When main-actor types, actors and plain types must all conform to one protocol whose requirements read or change the
conformer's state, make those requirements `async` (`var title: String { get async }`, `func refresh() async`). A
synchronous member on any actor satisfies an `async` requirement and callers `await` it, so no isolated conformance is
needed; a synchronous requirement cannot be satisfied by an actor's isolated member at all ("crosses into actor-isolated
code"). In a `MainActor`-default target declare the protocol `nonisolated`. In a `nonisolated`-default target leave
that word off: there, with InferIsolatedConformances off, an explicit `nonisolated protocol` makes a `@MainActor`
conformer's witnesses nonisolated ("main actor-isolated property 'title' can not be mutated from a nonisolated
context").

```swift
nonisolated protocol Refreshable {               // MainActor-default target
    var title: String { get async }
    func refresh() async
}
@MainActor final class ScreenModel: Refreshable { var title = "Home"; func refresh() { title += "!" } }
actor FeedStore: Refreshable { var title = "Feed"; func refresh() { title += "!" } }
```

A protocol that is itself `@MainActor` (written so, or declared in a `MainActor`-default target) is a different case:
it passes its actor to the types that conform to it (SE-0316), and where the conformance is written decides how far.

- On the type's own declaration, the whole type becomes `@MainActor`, members unrelated to the protocol included. In an
  extension, even in the same file, only that extension's members do; the rest keeps its own isolation. This shows in
  `nonisolated`-default targets (libraries, packages); in a `MainActor`-default target the type is `@MainActor`
  anyway, and an explicit `nonisolated struct T: P` stays nonisolated.
- An `actor` cannot conform: "actor 'Store' cannot conform to global-actor-isolated protocol 'Presenter'". If an
  actor must, isolate only the requirements that need it (`@MainActor func present()` inside the protocol) and mark
  the actor's method `@MainActor` too; it is not inferred, and without it the conformance fails with
  `ConformanceIsolation`.

```swift
// In a nonisolated-default target, such as a package
@MainActor protocol Presenter { func present() }

struct Banner: Presenter {                     // the whole type is @MainActor
    func present() {}
    func label(for count: Int) -> String { "\(count) new" }
}

struct Toast {
    func label(for count: Int) -> String { "\(count) new" }   // stays nonisolated
}
extension Toast: Presenter {                   // only present() is @MainActor
    func present() {}
}
```

## SwiftUI protocols and closures (SDK 27.3)

From the version 27.3 SDK interfaces:

| Protocol or parameter | Isolation | Consequence |
|---|---|---|
| `View`, `ViewModifier`, `App`, `Scene`, the `…Style` protocols such as `ButtonStyle`, `LabelStyle`, `FormStyle` | `@preconcurrency @MainActor` | A conforming type is `@MainActor`, statics included; a `static let` of a non-`Sendable` type inside a `View` compiles. |
| `Shape` | `nonisolated`, refines `Sendable`, `Animatable` and `View` | In a `MainActor`-default target, `struct Wedge: Shape` fails with `ConformanceIsolation`, and so does the spelled-out `struct Wedge: @MainActor Shape`: a protocol that refines `Sendable` cannot take an isolated conformance ("cannot form main actor-isolated conformance … to SendableMetatype-inheriting protocol"). Declare it `nonisolated struct Wedge: Shape`, which compiles. |
| `ShapeStyle` | refines `Sendable` | Custom styles must hold `Sendable` data. |
| `Transferable` (CoreTransferable) | `@preconcurrency`, refines `Sendable` | Declare the conformance in a `nonisolated extension`, with its custom `UTType` constants (previous section). |
| Values typed `Hashable & Sendable` or `Equatable & Sendable`: `ScrollPosition.scrollTo(id:)`, `reorderable(collectionID:)`, `draggable(containerItemID:)`, `onGeometryChange(for:of:action:)` | — | A plain `struct` or `enum` there fails with "main actor-isolated conformance of 'Anchor' to 'Hashable' cannot satisfy conformance requirement for a 'Sendable' type parameter" (`IsolatedConformances`), with or without `: Sendable`. Declare it `nonisolated`. `scrollPosition(id:)` and `onScrollGeometryChange` ask only for `Hashable` or `Equatable` and accept it. |

`Binding(get:set:)` takes `@_inheritActorContext @isolated(any) @Sendable` closures under `@preconcurrency`. Inside a
`View` body or any `@MainActor` code the closures inherit the main actor, so capturing a non-`Sendable` class there
compiles. In a nonisolated context the same capture is a `SendableClosureCaptures` warning, not an error, because of the
`@preconcurrency`.

`@Observable` classes: Apple's `swiftui-specialist` says to mark them `@MainActor` unless the target already has
`MainActor` default isolation. For the rest of SwiftUI, use `interface-swiftui`.

## `isolated deinit` (Swift 6.2, SE-0371)

A `deinit` is nonisolated by default, so it cannot touch an actor-isolated class's state. `isolated deinit` runs it on
the class's actor:

```swift
@MainActor final class Session {
    var token = ""
    isolated deinit { token = "" }
}
```

When the last release happens off that actor, the `deinit` is enqueued and runs later. SE-0371 therefore warns against
releasing scarce resources (file descriptors, connections) this way: give them an explicit `await close()` or a
`with…` scope instead.

See also `diagnostics.md`, `shared-state.md`, `interface-swiftui` and Apple's `swiftui-specialist`.
