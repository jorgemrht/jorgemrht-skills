# Tasks, offloading, cancellation and progress

Read it to move work off an actor, to pick the kind of task, or to make cancellation, cleanup and progress correct.
Declarations quoted are from the `_Concurrency` interface of the version 27.3 SDKs, identical on every Apple platform.

- [Getting work off an actor](#getting-work-off-an-actor-concurrent-swift-62-se-0461): `@concurrent`, what is not
  offloading, `Task { @concurrent in … }`; blocking calls are in [blocking.md](blocking.md)
- [Which task to create](#which-task-to-create): `Task`, immediate and detached tasks, group children
- [Task lifetime and errors](#task-lifetime-and-errors) · [Cancellation](#cancellation): early returns from a group,
  replacing a running task
- [Cleanup that must finish](#cleanup-that-must-finish-swift-64-se-0493-se-0504): async `defer`, shields
- [Progress](#progress-foundation-every-platform-at-27): `Subprogress`, `ProgressManager`

## Getting work off an actor: `@concurrent` (Swift 6.2, SE-0461)

`@concurrent` on an async function means "always run on the global concurrent executor, never on the caller's actor".
It implies `nonisolated`, and it is an error together with any other isolation (a global actor, an `isolated`
parameter, `@isolated(any)`). It means the same whether NonisolatedNonsendingByDefault is on or off, which makes it the
one spelling that is safe to recommend without knowing the setting.

The recipe from Apple's Xcode documentation (*Swift-Concurrency-Updates*):

```swift
nonisolated struct PhotoProcessor {
    @concurrent
    func process(data: Data) async -> ProcessedPhoto? { /* CPU-heavy work */ }
}

// Caller, on the main actor:
processed[item.id] = await PhotoProcessor().process(data: data)
```

1. The function is `@concurrent` and `async`.
2. Callers `await` it. Arguments and results cross isolation, so they must be `Sendable` or passed as `sending`.
3. Put it in a `nonisolated` type when it calls that type's other members synchronously, or when the type is created
   or stored off the main actor. A `@concurrent` member of a main-actor type (through default isolation or
   `@MainActor`) compiles too: it uses its parameters and `Sendable` `let` properties directly and reaches the rest of
   the type only with `await` ("main actor-isolated property 'factor' cannot be accessed from outside of the actor").
4. Calling a `@concurrent` instance method sends `self` off the caller's actor, so its type must be `Sendable`: a
   struct of `Sendable` values (the stateless `PhotoProcessor` above is), or a `final class` with only `let`
   `Sendable` properties. A non-`Sendable` class with `var`s that a main-actor model stores fails with "sending
   'self.filter' risks causing data races". When the type cannot be `Sendable`, make the method `static` and pass
   what it needs as `Sendable` parameters.

```swift
nonisolated struct Sharpen: Sendable {        // Sendable: the @concurrent call sends `self`
    let amount: Double
    @concurrent func apply(to pixels: [UInt8]) async -> [UInt8] { /* CPU-heavy */ pixels }
}

// In the main-actor model:
func sharpen() async { pixels = await Sharpen(amount: amount).apply(to: pixels) }
```

The smallest offload for a main-actor model is a `@concurrent static func` beside the state it fills:

```swift
@Observable final class PhotoModel {                       // @MainActor through default isolation
    private var subjects: [Photo.ID: Subject] = [:]

    func subject(for photo: Photo) async -> Subject {
        if let cached = subjects[photo.id] { return cached }   // on the main actor
        let subject = await Self.extractSubject(from: photo.data)
        subjects[photo.id] = subject
        return subject
    }

    @concurrent private static func extractSubject(from data: Data) async -> Subject { /* CPU-heavy */ }
}
```

What is *not* offloading:

- Plain `async`. With NonisolatedNonsendingByDefault on, a nonisolated async function runs on the caller's actor;
  with it off, it leaves (so `MainActor.assertIsolated` in such a function traps). Code that depends on either is
  fragile; say which you mean with `@concurrent` or by leaving the function plain under the feature.
- `Task { }`. Its closure is `sending @escaping @isolated(any)` and marked `@_inheritActorContext`, so a task created
  on the main actor runs its body on the main actor ([isolation.md](isolation.md) has the rules). Inside, an `await`
  of a `@concurrent` function is what moves work.
- `await Task { @concurrent in … }.value` inside async code. The work does leave the actor, but in an unstructured
  task that the caller's cancellation never reaches: cancelled after 100 ms, it still ran its full second and the
  caller waited for it, while a `@concurrent` call or an `async let` stopped at once.
- A `@concurrent` closure whose body only awaits main-actor methods: those methods run on the main actor anyway.
- `async let` or `group.addTask { await f() }` when `f` is isolated to the main actor. A child runs the function it
  calls where that function is isolated, so in a `MainActor`-default target an unannotated `f` runs on the main
  actor, and two such children run one after the other. `async let x = f()` needs no `await` on the right and gets
  no diagnostic. Make `f` (or its type) `nonisolated`, or `@concurrent`.
- `Task.immediate { @concurrent in … }` and `Task.immediateDetached` (table below): both start on the caller's thread.
- Wrapping synchronous work in `DispatchQueue.global().async` inside async code: it escapes structured concurrency,
  cancellation and priority. Main-actor code inside it is only a warning ([diagnostics.md](diagnostics.md)).

### Starting off the actor from synchronous code

When synchronous main-actor code (a button action, a delegate callback) must start work that leaves the main actor at
once, mark the task's closure `@concurrent`:

```swift
func save() {                                     // main actor
    let snapshots = self.snapshots                // copied here, on the main actor
    let url = fileURL
    saveTask = Task(name: "Write snapshots") { @concurrent in
        try PropertyListEncoder().encode(snapshots).write(to: url, options: .atomic)
    }
}
```

- The closure cannot read the type's main-actor properties ("main actor-isolated property … cannot be accessed from
  outside of the actor"): copy what it needs into `let`s first, and stop using a captured non-`Sendable` value after
  the `Task` line ("sending value of non-Sendable type … risks causing data races").
- Whatever builds those copies still runs on the main actor: a heavy encode written before the `Task` line is not
  offloaded.
- Keep the handle or catch inside the task, or Swift 6.4 warns that its error is lost (`NoUseUnstructuredThrowingTask`).

## Which task to create

| Need | Use | Why |
|---|---|---|
| Several results the caller waits for | `async let`, or `withTaskGroup` / `withThrowingTaskGroup` | Child tasks inherit priority and cancellation and cannot outlive the scope. `addTask` children never inherit the caller's actor: they run in parallel when what they call is `nonisolated` or `@concurrent` (a main-actor callee stays on the main actor), so return each result and apply it in the parent. Call `cancelAll()` before returning early (below). |
| Hundreds or thousands of items | A task group that keeps a fixed number of children running: add the first N, then one more each time `group.next()` returns | Adding them all at once allocates every child up front. `next()` returns results in the order children finish, not the order added: return each with its key or index, built after the `await` ([one write per path](#one-write-per-path-in-release-builds)). |
| Many children whose results you do not collect | `withDiscardingTaskGroup` | Frees each child as it ends. |
| Start async work from synchronous code (a button action, a delegate callback) | `Task { }` | Inherits the actor and task-locals; keep the handle if it may need cancelling. |
| Same, off the caller's actor | `Task { @concurrent in … }` | See "Starting off the actor from synchronous code". |
| Same, and the first part must run before the caller continues | `Task.immediate { }` (SE-0472) | Runs synchronously on the caller's thread up to its first real suspension when the closure inherits the caller's actor, is nonisolated or is `@concurrent`; a closure isolated to another actor is enqueued like `Task { }`. So `Task.immediate { @concurrent in heavyWork() }` called on the main actor runs `heavyWork()` on the main thread. Use sparingly: it holds up the caller. |
| Drop the caller's actor, priority and task-locals on purpose | `Task.detached { }` | Rare. For "background", a `@concurrent` function is the better tool. Not `Task.immediateDetached`: its closure is `@_inheritActorContext(always)` and runs on the caller's actor before and after its first suspension. |

Name long-lived tasks: `Task(name: "Sync inbox") { … }` (SE-0469); the name is readable through `Task.name`, in
Instruments and in LLDB's task commands ([diagnostics.md](diagnostics.md)).

Task groups have immediate variants, `addImmediateTask` and `addImmediateTaskUnlessCancelled`. Unlike `addTask`
children, they inherit the caller's actor (`@_inheritActorContext`) and start on it at once, so a loop of them runs
each child's synchronous start one after another, from any caller: four children that each computed for 0.3 s took
1.2 s with `addImmediateTask` and 0.3 s with `addTask`. Use `addTask` for parallel work; keep immediate children for a
short synchronous start whose order matters.

## Task lifetime and errors

- An unstructured task runs until it finishes, whatever happens to whoever created it. Store the handle when the work
  belongs to an object's lifetime, and cancel it when that lifetime ends. In SwiftUI, the `.task` modifier does this
  for you (`interface-swiftui`).
- `[weak self]` in a `Task` is a lifetime decision, not a safety rule: a task that captures `self` strongly keeps it
  alive until the task ends. Use `weak` when the task may run long after the owner should be gone (loops, streams).
  Write it on the outermost escaping closure that captures `self`: inside a closure that `self` stores and that has
  no capture list for `self`, `Task { [weak self] in … }` leaves `self` held strongly by that closure, and the
  compiler warns (`ImplicitStrongCapture`, [diagnostics.md](diagnostics.md)).
- Swift 6.4 warns when a throwing unstructured task is created and its value is never used, because its error is lost:
  `unstructured throwing task … is not used, which may accidentally ignore errors thrown inside the task`
  (`NoUseUnstructuredThrowingTask`, SE-0520). Handle the error inside the task (`do`/`catch`), or keep the task and
  `try await task.value`. Write `_ = Task { … }` only when dropping the error is the decision.
- `await Result { try await load() }` captures a thrown error as a value (SE-0530, Swift 6.4).
- A throwing `Task` is always `Task<Success, any Error>` in Swift 6.4: the SDK has no typed-throws initializer, so
  `Task<Value, LoadError>` does not compile ("requires the types 'LoadError' and 'any Error' be equivalent"). To keep a
  typed error across a task, catch inside it and return a `Result` whose error type you spell:

```swift
let task = Task { () async -> Result<Int, LoadError> in
    await Result { () async throws(LoadError) -> Int in try await load() }
}
if case .failure(let error) = await task.value { show(error) }   // error is LoadError
```

## Cancellation

Cancellation is a flag that code checks; nothing stops on its own.

- `try Task.checkCancellation()` (synchronous, throws `CancellationError`) at the top of each loop iteration or before
  expensive steps; `Task.isCancelled` where throwing is not wanted.
- `try await Task.sleep(for:)` throws `CancellationError` when the task is cancelled. Most async SDK APIs throw too,
  but with their own error: `URLSession`'s async methods throw `URLError` with code `.cancelled`, whether the task was
  cancelled during the request or before it. Decide with `Task.isCancelled`, which is true in both cases:

```swift
do {
    items = try await client.load()
} catch where Task.isCancelled {
    // cancelled (URLError.cancelled or CancellationError): an outcome, not an error to show
} catch {
    errorMessage = error.localizedDescription
}
```

- `withTaskCancellationHandler(operation:onCancel:)` for work that must react at once (cancelling a network request,
  resuming a continuation). `onCancel` runs concurrently with the operation, so state it shares with the operation
  must be `Sendable`. When the task is already cancelled, `onCancel` runs first, before the operation exists, and the
  operation still runs: check cancellation at the start of the operation ([bridging.md](bridging.md) has the bridge).
  In Swift 6.4 `onCancel` is a `sending` closure, not `@Sendable`: a non-`Sendable` value only the handler uses
  compiles, one shared with the operation is a "sending … risks causing data races" error.
- Cancelling a parent cancels its children: `group.cancelAll()`, or cancelling the task that owns the group or the
  `async let`s. Unstructured and detached tasks are not children; cancel them through their handle. Awaiting one does
  not make it a child: cancelling the task that awaits `task.value` leaves `task` running.
- Treat cancellation as an outcome, not a failure to report to the user.

### One write per path in Release builds

Swift 6.3 and 6.4 (6.4.4 included) miscompile some async code with optimization on: when one path writes part of the result
twice and another only once, the write of the second path can be removed
([swift issue 92698](https://github.com/swiftlang/swift/issues/92698)). The value comes back as zeros, or the program
crashes later. Debug builds, and so most tests, are correct. Seen in the closures of `Task`, `addTask` and in generic
functions:

```swift
group.addTask {                          // wrong in Release: every index can arrive as 0
    do { return (index, try await fetch(source)) } catch { return (index, nil) }
}
Task {                                   // crashes in Release when the list is not empty
    var records = await load()
    if records.isEmpty { records = [.placeholder] }
    return records
}
```

Finish everything that can fail or change first, in a `let`, and build the result in one `return`:

```swift
group.addTask {
    let records: [Record]?
    do { records = try await fetch(source) } catch { records = nil }
    return (index, records)
}
Task {
    let records = await load()
    return records.isEmpty ? [.placeholder] : records
}
```

- Do not judge a piece of code by one run: a `print` or a different type can hide the bug. Change the shape.
- When reviewing, look for it in every `addTask`, `Task` and generic `async` function: a `return` in `do` and another in
  `catch`, or a returned `var` that an `if` or a `catch` changes.
- Treat a missing slot as an error where the results are collected, not as an empty one.
- Test it optimized: `swift test -c release`, or `xcodebuild test -configuration Release ENABLE_TESTABILITY=YES`.
- The fix is in the compiler's main branch, for a release after 6.4.4: check the issue before keeping this rule on a newer
  toolchain.

### Returning early from a group or an `async let`

A task group always waits for every child before it returns, and returning from its body normally cancels nothing.
When the body returns on the first useful result (the first mirror that answers, a race against a timeout, the first
match), call `group.cancelAll()` before `return`; without it the call lasts as long as the slowest child (measured:
1 s instead of 0.01 s). Only a body that throws cancels the remaining children by itself.

```swift
nonisolated func fastest(_ mirrors: [Mirror]) async -> Data? {
    await withTaskGroup(of: Data?.self) { group in
        for mirror in mirrors { group.addTask { try? await fetch(mirror) } }
        while let result = await group.next() {
            if let data = result {
                group.cancelAll()          // otherwise the group waits for every other mirror
                return data
            }
        }
        return nil
    }
}
```

An `async let` that is never awaited is cancelled at scope exit but still awaited, so a child that ignores
cancellation holds the function until it ends (a 1 s loop that never checks kept the function for 1 s; a 1 s
`Task.sleep` ended at once).

### Replacing a running task (search as you type, autosave)

A model that keeps one `Task` and replaces it on every input needs three things, or every keystroke still does the
work:

- Debounce with `do { try await Task.sleep(…) } catch { return }`, never `try?`: a cancelled sleep throws at once and
  `try?` would run the work immediately.
- Check `Task.isCancelled` after the work and before writing results, in case the work ignores cancellation.
- Never clear the stored handle unconditionally in the task's `defer`: the cancelled old task ends after the new one
  was stored and would set the handle to `nil`, so the next `cancel()` misses the running task. Compare a generation
  number first.

```swift
@Observable final class SearchModel {                     // @MainActor through default isolation
    private(set) var results: [String] = []
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var generation = 0
    private let searcher = Searcher()

    func queryChanged(_ query: String) {
        searchTask?.cancel()
        generation += 1
        let mine = generation
        searchTask = Task {
            defer { if generation == mine { searchTask = nil } }      // never clear a newer task's handle
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
            let found = await searcher.search(query)
            guard !Task.isCancelled else { return }                  // the search may ignore cancellation
            results = found
        }
    }
}
```

In a SwiftUI view, `.task(id: query)` cancels and replaces the task and owns its handle; its debounce follows the same
`try`, not `try?`, rule (`interface-swiftui`).

## Cleanup that must finish (Swift 6.4, SE-0493, SE-0504)

Swift 6.4 adds two tools that work together:

- **Async `defer` (SE-0493).** A `defer` in an async context can `await`; it runs at every scope exit and is awaited
  before the function returns.
- **Cancellation shields (SE-0504).** `withTaskCancellationShield { … }` (sync and async forms, `anyAppleOS 27.0`)
  makes the code inside observe the task as not cancelled, and stops cancellation from reaching child tasks created
  inside. It does not un-cancel the task: after the block, `Task.isCancelled` is true again.

```swift
func upload(_ file: LocalFile) async throws {
    let session = try await server.openSession()
    defer {
        await withTaskCancellationShield {
            await session.close() // runs to completion even if upload was cancelled
        }
    }
    try await session.send(file)
}
```

Keep shielded work short and bounded: a shield removes the user's way to stop it.

### Work that must finish although its caller is cancelled

For work the caller may cancel but that must still run to the end, such as a refresh that SwiftUI's `.refreshable`
cancels when the refresh changes state its view reads, wrap the work in the shield:

```swift
func refresh() async {                 // called from .refreshable
    await withTaskCancellationShield {
        await reload()                 // the request completes and the new state is written inside
    }
}
```

- Inside, `Task.isCancelled` reads `false` and cancellation handlers do not fire, so `Task.sleep` and a `URLSession`
  request run to completion (measured: a request cancelled after 100 ms still returned its response).
- The work stays in the calling task, with its priority and task-locals, and the caller waits until it ends, so
  anything that waits on the call (a refresh indicator) stays until then.
- After the shield `Task.isCancelled` is true again and the next cancellable `await` throws: write the results inside
  the shield.
- Do not use `await Task { … }.value` for this. It also runs to the end, but only because the inner task is
  unstructured and ignores the caller, which hides the intent; before 6.4 it was the workaround, and the shield
  replaces it.

### Where the shield goes for child tasks

Here the parent is cancelled before the group runs:

- A task group created inside the shield: its children see `Task.isCancelled == false`.
- A group created outside and only `group.addTask { … }` wrapped in the shield: the child sees `true`. Wrapping the
  call that adds a child does not protect it; create the group or `async let` inside the shield, or shield the
  work inside the child's own body.
- Inside a shield the static `Task.isCancelled` reads `false`, while the task's handle (`task.isCancelled`) still
  reads `true`: the handle reports the real state. `Task.hasActiveCancellationShield` tells you whether the
  current code runs shielded, for debugging.

## Progress (Foundation, every platform at 27)

When an async function reports progress, give it a last parameter `progress: consuming Subprogress? = nil`, not a
`ProgressManager`, a `Progress` or a closure: the caller decides how much of its own total the call is worth. Apple's
`DocumentReader` and `DocumentWriter` take the same parameter.

- Inside, call `start(totalCount:)` once; it returns a `ProgressManager`, on which you call `complete(count:)` as the
  work advances.
- The caller owns a `ProgressManager(totalCount:)` and passes `subprogress(assigningCount:)` to each sub-operation.
  `ProgressManager` is a `Sendable`, `Observable` class; hand its `reporter` (a read-only `ProgressReporter`) to the
  UI, for example `ProgressView(value: reporter.fractionCompleted)`.
- A `Subprogress` is noncopyable: starting it twice does not compile ("consumed more than once"), and one made before
  `group.addTask` cannot be used inside the child's escaping closure. Make each child's `Subprogress` inside the
  child, from the parent's `ProgressManager`.
- Code that still has a `Progress` parent bridges with `Progress.subprogress(assigningCount:)`.

```swift
nonisolated struct Exporter {
    @concurrent
    func exportAll(_ batches: [[Item]], progress: consuming Subprogress? = nil) async throws {
        let overall = progress?.start(totalCount: batches.count)
        try await withThrowingTaskGroup { group in
            for batch in batches {
                group.addTask {
                    try await self.export(batch, progress: overall?.subprogress(assigningCount: 1))
                }
            }
            try await group.waitForAll()
        }
    }

    @concurrent
    func export(_ items: [Item], progress: consuming Subprogress? = nil) async throws {
        let manager = progress?.start(totalCount: items.count)
        for item in items {
            try Task.checkCancellation()
            try write(item)
            manager?.complete(count: 1)
        }
    }
}
```

**Progress is not the outcome.** A `Subprogress` dropped without `start` counts its share as complete, and so does a
started child whose work threw or was cancelled: measured on 27, the parent then read `fractionCompleted == 1.0` and
`isFinished == true` with almost nothing done. Take success, failure and cancellation from the call or the task
(`try await`, `await task.result`), and use progress only as a fill level.

See also `blocking.md`, `shared-state.md`, `bridging.md`, `swift-6-4.md` and `interface-swiftui` (the `.task` modifier).
