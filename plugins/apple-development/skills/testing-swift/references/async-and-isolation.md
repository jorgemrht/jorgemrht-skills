# Parallelism, isolation and async code

Read when tests share state, need `@MainActor`, run slowly, serially, flakily or forever, or test async code,
callbacks, state set before the first `await`, events and their order, notifications, clocks or cancellation.

## Tests run in parallel, in one process

Swift Testing runs test functions and parameterized cases concurrently with task groups, in the same process,
with the width chosen by the Swift runtime. Any state reachable from two tests (statics, singletons,
`UserDefaults.standard`, a shared file, the keychain, a shared in-memory cache) can race. Order is not
guaranteed either; a test that only passes after another ran is broken.

Source: Apple, [Running tests serially or in
parallel](https://developer.apple.com/documentation/testing/parallelization).

## Fresh state per test

| Shared thing | Fresh per test |
|---|---|
| Fixture | A `struct` suite: its `init` runs before each test, so stored properties are a fresh fixture every time. Use a `final class` or `actor` only when you need `deinit` for cleanup |
| Defaults | `UserDefaults(suiteName: "test-\(UUID())")`, and `removePersistentDomain(forName:)` in cleanup |
| Notification center | A `NotificationCenter()` made in the test and injected: `.default` is one object for every test in the process, and the system posts there too |
| Files | A directory per test under `FileManager.default.temporaryDirectory`, named with a UUID, removed in `deinit` or at the end of the test |
| Clocks, dates, random numbers, locale, time zone | Pass them in. A test that reads `Date.now` or `Locale.current` passes today on this machine |
| Environment variables, current directory | Pass in what the code reads: the values, a directory URL instead of relative paths. `setenv` and `FileManager.changeCurrentDirectoryPath` change them for the whole process, so a test running beside it can read the other test's value |
| Singletons | Inject the dependency, or scope a task-local with a trait ([traits.md](traits.md)) |
| Ports | Start a server the test needs on port 0 (`NWEndpoint.Port.any`) and connect to the `port` its listener reports once it is ready. A fixed port collides with tests running beside it: the second listener fails with "Address already in use" |
| A resource you truly cannot duplicate | `.serialized` on one parent suite with every suite that uses the resource nested inside it ([traits.md](traits.md)); it only orders tests inside its own suite, so on sibling suites it lets them overlap |

## Actor isolation of tests

- Test functions run on an arbitrary task, not on the main actor. Synchronous tests run in parallel only
  because of that.
- Put `@MainActor` on the test, or the suite, that touches main-actor code: `@Observable` view models
  isolated to the main actor, UIKit and AppKit objects, XCUIAutomation types. Leave it off everything else.
- `@MainActor` runs synchronous tests one at a time, not async ones: those interleave at every `await`. Two
  async tests of a `@MainActor` suite that log around a 300 ms sleep logged `a start, b start, a end, b end` and
  took 0.3 s together. State they share across a suspension still needs fresh state per test, or `.serialized`.
- **What counts as main-actor code depends on the module under test.** In an app target whose default isolation
  is `MainActor` (Xcode 26 and 27 app templates), every unannotated type is main-actor code, a value-type
  formatter included. With the code under test defaulting to `MainActor` and the tests in the Swift 6 mode:

  | Test written as | Compiles |
  |---|---|
  | plain synchronous `@Test` that calls the type | no: "call to main actor-isolated initializer … in a synchronous nonisolated context" |
  | a suite `struct` with `let formatter = PriceFormatter(…)` | no: "main actor-isolated default value in a nonisolated context" |
  | `async` test that `await`s the calls | yes |
  | `@MainActor` suite or test | yes |
  | plain test, with the type marked `nonisolated` | yes, and it stays parallel |

  In the Swift 5 language mode, which the Xcode 27 templates still write for app and test targets, the first two
  compile with no diagnostic under the default minimal checking and only warn under complete checking. Asked
  only for tests, choose the `@MainActor` suite and propose `nonisolated` for pure types in the reply; change the
  type yourself only when production code is part of the task.
- Never make the test target default to the main actor: no `.defaultIsolation(MainActor.self)` in the test
  target's `swiftSettings`, no Default Actor Isolation = MainActor (`SWIFT_DEFAULT_ACTOR_ISOLATION`) on an Xcode
  test target, even when the app target uses it. Every test then becomes `@MainActor` and synchronous tests
  queue on the main thread, one at a time, as in a `@MainActor` suite: four tests that each block 0.5 s take
  about 2 s instead of 0.5 s. Xcode's Unit Testing Bundle template does not set it.
- In a test target that already defaults to the main actor, where a test runs depends on how it is declared:

  | Test declared as | Runs |
  |---|---|
  | plain synchronous `@Test`, in a suite or at file scope | on the main thread |
  | synchronous `@Test nonisolated func`, outside a `nonisolated` suite type | on the main thread: `nonisolated` on the function alone does not move it |
  | any test in a `nonisolated struct` suite, synchronous or `async`, unless marked `@MainActor` | off the main thread |
  | `@Test @concurrent func … async` | off the main thread |
  | `@Test nonisolated func … async` | off the main thread; with `NonisolatedNonsendingByDefault` on (Approachable Concurrency) it runs on the caller's actor, the main thread |

  So to take synchronous tests off the main actor, mark the suite type `nonisolated`, not each test function. Its
  tests then reach main-actor code only with `await`; keep the tests that touch it in a `@MainActor` suite.
- An `async` test that awaits an actor's method is fine from a nonisolated test: `#expect(await counter.value
  == 3)`.

Source: Apple, [Migrating a test from XCTest](https://developer.apple.com/documentation/testing/migratingfromxctest).

## Slow or serial test runs

When a suite of fast unit tests takes seconds, or tests clearly run one at a time, look for these causes in
order:

1. Default main-actor isolation on the test target (above). Every synchronous test then runs on the main thread,
   one after another: ten tests that each spin the CPU for 0.5 s take about 5 s instead of 0.5 s. Remove it, or
   mark the suite types `nonisolated`.
2. `@MainActor` on suites that do not need it, and `.serialized` on suites.
3. `Task.sleep`, real network calls and real timers inside tests.
4. Parallelism disabled globally (`swift test --no-parallel`, or parallel testing turned off in the Xcode test
   plan or scheme).

If none of these explains it, the time is in the code under test: profile it with Apple's `xctrace` skill rather
than guessing.

## Async code

- Mark the test `async` and `await` the API: `#expect(await store.count() == 2)`.
- Callback APIs: wrap them once in `withCheckedContinuation` / `withCheckedThrowingContinuation` and await. When
  the callback may never fire, which is often what the test is looking for, collect it through an `AsyncStream`
  instead, so that a time limit can end the test ("Time, delays and cancellation" below).
- Check after the work, in the test's own task. An `#expect` inside a `Task { }` the test does not await, or inside
  a completion handler, runs after the test function has returned, and the test is already reported as passed.
  The failure then lands on that green test, on whichever test triggers the callback (a closure left on a shared
  object), or on «unknown»; if the run has ended by then, the check never runs and the run exits 0. Under xcodebuild it
  is lost even while the run goes on: the console prints it, but the result bundle says the test passed and the exit code
  is 0 (Xcode 27.3); `swift test` exits 1.

```swift
@Test func `Loads the profile name`() async {
    let loader = ProfileLoader()
    // Not loader.load { #expect($0.name == "Ana") }: the test returns, and passes, before the callback runs.
    let profile = await withCheckedContinuation { continuation in
        loader.load { continuation.resume(returning: $0) }
    }
    #expect(profile.name == "Ana")
}
```

- `AsyncSequence`: take what you need and compare, for example
  `let first = await model.updates.prefix(3).reduce(into: []) { $0.append($1) }`; then check `first` against a
  literal array.
- `WebPage.load(…)` returns before the page has loaded, and nothing warns when its sequence is dropped (it is
  `@discardableResult`). Iterate the sequence to its end before `callJavaScript` or reading the page:
  `for try await _ in page.load(html: html) {}` ends after `.finished` and throws if the navigation fails. Give a
  test page a configuration with `websiteDataStore = .nonPersistent()`, so tests share no cookies or storage.
  `WebPage` does not exist on watchOS or tvOS.
- Code that starts its own `Task` internally is hard to await. Prefer an API that returns the `Task` or is
  `async` itself; the test then does `await task.value`.
- To check state an async method sets before its first suspension (`isLoading`, a placeholder, a disabled
  button), start the call with `Task.immediate` from a test on the same actor as the code, check the state, then
  let the dependency answer and `await task.value`. The immediate task runs the method synchronously up to its
  first real suspension, so the check is deterministic; with `Task { }` the body has not started yet when the
  check runs, and it fails every time. Hold the dependency with a stream or continuation the test controls, never
  a sleep: with a fake that answers at once, even through a `@concurrent` function, the immediate task can run
  the whole call before the next line, and the check sees `isLoading` already back at `false`.

```swift
@MainActor   // Loader is main-actor code (app target defaulting to MainActor)
struct LoaderTests {
    @Test func `Shows loading while the request runs`() async throws {
        let (results, gate) = AsyncStream.makeStream(of: Int.self)
        let loader = Loader(fetch: {
            for await value in results { return value }
            throw CancellationError()
        })
        let task = Task.immediate { try await loader.load() }
        #expect(loader.isLoading)   // set before load() first suspends
        gate.yield(3)
        #expect(try await task.value == 3)
        #expect(loader.isLoading == false)
    }
}
```

- Never `await Task.yield()`, once or in a loop, so that a task you started gets somewhere before you check. It
  only offers the executor a turn and may resume the same task at once (Apple,
  [`yield()`](https://developer.apple.com/documentation/swift/task/yield())), so it says nothing about how far
  another task got. It is dangerous because it usually works: a main-actor `Task` that awaits an actor had
  finished after one yield in 997 to 1,000 runs of 1,000, and in about 975 with the thread pool busy. To know a
  task started, start it with `Task.immediate`; to know it finished, await it, its stream element or its
  notification.

Sources: Apple, [Testing asynchronous
code](https://developer.apple.com/documentation/testing/testing-asynchronous-code) and
[`Task.immediate`](https://developer.apple.com/documentation/swift/task/immediate(name:priority:executorpreference:operation:)-9bghc)
(the task starts on the caller's context and runs there until it suspends).

## `confirmation`

Use it when the thing to check is that an event happened (a delegate call, a notification, a handler), not a
returned value.

```swift
@Test func `Saving posts one change notification`() async {
    let store = Store()
    await confirmation { changed in
        store.onChange = { changed() }
        await store.save(Item(name: "Milk"))
    }
}
```

- The count is checked when the closure returns. The work that triggers the event has to finish inside it:
  await it, or await the `Task` the API returns. Work started but not awaited fails with "Confirmation was
  confirmed 0 times, but expected to be confirmed 1 time".
- `expectedCount: 3` checks an exact number; a range with a lower bound (`1...`, `1...5`, `0..<100`) a span
  (ST-0005, ranged confirmations). Ranges without a lower bound (`...5`, `..<5`, `...`) are unavailable and do not
  compile.
- `expectedCount: 0` checks only that the event did not happen before the closure returned, as Apple's
  [`confirmation`](https://developer.apple.com/documentation/testing/confirmation(_:expectedcount:isolation:sourcelocation:_:)-5mqz2)
  page says ("never occur when `body` is invoked"). A confirm after that is ignored with no issue, even while the
  test is still running: an event fired 50 ms after the closure returned passed a `0` test and failed a `1`. So
  await inside the closure every path that could fire, and keep a twin test on the same hook that expects one
  event: without it, a hook that never fires passes the zero test. Code that fires from a `Task` of its own
  cannot be checked for "never" this way, whatever the test waits afterwards; make it return the `Task` or be
  `async` (above).

```swift
// Twin of `Saving posts one change notification` above, which shows the hook fires at all.
@Test func `Saving the same item again posts no change`() async {
    let store = Store()
    await store.save(Item(name: "Milk"))
    await confirmation(expectedCount: 0) { changed in
        store.onChange = { changed() }
        await store.save(Item(name: "Milk"))   // all work that could post ends before the closure returns
    }
}
```

- There is no timeout parameter. A test that might hang gets `.timeLimit(.minutes(1))` and a wait that ends when
  the test is cancelled ("Time, delays and cancellation" below).
- It counts events but cannot check their order. When the order matters (start, progress, finish), have each
  callback `yield` into a stream made with `AsyncStream.makeStream`, `finish()` it once the operation returns,
  collect it with `reduce(into:)` and compare with a literal array. The continuation is `Sendable`, so
  `@Sendable` callbacks can capture it and the suite stays nonisolated. Without `finish()` the collection never
  ends.

```swift
@Test func `Reports start, progress and finish in order`() async {
    let (events, record) = AsyncStream.makeStream(of: String.self)
    let uploader = Uploader(
        onStart: { record.yield("start") },
        onProgress: { record.yield("progress \($0)") },
        onFinish: { record.yield("finish") }
    )
    await uploader.upload()
    record.finish()
    let received = await events.reduce(into: [String]()) { $0.append($1) }
    #expect(received == ["start", "progress 50", "progress 100", "finish"])
}
```

## Notifications

- Observe before the action. `messages(of:for:)` starts observing when its iterator is made, not when the sequence
  is: make the iterator, act, then await `next(isolation: #isolation)` (plain `next()` warns about an isolated
  conformance here). The message waits in the iterator's buffer, and `next` returns `nil` if the test
  is cancelled while it waits; if it was cancelled before, `next` never returns (`concurrency-swift`, `bridging.md`).
  A listener `Task { for await … }` started just before the action has usually not made its iterator yet and
  misses the post (it caught 20 of 100 here), and a sequence made before the action but iterated after it gets
  nothing.
- Give each test its own `NotificationCenter()`, injected into the code under test: `.default` is shared by every
  test running in parallel, and the system posts there too.
- An `AsyncMessage` is delivered asynchronously, after `post` returns, so a `confirmation` around `addObserver` for
  one fails almost every run: its count is checked before the observer runs. Await the iterator instead. A
  `MainActorMessage` is delivered synchronously, before `post` returns, so a `@MainActor` test can check what its
  observer did on the next line (Apple,
  [AsyncMessage](https://developer.apple.com/documentation/foundation/notificationcenter/asyncmessage) and
  [MainActorMessage](https://developer.apple.com/documentation/foundation/notificationcenter/mainactormessage)).

```swift
@Test(.timeLimit(.minutes(1)))
func `Importing posts didImport with the file count`() async throws {
    let center = NotificationCenter()   // not .default, which every test in the process shares
    let library = Library(center: center)
    var imports = center.messages(of: library, for: .didImport).makeAsyncIterator()   // observing from here
    await library.importFiles(["a.csv", "b.csv", "c.csv"])
    let message = try #require(await imports.next(isolation: #isolation))
    #expect(message.count == 3)
}
```

## Time, delays and cancellation

- `Task.sleep` as synchronisation is the most common cause of slow, flaky tests. Wait on the condition itself
  (await the call, the task, the sequence element). When the system does the work and offers nothing to await,
  as with Spotlight indexing in an `AppIntentsTesting` test, follow Apple's `app-intents-whats-new-27`, which
  waits with a short `Task.sleep`.
- Debounce, throttle, retry with backoff, timeouts: make the clock a dependency (`some Clock<Duration>` or a
  delay value) and give tests a clock they control, written in the test target, or a zero delay.
- Cancellation: start the work in a `Task`, call `cancel()`, `await task.value` (or `try await` it and expect
  `CancellationError`), then check that side effects stopped.
- `.timeLimit` only cancels the test's task and records "Time limit was exceeded" ([traits.md](traits.md)); the test
  ends only if what it waits on reacts to cancellation. Iterating an `AsyncStream` does (Apple,
  [`next()`](https://developer.apple.com/documentation/swift/asyncstream/iterator/next())), and so do `Task.sleep` and
  `notifications(named:)`; a `messages(of:for:)` iterator does only when it is already waiting. A
  `withCheckedContinuation` nobody resumes does not: with a one-minute limit, such a test recorded the issue at 64 s
  and was still running, with `swift test` waiting on it, when killed at 170 s; the stream form failed at 64 s and the
  run ended. So build gates and fakes on `AsyncStream`. A fake that must park a continuation resumes it with
  `CancellationError` from the `onCancel` of `withTaskCancellationHandler` (`concurrency-swift` covers that bridge).

```swift
@Test(.timeLimit(.minutes(1)))
func `Loading through the callback delivers the profile`() async throws {
    let (profiles, deliver) = AsyncStream.makeStream(of: Profile.self)
    let loader = ProfileLoader()
    loader.load { deliver.yield($0) }
    var delivered = profiles.makeAsyncIterator()
    let profile = try #require(await delivered.next(), "the callback never fired")   // nil once the limit cancels
    #expect(profile.name == "Ana")
}
```

## Flaky tests

1. Reproduce: `swift test --filter "<name>" --maximum-repetitions 200 --repeat-until fail`, or `xcodebuild test
   -only-testing:<id> -test-iterations 200 -run-tests-until-failure` ([interop-and-tools.md](interop-and-tools.md)).
2. The usual causes, in order: shared state between parallel tests, sleeping or `Task.yield()` instead of
   awaiting, checks inside an unawaited `Task` or a callback, real time and dates, real network or disk,
   dependence on test order.
3. Fix the cause. While it is open, `withKnownIssue("…", isIntermittent: true)` with `.bug(...)` keeps the
   suite green and the reason visible; retries hide the race.

See also `traits.md`, `interop-and-tools.md` and `concurrency-swift` for concurrency beyond tests.
