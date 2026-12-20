# Concurrency in tests

Read it for any concurrency in tests: it covers what concurrency changes in a test target. Test design belongs to
`testing-swift`, and moving from XCTest to Apple's `modernize-tests`.

## Test-target isolation: the cost of `MainActor` default

Swift Testing runs tests in parallel, using task groups in one process (Apple, *Running tests serially or in
parallel*, <https://developer.apple.com/documentation/testing/parallelization>). A test inherits the isolation the
target gives it. With `.defaultIsolation(MainActor.self)` in a package test target, or
`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` on an Xcode test target, every test and suite is `@MainActor`, and the main
actor runs one thing at a time.

N synchronous tests that block therefore take N times as long on the main actor: a suite of four tests that each
block for 0.5 s takes about 0.5 s in a nonisolated test target, and about 2 s with `MainActor` default on the test
target or as a `@MainActor` suite in a nonisolated one. Async tests on the main actor interleave only at their
suspension points: four that `await Task.sleep(for: .seconds(1))` take about 1 s together, four that block in
`usleep(1_000_000)` about 4 s.

So:

- Keep test targets at `nonisolated` default isolation, even when the app target uses `MainActor`. A test target is
  its own target with its own setting: read it too (SKILL.md, "The target's concurrency settings").
- Put `@MainActor` on the individual tests or suites that exercise main-actor code. Calls into a `MainActor`-default
  app module from a nonisolated test need `await`, or a `@MainActor` test.
- When a suite became slow after a settings change, compare the test target's default isolation before and after
  before looking anywhere else.
- To type-check test code with `swiftc` (SKILL.md, "Before you finish"), pass default isolation only when the test
  target's settings give it one. Swift Testing also needs `-F <platform>/Developer/Library/Frameworks` and
  `-plugin-path <toolchain>/usr/lib/swift/host/plugins/testing`.

### Taking tests off the main actor in a `MainActor`-default test target

In a test target with `.defaultIsolation(MainActor.self)` and the Xcode 27 template's features
(NonisolatedNonsendingByDefault and InferIsolatedConformances), `nonisolated` on a test function does not move it:

- A synchronous `@Test nonisolated func` runs on the main thread, in a suite or at top level.
- A `@Test nonisolated func … async` runs on the main thread too: it is `nonisolated(nonsending)`, so it runs where
  it is called. It runs off the main thread only when NonisolatedNonsendingByDefault is off.

Off the main thread:

- every test inside a `@Suite nonisolated struct`, synchronous or async;
- a `@concurrent` async test.

So to take tests off the main actor, mark the suite type `nonisolated` (or make an async test `@concurrent`), not
each test function:

```swift
@Suite nonisolated struct ChecksumTests {
    @Test func emptyInput() { #expect(checksum([]) == 0) }   // runs off the main actor
}
```

## Parallelism and `.serialized`

From Apple's article above:

- On a **suite**, `.serialized` runs all the suite's tests and sub-suites one after another, recursively.
- On a **parameterized test**, it runs that test's cases one after another.
- On a non-parameterized test it has no effect, and it never orders a test relative to tests outside its suite.

Reach for `.serialized` only for tests that truly share external state (a file, a database, a global). Tests that
share in-memory state are better fixed by giving each test its own instance: a suite is a struct, created fresh for
each test. When migrating from XCTest, Apple's `modernize-tests` adds `@Suite(.serialized)` to suites whose tests
depend on shared state; keep it until the sharing is gone.

## Waiting for asynchronous results (`confirmation`, `.timeLimit`)

- `async` test functions can `await` the code under test directly; that covers most cases.
- For events delivered through callbacks or streams, use `confirmation("…", expectedCount: n) { confirm in … }`: the
  events must happen before the closure returns, so start the work and await it inside the closure.
- Avoid fixed sleeps: they make tests slow when long and flaky when short. Await the real signal instead (the
  operation itself, the stream's next value, the continuation).
- `.timeLimit(.minutes(1))` bounds a slow test, but it only records an issue and cancels the test's task. A test or
  fake that waits for an event must therefore wait through an `AsyncStream`, or through a continuation that resumes
  on cancellation (from the `onCancel` of `withTaskCancellationHandler`, [bridging.md](bridging.md)), so the limit
  can end it. On Xcode 27.3, with a one-minute limit, a test parked on a continuation nobody resumes recorded "Time
  limit was exceeded" at 64 s and never finished, and neither did the run; the `AsyncStream` gate and the
  continuation resumed in `onCancel` ended at 64 s. Patterns: `testing-swift`.

## Test doubles that are safe in parallel

Parallel tests turn a spy with mutable `var`s into a real data race. Marking it `@unchecked Sendable` only hides the
race. Use one of:

```swift
actor SpyAnalytics: Analytics {
    private(set) var events: [String] = []
    func log(_ event: String) { events.append(event) }
}

import Synchronization
final class SpyStore: Store, Sendable {
    private let saved = Mutex<[Item]>([])
    func save(_ item: Item) { saved.withLock { $0.append(item) } }
    var savedItems: [Item] { saved.withLock { $0 } }
}
```

Choose the actor when the protocol's requirements are `async`, the `Mutex` when they are synchronous.

## Cancellation in tests

Create the work as a task, cancel it, and check the outcome:

```swift
@Test func downloadStopsWhenCancelled() async throws {
    let task = Task { try await downloader.download(largeFile) }
    task.cancel()
    await #expect(throws: CancellationError.self) { try await task.value }
}
```

Code that checks cancellation only at certain points may finish before it notices; in that case test that it stops
early (for example that fewer chunks than the total were fetched), not that it never ran. Code built on `URLSession`
throws `URLError` with code `.cancelled`, not `CancellationError`: expect that error, or have the code under test map
it.

See also `settings.md`, `shared-state.md`, `testing-swift` and Apple's `modernize-tests`.
