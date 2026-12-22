# Bridging callbacks, delegates and streams

Read it when wrapping callback or delegate APIs, observing notifications, or when a clean build crashes on an actor
assertion.

- [The SDK's own async APIs](#the-sdks-own-async-apis): `NetworkConnection`, `NetworkListener`
- [One callback, one result](#one-callback-one-result-continuations): `Continuation`, `CheckedContinuation`,
  cancellation of a bridge
- [Many values over time](#many-values-over-time-asyncstream-and-observations): `AsyncStream`, `Observations`,
  observation tracking
- [Delegates and callbacks off the main thread](#delegates-and-callbacks-the-sdk-calls-off-the-main-thread-se-0423)
- [Notifications](#notifications-typed-messages-instead-of-userinfo): typed messages, when observing starts
- [`@preconcurrency import`](#modules-without-concurrency-annotations-preconcurrency-import)

## The SDK's own async APIs

Most callback APIs in the SDKs have async counterparts, generated from Objective-C completion handlers or written in
Swift. Search the SDK interface or Apple's documentation for the async form before writing a bridge: it already handles
cancellation and isolation.

For TCP, TLS, QUIC or UDP, use the Network framework's `NetworkConnection`, `NetworkListener` and `NetworkBrowser`
(every platform since the 26 SDKs) instead of wrapping `NWConnection` callbacks:

- `send` and `receive` are `async throws`, and start the connection and wait until it is ready themselves.
- Their handlers (`run`, `onStateUpdate`) are `@_inheritActorContext @isolated(any) @Sendable`: they run on the actor
  of the code that installs them. A listener started from main-actor code runs every connection's loop on the main
  actor, so start it from a `@concurrent` function and hop only to publish results.
- A connection lives as long as something holds it, not as long as the task that opened it. Cancelling a task that waits
  in `receive` cancels the whole connection: later sends throw, so open a new one (iOS 27.3 simulator).
- A byte stream keeps no message boundaries: read with `receive(exactly:)` or `receive(atLeast:atMost:)`, or put a
  `TLV` or `Coder` framer in the protocol stack so that `messages` yields whole messages.

```swift
nonisolated struct GameServer {
    @concurrent
    func serve(updating board: Board) async throws {        // Board is a main-actor model
        try await NetworkListener {
            Coder(GameMessage.self, using: .json) { TLS() }
        }.run { connection in                               // off the main actor
            for try await (message, _) in connection.messages {
                await board.apply(message)                  // hop only to publish
            }
        }
    }
}
```

## One callback, one result: continuations

**`Continuation` (SE-0528, Swift 6.4).** A noncopyable continuation: resuming it twice is a compile error
(`'c' consumed more than once`; a build or `-emit-sil` reports it, `-typecheck` does not), and dropping it without
resuming compiles and traps at runtime with "Continuation was deinitialized without being resumed" (SE-0528 documents
it). No allocation, no atomics on the fast path. `Continuation` and `withContinuation` are
`@available(anyAppleOS 27.0, *)` in every 27.2 SDK (iOS, macOS, watchOS, tvOS, visionOS), so Mac Catalyst and every
platform at 27 have them.

- `of:` names the success type; `throwing:` the error type (`Never` when omitted, so no `try`; typed throws work).
- `resume` consumes the continuation, and a captured noncopyable value cannot be consumed inside a closure: capturing
  it in a completion handler fails with "noncopyable 'continuation' cannot be consumed when captured by an escaping
  closure or borrowed by a non-Escapable type" (SE-0528 says the same).

It fits when the continuation waits in storage until a later call resumes it, the delegate shape. Move it in and out
of an `Optional` with `take()`:

```swift
import Synchronization

final class Scanner: Sendable {
    private let pending = Mutex<Continuation<String, Never>?>(nil)

    func scan() async -> String {
        await withContinuation(of: String.self) { continuation in
            var incoming = Optional(continuation)
            pending.withLock { $0 = incoming.take() }
            // start the scan here
        }
    }

    func scannerDidFinish(code: String) {          // delegate callback, any thread
        pending.withLock { $0.take() }?.resume(returning: code)
    }
}
```

An actor works the same way: `func store(_ c: consuming Continuation<…>) { waiting = consume c }` and
`waiting.take()?.resume(…)`.

**For a completion handler** (one closure, or `onSuccess` plus `onFailure`), convert the continuation and capture the
copyable one, or start from `withCheckedThrowingContinuation`:

```swift
func loadThumbnail(for id: Asset.ID) async throws -> Image {
    try await withContinuation(of: Image.self, throwing: (any Error).self) { continuation in
        let checked = CheckedContinuation(continuation)
        thumbnailer.load(id) { result in checked.resume(with: result) }
    }
}
```

`CheckedContinuation` traps on a double resume and logs a missed one. `UnsafeContinuation` has no checks; keep it for
hot paths where profiling shows the checks cost too much.

Whatever the type, every path resumes exactly once, including error and cancellation paths. If the operation can be
cancelled, wrap the bridge in `withTaskCancellationHandler` and cancel the underlying operation in `onCancel`, so that
its callback resumes the continuation with `CancellationError`. That alone misses a task that is already cancelled,
the usual case for `let task = Task { try await download(url) }; task.cancel()`: `onCancel` then runs first, before
the operation has started anything to cancel, and the operation always runs, so the legacy work completes and the call
returns a value (500 of 500 runs). Check `Task.isCancelled` before starting the work, and again after storing the
handle, cancelling it yourself if cancellation arrived in between; `onCancel` covers everything later. The legacy
`cancel()` must tolerate a second call, since both sides may reach it.

```swift
import Synchronization

func download(_ url: URL) async throws -> Data {
    let handle = Mutex<LegacyDownload?>(nil)                  // LegacyDownload: Sendable
    return try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { continuation in
            guard !Task.isCancelled else { continuation.resume(throwing: CancellationError()); return }
            let download = LegacyDownloader.start(url) { continuation.resume(with: $0) }
            handle.withLock { $0 = download }
            if Task.isCancelled { download.cancel() }       // cancelled before onCancel could see the handle
        }
    } onCancel: {
        handle.withLock { $0 }?.cancel()                    // cancel outside the lock
    }
}
```

Never resume a continuation, or cancel a task, while holding a lock that `onCancel` also takes: the handler can run
while the runtime holds task locks that resuming needs, and the two deadlock ("Cancellation handlers and locks" in
<https://developer.apple.com/documentation/swift/withtaskcancellationhandler(operation:oncancel:isolation:)>). Above, the lock only guards the handle, and `cancel()` runs after
`withLock` returns.

## Many values over time: `AsyncStream` and `Observations`

For a delegate or callback that fires many times, build a stream with `AsyncStream.makeStream(of:bufferingPolicy:)`
(SE-0388), which hands back the stream and its continuation together:

```swift
func locationUpdates() -> AsyncStream<Location> {
    let (stream, continuation) = AsyncStream.makeStream(of: Location.self, bufferingPolicy: .bufferingNewest(1))
    let token = provider.startUpdates { location in continuation.yield(location) }
    continuation.onTermination = { _ in token.cancel() }   // the consumer stopped or was cancelled
    return stream
}
```

- Choose the buffering policy on purpose: `.bufferingNewest(1)` for "latest value" streams, `.unbounded` only when
  every value matters and the producer is bounded.
- Call `continuation.finish()` when the source ends, and stop the source in `onTermination`, which runs when the
  consumer's task is cancelled or the stream finishes.
- Give each consumer its own stream; do not share one stream between unrelated observers.
- Consume with `for await value in stream` inside a task you can cancel (a SwiftUI `.task` does it for you).
- A background producer (a sensor, a socket, a download) that feeds a main-actor model must not hop once per sample
  (`Task { @MainActor in … }` or `await model.update(x)` in its loop): each hop is queued work on the thread that draws
  the UI. Feed a `.bufferingNewest(1)` stream and let one main-actor task consume it: the main actor has at most one
  value waiting, and the last one always arrives (10,000 yields reached the model as 119 to 163 updates, ending on the
  last value). Send arrays instead when every sample must reach the model.

```swift
let (stream, continuation) = AsyncStream.makeStream(of: Reading.self, bufferingPolicy: .bufferingNewest(1))
let producer = Task { await sensor.run(into: continuation) }   // yields thousands of readings
for await reading in stream { model.latest = reading }         // main actor: a few hundred updates
```

To follow the state of `@Observable` models as an async sequence, use `Observations { … }` (SE-0475, `anyAppleOS
26.0`) instead of a hand-written stream. It delivers states, not every change:

- The first value is the current state.
- The writes made until the writer's next suspension arrive as one value (two writes in a row give one value; a loop
  of a hundred writes gives only the last).
- Values the consumer had no chance to see are dropped.
- The closure inherits the actor it is created on, so main-actor code can read main-actor models in it; its result
  must be `Sendable`.
- To end the sequence from inside, build it with `Observations.untilFinished { … }` and return `.finish`.

When every change matters (an event log, a counter of events), yield each one into an `AsyncStream` with `.unbounded`
instead.

To react to changes without a sequence, SE-0506 (`anyAppleOS 27.0`, Observation module) adds:

- `withContinuousObservation(options:apply:)`: runs `apply` now and again after each change of what it read. It
  returns a `~Copyable` `ObservationTracking.Token`; observation lasts while you keep the token (store it, for
  example in an optional property) and ends when it is dropped or you call `cancel()` on it. The closure is
  `@isolated(any) @Sendable` and inherits the caller's actor, so called from a `@MainActor` type it runs there.
  It receives a borrowed `Event` with `kind`, `matches(\.property)` and `cancel()`.
- `withObservationTracking(options:_:onChange:)`: the one-shot form, with the same options.

Prefer `Observations` when a loop over values fits; use these when the work is a side effect per change.

## Delegates and callbacks the SDK calls off the main thread (SE-0423)

In Swift 6 mode the compiler inserts runtime checks where a synchronous, actor-isolated function can be called by code
that was not checked, such as Objective-C or `@preconcurrency` modules (SE-0423, DynamicActorIsolation). A clean build
can therefore still crash on an actor assertion when:

- a `@MainActor` type (including any type in a `MainActor`-default target) implements a delegate method that the SDK
  calls on a background queue;
- a closure written in `@MainActor` code inherits the main actor, and the SDK calls it on another queue.

The crash stops in `_dispatch_assert_queue_fail` or `swift_task_isCurrentExecutor…`; the frame just below is the
method or closure entered off the main actor. The check sits at the closure's first line, before your code, so
wrapping the body in `Task { @MainActor in … }` or `DispatchQueue.main.async` inside that closure is too late. It
happens with any non-`@Sendable` closure written in main-actor code that the SDK or Combine calls on another thread,
such as a `sink` on a publisher that emits off the main thread; a `UIColor { traits in … }` provider carries the same
check.

Fixes, in order:

1. Use the API's async form or an `AsyncStream` (the continuation and stream sections above); for notifications, a
   typed message (next section).
2. Mark the delegate method `nonisolated`, copy what you need into `Sendable` values, and hop explicitly:
   `Task { @MainActor in self.apply(update) }`. The hop is asynchronous, so ordering against other main-actor work is
   not guaranteed.
3. Mark the closure `@Sendable` (`{ @Sendable in … }`) so it does not inherit the main actor, and hop the same way.
   In a Combine pipeline you keep, put `.receive(on: DispatchQueue.main)` before the main-actor `sink` instead.
4. Only when the API documents delivery on the main thread: `MainActor.assumeIsolated { … }` in a `nonisolated`
   method. It traps if the documentation is wrong, which is better than a silent race.

Do not switch the checks off (`-disable-dynamic-actor-isolation`). `DispatchQueue.main.sync` from a background
callback is never the fix: called from the main thread it deadlocks.

When the state belongs to an actor rather than the UI, and the API calls back on a queue you pass it
(`NWPathMonitor.start(queue:)`, `setSampleBufferDelegate(_:queue:)`), give the actor that queue as its executor. The
callback then already runs on the actor, so `assumeIsolated` updates its state synchronously and in delivery order, with
no `Task` hop. `assumeIsolated` traps if the queue is ever a different one, so use it only where you pass the queue
yourself:

```swift
actor ConnectivityMonitor {
    private let queue = DispatchSerialQueue(label: "connectivity")
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let monitor = NWPathMonitor()
    private(set) var isOnline = false

    func start() {
        monitor.pathUpdateHandler = { [weak self] path in          // called on `queue`
            self?.assumeIsolated { $0.isOnline = path.status == .satisfied }
        }
        monitor.start(queue: queue)
    }
    deinit { monitor.cancel() }
}
```

## Notifications: typed messages instead of `userInfo`

The block of `addObserver(forName:object:queue:using:)` is `@Sendable`, so touching main-actor state in it draws
"main actor-isolated property … can not be mutated from a Sendable closure", even with `queue: .main`. Foundation's
typed messages (every platform since the 26 SDKs) carry the payload as stored properties and put the isolation in the
type:

- `NotificationCenter.MainActorMessage`: `post(_:subject:)` is `@MainActor` and delivers synchronously, and the
  observer closure is `@MainActor`, so it updates UI state with no hop and no `assumeIsolated`.
- `NotificationCenter.AsyncMessage` (refines `Sendable`): post from any isolation; delivery is asynchronous and the
  observer is a `@Sendable (Message) async` closure. `messages(of:for:)` returns the same messages as an
  `AsyncSequence` to consume in a task; it observes only once the loop starts (below).
- Keep the `ObservationToken` that `addObserver(of:for:using:)` returns: observation ends when the token goes away or
  when you pass it to `removeObserver(_:)`.
- While other code still posts or observes by name, give the message `static var name` and implement
  `makeMessage(_:)` (builds the message from a posted `Notification`'s `userInfo`) and `makeNotification(_:)` (fills
  `userInfo` for observers registered by name); then each side reaches the other.
- The SDKs declare messages for many of their own notifications, such as UIKit's `UIApplication.DidBecomeActiveMessage`
  (`addObserver(of: UIApplication.shared, for: .didBecomeActive)`): look for one before observing by name. Check which
  kind each is, because it decides the observer: for a new calendar day, UIKit's `.significantTimeChange` is a
  `MainActorMessage` (call main-actor code directly), while Foundation's `.calendarDayChanged` on `Calendar.self` is an
  `AsyncMessage` (its closure is `async`, so `await` main-actor code).

```swift
tokens.append(center.addObserver(of: UIApplication.shared, for: .significantTimeChange) { [weak self] _ in
    self?.refresh()                    // MainActorMessage: runs on the main actor
})
tokens.append(center.addObserver(of: Calendar.self, for: .calendarDayChanged) { [weak self] _ in
    await self?.refresh()              // AsyncMessage: a @Sendable async closure
})
```

```swift
import Foundation
import Observation

final class Library {}

struct LibraryDidImport: NotificationCenter.MainActorMessage {
    typealias Subject = Library
    var count: Int
}

extension NotificationCenter.MessageIdentifier
where Self == NotificationCenter.BaseMessageIdentifier<LibraryDidImport> {
    static var didImport: Self { .init() }
}

@MainActor @Observable final class ShelfModel {
    var imported = 0
    private var token: NotificationCenter.ObservationToken?

    func observe(_ library: Library) {
        token = NotificationCenter.default.addObserver(of: library, for: .didImport) { [weak self] message in
            self?.imported += message.count                 // @MainActor closure
        }
    }
}

// From main-actor code: NotificationCenter.default.post(LibraryDidImport(count: 3), subject: library)
```

**When observing starts.** A post made before an API is observing is lost with no error, which matters when something
may post right after observation starts (a model's `start()`, a launch step, a test):

| API | Observing from | Posts it holds before the loop reads them |
|---|---|---|
| `addObserver(of:for:using:)`, `addObserver(forName:object:queue:using:)` | the moment the call returns | — (the closure gets each one) |
| `notifications(named:object:)` | the moment it is called, before anyone iterates | only the most recent few; older ones are dropped (20 posts before iterating: the last 7 arrived) |
| `messages(of:for:bufferSize:)` | only once its iterator exists, when a `for await` loop starts; creating the sequence is not enough | at most `bufferSize` (default 10) while the consumer is busy, dropping the oldest; raise it when a burst must arrive whole |

So `listener = Task { for await m in center.messages(of:for:) { … } }` is not observing when the function that
creates it returns, and a post on the next line is lost every time (0 of 200 runs). Start the loop with
`Task.immediate`: called from the caller's actor, it runs up to its first suspension, after the iterator exists,
before the caller continues (200 of 200). When no loop is needed, `addObserver(of:for:using:)` is attached on return.

**A cancelled `messages(of:for:)` loop can hang.** Cancellation ends it only once it is settled waiting for a message. If the
task was cancelled before the loop, right after `Task.immediate` started it, or while its body ran, the task never ends
(macOS 27.2, iOS 27.3). `if Task.isCancelled { break }` at the end of the body covers the last
case only. When something awaits the task, or it must release what it holds, feed a stream from an observer, which ended
in every run and also observes from the first line:

```swift
listener = Task.immediate { [weak self] in
    let (messages, continuation) = AsyncStream.makeStream(of: ImportFinished.self)
    let token = center.addObserver(of: library, for: ImportFinished.self) { continuation.yield($0) }
    defer { center.removeObserver(token) }
    for await message in messages { self?.imported += message.count }
}
```

When nothing awaits the task, the short form is enough:

```swift
@Observable final class ImportBadge {                    // @MainActor through the target's default isolation
    private(set) var imported = 0
    @ObservationIgnored private var listener: Task<Void, Never>?

    func start(center: NotificationCenter, library: Library) {
        listener = Task.immediate { [weak self] in       // observing before start() returns
            for await message in center.messages(of: library, for: .importFinished) {
                self?.imported += message.count          // ImportFinished: an AsyncMessage
                if Task.isCancelled { break }            // a stop() while the body runs
            }
        }
    }
    func stop() { listener?.cancel() }
}
```

## Modules without concurrency annotations: `@preconcurrency import`

`@preconcurrency import Module` downgrades `Sendable` errors about types from that module to warnings, for modules
that have not adopted concurrency annotations. The compiler suggests it when it applies (`AddPreconcurrencyImport`) and
warns when it no longer changes anything (`PreconcurrencyImport`); remove it then. Apple's SDK modules are largely
annotated already: for an SDK type, try the patterns in the delegates section above before reaching for `@preconcurrency import`.

See also `tasks-and-cancellation.md`, `isolation.md`, `swift-6-4.md` and `interface-swiftui` (consuming streams in `.task`).
