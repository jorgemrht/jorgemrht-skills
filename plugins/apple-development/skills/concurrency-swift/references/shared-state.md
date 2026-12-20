# Shared state: actor, `@MainActor`, `Mutex`, `Atomic`, globals

Read it when choosing how to protect state or fixing "not concurrency-safe".

## Choosing the protection

| The state is… | Use | Why |
|---|---|---|
| Read and written by UI code | `@MainActor` (or the target's `MainActor` default) | The UI already runs there; no hops, no `await` for UI code. |
| Mutable, shared by many tasks, with async work between reads and writes | an `actor` | Serializes access and lets callers `await`; work runs off the main actor. |
| Mutable, touched in short synchronous sections (a cache lookup, a counter, a registry) | a `Mutex` inside a `final class …: Sendable` | No `await` for callers, no actor hop; the lock is held only for the closure. |
| A single integer or flag | `Atomic` | Lock-free. |
| Mutable, used by one owner at a time (a parser, a builder, a paginator, a per-screen cache) | a `nonisolated` class that is not `Sendable`, with ordinary `async` methods | Runs on whichever actor owns it; keeps synchronous access and plain conformances. Below. |
| Immutable after creation | a `Sendable` struct or a `final class` with only `let` `Sendable` properties | Nothing to protect. |

An `actor` cannot be `@Observable` ("'@Observable' cannot be applied to actor type"; Apple's
`swiftui-specialist` says the same): state a view observes lives in a `@MainActor` `@Observable` class that awaits the
actor.

`@MainActor` is a choice about *where code must run*, not a fix for a compiler error. Putting a type that has nothing
to do with UI on the main actor to silence a diagnostic moves its work onto the thread that draws the interface.

## State with one owner: a class that is not `Sendable`

A helper whose mutable state only its owner uses needs neither an actor nor `@MainActor`. With
NonisolatedNonsendingByDefault its `async` methods run on the owner's actor, so an actor or a main-actor model can keep
it in a `let` and `await` it with no diagnostic. Without the feature the same call is "sending 'self.paginator' risks
causing data races", because the method would leave the owner's actor and take the instance with it. In a
`MainActor`-default target write `nonisolated` on the class, or it becomes main-actor code that an actor cannot call
synchronously.

```swift
nonisolated final class Paginator {              // not Sendable: one owner at a time
    private(set) var pages: [Page] = []
    func reset() { pages = [] }
    func loadNext() async throws { pages.append(try await fetchPage(pages.count)) }
}

actor Feed {
    let paginator = Paginator()
    func more() async throws { try await paginator.loadNext() }     // runs on Feed
}

@Observable final class FeedModel {              // @MainActor through default isolation
    let paginator = Paginator()
    func more() async throws { try await paginator.loadNext() }     // runs on the main actor
}
```

The same holds for a helper that is not thread-safe (it keeps scratch buffers: an extractor, a formatter, a parser)
when parallel child tasks need one: create one inside each child instead of sharing a stored one. Sharing it is
reported as "sending 'self' risks causing data races", naming the value that holds the helper, not the helper. Fix in
this order: stop sharing; share a `Sendable` value (such as `Data`) instead; only then isolate the state to an actor.
In a `MainActor`-default target declare the helper `nonisolated`: otherwise each `async let` runs `extract` on the main
actor, one after the other, and the code still compiles with no diagnostic.

```swift
nonisolated struct Palette: Sendable { var colors: [UInt32] }

nonisolated final class ColorExtractor {                 // not thread-safe: reuses a scratch buffer
    private var scratch: [UInt8] = []
    func extract(_ data: Data) -> Palette {
        scratch.removeAll(keepingCapacity: true)
        scratch.append(contentsOf: data.prefix(1024))
        return Palette(colors: scratch.prefix(4).map { UInt32($0) })
    }
}

nonisolated struct PhotoProcessor {
    @concurrent func palettes(_ front: Data, _ back: Data) async -> (Palette, Palette) {
        async let a = ColorExtractor().extract(front)     // one extractor per child task
        async let b = ColorExtractor().extract(back)
        return await (a, b)
    }
}
```

## A network client with no mutable state

A client that only builds requests and calls `URLSession` keeps no mutable state; `URLSession` is `Sendable` and its
async methods do not block the caller. It needs neither an actor nor `@MainActor`:

```swift
nonisolated final class APIClient: Sendable {   // `nonisolated` matters in a MainActor-default target
    private let session: URLSession
    private let baseURL: URL
    init(session: URLSession = .shared, baseURL: URL) { self.session = session; self.baseURL = baseURL }

    func user(id: User.ID) async throws -> User {
        let (data, _) = try await session.data(from: baseURL.appending(path: "users/\(id)"))
        return try JSONDecoder().decode(User.self, from: data)   // `User` must be nonisolated too
    }
}
```

Add state and the answer changes: a token cache that is refreshed with an `await` → make the client an `actor` (and
deduplicate the refresh, as in "Actors and reentrancy" below); a synchronous in-memory cache → keep the class and guard the cache with a `Mutex`.
The decoded value goes to the UI, where the `@MainActor` view model stores it.

## Actors and reentrancy

An actor runs one piece of its code at a time, but every `await` inside an actor method is a point where other calls
to the same actor can run. State read before an `await` may be stale after it.

- Re-check after each `await` instead of carrying a conclusion across it; never force-unwrap actor state after one.
- Do the check and the mutation in one synchronous stretch.
- To avoid doing the same async work twice, store the in-flight task and let later callers await it:

```swift
actor TokenStore {
    private var token: Token?
    private var refresh: Task<Token, any Error>?

    func current() async throws -> Token {
        if let token, !token.isExpired { return token }
        if let refresh { return try await refresh.value }
        let task = Task { try await Self.fetchToken() }
        refresh = task
        defer { refresh = nil }
        let fresh = try await task.value
        token = fresh
        return fresh
    }

    @concurrent private static func fetchToken() async throws -> Token { /* network */ }
}
```

Actor initializers (SE-0327): an `async init` is isolated to the actor once `self` is fully initialized, so it can
call the actor's methods. A synchronous `init` has a `nonisolated self`: it may set stored properties directly, but any
other use of `self` (calling a method, capturing it) makes the rest of the initializer nonisolated.

The examples in this file compile in both a `nonisolated` and a `MainActor`-default target.

## `Mutex` and `Atomic` (Swift 6.0, SE-0433, SE-0410)

Both are in the `Synchronization` module, available since macOS 15, iOS 18, watchOS 11, tvOS 18 and visionOS 2, so
always present at 27.

```swift
import Synchronization

final class Cache: Sendable {                 // passes the Sendable check with no @unchecked
    private let storage = Mutex<[URL: Data]>([:])
    func value(for url: URL) -> Data? { storage.withLock { $0[url] } }
    func insert(_ data: Data, for url: URL) { storage.withLock { $0[url] = data } }
}

final class HitCounter: Sendable {
    private let hits = Atomic<Int>(0)
    func hit() { hits.add(1, ordering: .relaxed) }
}
```

- `withLock` takes a synchronous closure: an `await` inside is a compile error. That is the point; the lock is never
  held across a suspension.
- Read, decide and write in one `withLock`. Never expose the protected value as a `get`/`set` property: the class
  still passes the `Sendable` check, but `counter.value += 1` takes the lock twice and loses updates with no
  diagnostic (10 tasks of 10,000 increments each: 23,545 to 39,857 of 100,000 survived). Expose operations instead:
  `increment()`, `insert(_:ifAbsent:)`.
- `Mutex` is noncopyable: store it in a `let` of a class, or pass it as `borrowing` (a plain parameter is rejected
  with "must specify ownership").
- Keep the closure short and free of calls back into code that might take the same lock.
- In a `@MainActor` class, the `let` holding a `Mutex` (which is `Sendable`) needs no `nonisolated` inside its module:
  like any `Sendable` `let` of an actor or global-actor type, `nonisolated` and `@concurrent` functions and
  `Task.detached` closures there reach it with no `await` (SE-0306, SE-0434). Another module sees it as main-actor
  isolated ("main actor-isolated property 'pending' can not be referenced from a nonisolated context"), so when other
  modules use it off the main actor, declare it `nonisolated public let`.

```swift
import Synchronization

@MainActor final class ThumbnailModel {
    var visible: [String] = []
    let pending = Mutex<Set<String>>([])

    nonisolated func decoderDidFinish(_ id: String) {   // called on the decoder's queue
        pending.withLock { _ = $0.remove(id) }
    }
}
```

## Global and static state (SE-0412)

A global or `static` variable must be safe to reach from anywhere. The toolchain's `mutable-global-variable` note
orders the fixes:

1. `let` of a `Sendable` type.
2. Isolate it to a global actor: `@MainActor static let shared = Library()`.
3. `nonisolated(unsafe)`, only when a real external synchronization guards every access; comment what it is.

Cases that surprise:

- `public static let config = Config(…)` where `Config` is a **public, non-`@frozen` struct** fails with "not
  concurrency-safe because non-'Sendable' type": a public type that is not `@frozen` never gets `Sendable` inferred,
  while internal and `@frozen` public ones do (SE-0302: structs and enums whose stored properties are all `Sendable`).
  Fix it by declaring `Config: Sendable`, not by isolating the property.
- The same line compiles in a `MainActor`-default target, because the property becomes `@MainActor`. Any
  `nonisolated` caller then fails with "main actor-isolated static property … can not be referenced from a nonisolated
  context". In a library that is a trap for every consumer.
- A `static let` of a non-`Sendable` type inside a `View` compiles: `View` makes the type, statics included,
  `@MainActor`.
- `UserDefaults` is documented as safe to use from several threads or tasks at once, but the SDK marks its `Sendable`
  conformance unavailable. Read `UserDefaults.standard` where you use it (it compiles in any isolation, `@concurrent`
  code included), and do not wrap it in an actor. A shared suite in a `static let` of a `nonisolated` type fails with
  `MutableGlobalVariable`; this is the "external synchronization" case of step 3:

```swift
nonisolated enum SharedDefaults {
    // UserDefaults is documented as thread-safe; the SDK still marks its Sendable conformance unavailable.
    nonisolated(unsafe) static let group = UserDefaults(suiteName: "group.com.example.app")!
}
```
- Prefer that narrow fix to `extension UserDefaults: @retroactive @unchecked Sendable {}`. The conformance compiles
  with no diagnostic although the SDK marks the type non-`Sendable`, applies in every module that imports yours, and
  compiles just as silently for an SDK type that is not thread-safe (`NSMutableArray`). Write one only for a type
  whose documentation says it is thread-safe, with a comment that quotes it.
- The `ExplicitSendable` warning group lists every public type with no `Sendable` decision; see
  [diagnostics.md](diagnostics.md).

## Moving values between isolation domains (`sending`, `~Sendable`)

- Region-based isolation (SE-0414) lets a non-`Sendable` value cross isolation when the compiler can prove nothing
  else still uses it. `sending` (SE-0430) on a parameter or result states that contract in an API; a function that
  creates and returns a fresh non-`Sendable` value from an actor can return it as `sending`.
- "Sending 'x' risks causing data races" means the value is still reachable from the sender after the send: stop using
  it afterwards, make a copy, or make the type `Sendable`.
- `~Sendable` (SE-0518, Swift 6.4) declares a type deliberately non-`Sendable` and stops inference. Unlike an
  unavailable `Sendable` conformance, subclasses can still add `@unchecked Sendable`. It goes on the type declaration,
  not on an extension.

See also `isolation.md`, `diagnostics.md`, `tasks-and-cancellation.md` and `interface-swiftui` (`@Observable` models).
