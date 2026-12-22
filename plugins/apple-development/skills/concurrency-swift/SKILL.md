---
name: concurrency-swift
description: "Swift concurrency in Swift 6.4 and Xcode 27, for apps on every Apple platform and Swift packages: async/await, actors, Task and task groups, Sendable, @MainActor, nonisolated, @concurrent, continuations, AsyncStream, cancellation, Mutex. Use it when writing or reviewing async code, moving a target to the Swift 6 mode, setting SWIFT_DEFAULT_ACTOR_ISOLATION, Approachable Concurrency, defaultIsolation or enableUpcomingFeature, or fixing errors such as 'not concurrency-safe', 'crosses into main actor-isolated code' or 'sending risks causing data races', even when the user never says concurrency."
compatibility: Requires Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs or later; covers iOS, iPadOS, macOS, watchOS, tvOS, visionOS, Mac Catalyst and Swift packages.
license: MIT
metadata:
  version: "1.1.0"
  author: Jorgemrht
---

# Swift concurrency (Swift 6.4)

Apple ships no concurrency skill, so use this one rather than memory. Baseline: Swift 6.4 or later in the Swift 6
language mode, Xcode 27 or later, the version 27 SDKs or later, on iOS, iPadOS, macOS, watchOS, tvOS, visionOS, Mac
Catalyst at 27 and in Swift packages: no `#available` checks or fallbacks for older systems. The concurrency APIs here
behave the same on every one of those platforms; where availability matters it is `anyAppleOS 27.0`, named where it
applies. When Apple's documentation or SDK disagrees with this skill, follow Apple and say so.

## The target's concurrency settings

Most wrong concurrency advice treats what an upcoming feature or a build setting does as if the Swift 6 language mode
did it; the same source line means different things in two targets of one project. So the settings come first, always:
before suggesting any change, read four values for **each target involved** (app, framework, package target, test target).

| Value | Xcode | Swift package |
|---|---|---|
| Language mode | `SWIFT_VERSION` | `swift-tools-version` 6.0 or later means Swift 6 mode unless `swiftLanguageModes:` (in older manifests `swiftLanguageVersions:`) or `.swiftLanguageMode(_:)` says otherwise |
| Default isolation | `SWIFT_DEFAULT_ACTOR_ISOLATION` (`MainActor` or `nonisolated`) | `.defaultIsolation(MainActor.self)` in that target's `swiftSettings` |
| NonisolatedNonsendingByDefault and InferIsolatedConformances, each on or off | `SWIFT_APPROACHABLE_CONCURRENCY = YES` turns on both | `.enableUpcomingFeature("ApproachableConcurrency")` turns on both, or each by its own name; only that target's own `swiftSettings` count |

```sh
xcodebuild -showBuildSettings -target <Target> | grep -E 'SWIFT_(VERSION|DEFAULT_ACTOR_ISOLATION|APPROACHABLE_CONCURRENCY|UPCOMING_FEATURE_)'
```

- Default isolation `MainActor` turns on InferIsolatedConformances by itself, whatever the feature settings say; it
  never turns on NonisolatedNonsendingByDefault.
- For a package, read the target's `swiftSettings` in `Package.swift`. When the values disagree with behaviour, the
  compile command in the build log is the truth ([settings.md](references/settings.md), only if this is not enough).
- With no project to read, say so and write for an app target from the Xcode 27 template moved to Swift 6: default
  isolation `MainActor` and both features on. Code written that way, with `nonisolated` on what runs off the main
  actor, also compiles in a `nonisolated` target.
- A target still in the Swift 5 language mode (most Xcode 27 project templates still write `SWIFT_VERSION = 5.0`): say
  so and recommend moving it to Swift 6 mode first; this skill gives no Swift 5-mode advice.

## What the Swift 6 mode does, and what needs a feature or setting

| Behaviour | Swift 6 mode alone | Only with |
|---|---|---|
| Complete data-race checking, `sending` and region analysis, global-actor types usable as `Sendable` | yes | — |
| `nonisolated async` functions run on the **caller's** actor (SE-0461) | no: they leave it for the global executor | NonisolatedNonsendingByDefault |
| `@MainActor` types get `@MainActor` conformances inferred (SE-0470) | no: write `extension T: @MainActor P` | InferIsolatedConformances, which default isolation `MainActor` turns on by itself |
| Unannotated code is `@MainActor` (SE-0466) | no | default isolation `MainActor` (a setting, never a language default) |
| Warning for public types with no `Sendable` decision | no | the `ExplicitSendable` warning group |
| `@concurrent`, `nonisolated` types, `isolated deinit`, `Task.immediate`, `Mutex`, `~Sendable`, async `defer`, `Continuation`, cancellation shields | yes, no flag | — (the last two need `anyAppleOS 27.0`) |

## Where async code runs (SE-0461)

- **`async` is not "background".** Where a `nonisolated async` function runs depends on NonisolatedNonsendingByDefault
  (table above). To leave an actor on purpose, mark the function `@concurrent`: it means the same in every configuration.
- **`Task {}` inherits the current actor**; it is not a way off it. Prefer structured concurrency (`async let`, task
  groups) when the caller needs the result. Handle a throwing `Task`'s error: Swift 6.4 warns when nobody can (SE-0520).
- **Never offload with `await Task { … }.value`**: cancelling the caller never reaches that unstructured task. Await a
  `@concurrent` function, or an `async let` of `nonisolated` work.
- **`async let` and task-group children run the function they call where that function is isolated**: in a
  `MainActor`-default target an unannotated one runs on the main actor, one child after another, with no diagnostic.
  Make it `nonisolated` or `@concurrent`.
- **Async code that returns from both `do` and `catch` can lose its result in Release** (compiler bug in Swift 6.3 and 6.4,
  6.4.4 included): `do { return (id, try await load(id)) } catch { return (id, nil) }` in a child task gives back zeros or
  crashes, with no diagnostic. Put what can fail into a `let` first, then return once
  ([tasks-and-cancellation.md](references/tasks-and-cancellation.md), one write per path).
- **Never block a thread to wait for async work** (a semaphore, `DispatchGroup.wait`, a `sync` hop): outside async
  code it compiles, and on the main actor it deadlocks. Make the caller `async`. No lock held across an `await`.

| If you need … | Use … |
|---|---|
| CPU-heavy work off the caller's actor | a `@concurrent` function; in a `nonisolated` type when it uses that type's members, a `Sendable` one, since calling the method sends `self` |
| Several results the caller waits for | `async let`, or a task group, calling `nonisolated` or `@concurrent` functions |
| To start async work from synchronous code | `Task {}`, which stays on the caller's actor; `Task { @concurrent in … }` to leave it, with what it needs copied into `let`s first |

```swift
import Observation

nonisolated struct Waveform: Sendable { var peaks: [Float] }
nonisolated struct WaveformBuilder {
    @concurrent func build(from samples: [Float]) async -> Waveform {   // CPU-heavy: runs off the caller's actor
        Waveform(peaks: stride(from: 0, to: samples.count, by: 512).map { samples[$0] })
    }
}

@Observable final class RecordingModel {   // @MainActor through the target's default isolation
    var waveform = Waveform(peaks: [])
    func load(_ samples: [Float]) async { waveform = await WaveformBuilder().build(from: samples) }
}
```

## Default isolation, `Sendable` and conformances (SE-0466, SE-0470)

- **Default `MainActor` is for app and executable targets, not libraries or packages** (SE-0466 rejects it as a
  language default for exactly that reason). In a `MainActor`-default target, write `nonisolated` on every type used
  off the main actor: models encoded in `@concurrent` code, `Shape` structs, parsers, clients; and on protocols such
  code calls through, since a protocol declared there is `@MainActor` too.
- **`nonisolated` on a type does not reach its extensions**: members and conformances in a plain `extension` of it
  are `@MainActor`, and a hand-written `Encodable` or `Comparable` there is a data race with no diagnostic. Write
  `nonisolated extension T` for each extension that must work off the main actor.
- **`Sendable` does not change isolation.** A main-actor class is already `Sendable`; adding `: Sendable` to a type that
  default isolation made `@MainActor` leaves its members main-actor isolated, so "main actor-isolated initializer …
  cannot be called from outside of the actor" stays. `nonisolated` is what moves the type off the actor; `Sendable` then
  says it may cross between tasks. Say this when you recommend both: adding `Sendable` alone is the fix people try first.
- **`@MainActor` on a type that default isolation already isolates changes nothing**: when that plus `await` "works",
  the `await` did it.
- **Non-`@frozen` public types never get `Sendable` inferred; internal and `@frozen` public ones do** (SE-0302), so in
  a `nonisolated` target a `public static let` of one fails. Write `: Sendable`, or `: ~Sendable` (SE-0518) when the
  answer is a deliberate no.
- **Isolated conformances are spelled on the protocol** (SE-0470): `extension Model: @MainActor Exportable`;
  `@MainActor extension Model: Exportable` needs InferIsolatedConformances, which every `MainActor`-default target has.
- **A value type handed to an API that requires `Sendable` must be `nonisolated`**: its inferred main-actor conformance
  cannot satisfy a `Sendable` requirement, and adding `: Sendable` changes nothing. Usual cases: `Shape`, `Transferable`,
  and IDs and values for SwiftUI's scroll, reorder, drag and geometry APIs ([isolation.md](references/isolation.md)).

## Protecting shared state

Isolate state by who touches it; choosing in detail: [shared-state.md](references/shared-state.md). After every `await`
inside an actor, re-check state you read before it: other calls may have run (reentrancy).

| If the state is … | Use … |
|---|---|
| UI state | `@MainActor` |
| Mutable, shared by many tasks, with async work around it | an `actor` |
| Touched in short synchronous critical sections | `Mutex` |
| Used by one owner at a time (a parser, a paginator, a per-screen cache) | a `nonisolated` class that is not `Sendable`: with NonisolatedNonsendingByDefault its `async` methods run on the owner's actor |
| Data that only travels | a `Sendable` value type |

## Cancellation and cleanup (Swift 6.4)

Cancellation is cooperative: long loops check it. Before work (a debounce, a polling loop), sleep with
`do { try await Task.sleep(…) } catch { return }`, never `try?`, which swallows the cancellation and runs the work at
once. A cancelled `URLSession` call throws `URLError.cancelled`, not `CancellationError`, so `catch is CancellationError`
misses it: ask `Task.isCancelled` in the `catch`. Cleanup that must finish runs in an async `defer` shielded with
`withTaskCancellationShield` (SE-0493, SE-0504; the shield needs `anyAppleOS 27.0`). Work that must finish although its
caller is cancelled (a refresh that `.refreshable` cancels) goes inside the shield too, not in `await Task { … }.value`,
with its results written inside the shield. Patterns: [tasks-and-cancellation.md](references/tasks-and-cancellation.md).

## Isolation of tests

- A nonisolated test cannot call `MainActor`-default code synchronously. Make the test or suite `@MainActor`, or the
  code under test `nonisolated`; never default `MainActor` on the test target ([testing.md](references/testing.md)).
- In a test target that has default `MainActor` anyway, mark the suite type `nonisolated` (or make an async test
  `@concurrent`) to take tests off the main actor: `nonisolated` on a `@Test` function alone leaves it on the main thread.
- A test double with mutable `var`s is never `@unchecked Sendable`: Swift Testing runs tests in parallel, so its races
  are real. Make it an `actor` or guard it with a `Mutex`.

## Escape hatches

Each one switches off a check. Use it only when the condition holds, and leave a comment that names what keeps the
code safe, so a reviewer can verify the invariant instead of trusting it.

| Hatch | Acceptable when | Prefer first |
|---|---|---|
| `@unchecked Sendable` | A class's state is protected by something the compiler cannot see (a lock from C, a serial queue owned by legacy code). Comment: what protects each stored property. | `final class …: Sendable` holding a `Mutex` or `Atomic` (passes the check with no `@unchecked`), or an `actor`. |
| `nonisolated(unsafe)` | Every access to a global or static is guarded by synchronization the compiler cannot see (a lock, a serial queue, a thread-safe type such as `UserDefaults`). Comment: the guard. | `let` of a `Sendable` type (a value computed once: `static let`, initialized lazily and thread-safely), then a global actor (the order of the toolchain's `mutable-global-variable` note). |
| `Task.detached` | You need to drop the caller's priority, task-locals and actor on purpose. Comment: why inheriting them is wrong here. | A `@concurrent` function, or a child task. |
| `@preconcurrency import` | The imported module has not adopted `Sendable` annotations yet. Remove it when it does; the compiler then warns (`PreconcurrencyImport`). | Updating the dependency. |
| `MainActor.assumeIsolated` | A synchronous callback that the API documents as delivered on the main thread. It traps if that is wrong. | The API's async variant. |

## Before you finish

- Say in your answer the four values of each target the code touches: advice is only correct relative to them.
- **Compile what you wrote.** Build the project when there is one; otherwise type-check with the target's settings and
  stubs for the types you do not show, for example `xcrun --sdk iphonesimulator swiftc -emit-sil -wmo -o /dev/null
  -parse-as-library -target arm64-apple-ios27.0-simulator -swift-version 6 -default-isolation MainActor
  -enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances File.swift`
  (Mac: `--sdk macosx -target arm64-apple-macos27.0`). `-emit-sil` also reports the data-race and noncopyable errors
  that `-typecheck` misses; `-wmo` lets it take several files. A test target has no default isolation unless its
  settings give it one; Swift Testing's flags are in [testing.md](references/testing.md).
- **Ground every symbol and invent nothing.** Every type, API and setting you write exists in the SDK or Apple's
  documentation. When you save a file the user showed only in part (a `Package.swift`, a view), keep what they showed
  and change only what the task needs; never add platforms, products or deployment targets they did not show. Ask for
  a value you cannot know, or leave a clearly named placeholder.
- Name the proposal or SDK line for every API you recommend. Name `anyAppleOS 27.0` only next to an API in your code
  that needs it; when none does, do not mention it.
- On a toolchain newer than Swift 6.4, confirm a fact before relying on it: `swiftc -print-supported-features` for
  feature status, the proposal's status line in swift-evolution, and the SDK's `.swiftinterface` for availability.

## References

Read only the one your task touches.

- [references/settings.md](references/settings.md): Use when the target's values are unclear or must change: Xcode and SwiftPM settings, template defaults, build-log flags, moving to Swift 6, manifests. Covers why a new Xcode 27 project is still in Swift 5 mode, and why a package feature skips other targets.
- [references/isolation.md](references/isolation.md): Use for "crosses into main actor-isolated code" and where code runs: default `MainActor`, `nonisolated`, conformances, protocols, SwiftUI, `isolated deinit`. Covers why encoding `[Item]` hides an isolated conformance and `as? any P` fails off the main actor.
- [references/tasks-and-cancellation.md](references/tasks-and-cancellation.md): Use to move work off an actor, pick a kind of task, or handle cancellation, shields and progress. Covers why a group waits for its slowest child without `cancelAll()`, and why a shield around `group.addTask` misses the child.
- [references/blocking.md](references/blocking.md): Use when async code calls something that blocks or waits: file I/O, keychain, `Process`, pipes, semaphores. Covers why `waitUntilExit()` in a `@concurrent` function stalls other tasks, and why a semaphore around a `Task` deadlocks.
- [references/shared-state.md](references/shared-state.md): Use to choose how to protect state (actor, `@MainActor`, `Mutex`, `Atomic`, a one-owner class) or to fix "not concurrency-safe": reentrancy, globals, statics, `sending`. Covers how `@MainActor` that silences a diagnostic moves work onto the UI thread.
- [references/bridging.md](references/bridging.md): Use to wrap callbacks and delegates (continuations, `AsyncStream`, `Observations`), observe notifications, or for a crash on an actor assertion. Covers why `onCancel` misses an already-cancelled task, and why a `Task { }` listener misses the first post.
- [references/testing.md](references/testing.md): Use for any concurrency in tests: test-target isolation, parallel tests, `.serialized`, `confirmation`, `.timeLimit`, test doubles. Covers why `MainActor` default on a test target runs tests one at a time, and why to mark the suite, not the test, `nonisolated`.
- [references/diagnostics.md](references/diagnostics.md): Use when the user pastes a compiler error (message → group → fix), for warning groups and `@diagnose`, or to check where work runs. Covers `@MainActor` plus `await` "fixing" an initializer error, and a `[weak self]` that leaves `self` held strongly.
- [references/swift-6-4.md](references/swift-6-4.md): Use when a Release build or a task that never ends contradicts correct code (known 6.4 compiler bugs), and before recommending `Continuation`, `withTaskCancellationShield`, async `defer`, `~Sendable`, `weak let` or another proposal newer than Swift 6.2. Covers accepted proposals Swift 6.4 does not ship, and the typed-throws `Task` the SDK lacks.

See also `interface-swiftui` (views, `@Observable`, `.task`), `testing-swift` (designing tests) and Apple's
`swiftui-specialist`, `modernize-tests` (from XCTest), `app-intents-specialist` (`perform()` isolation),
`building-document-based-swiftui-applications` (`@concurrent` document I/O) and `xctrace` (hangs, main-thread work).
