# What Swift 6.4 added, and what is not there yet

Read it when Release and Debug builds behave differently, and before recommending `Continuation`,
`withTaskCancellationShield`, `await` in `defer`, `~Sendable`, `weak let` or any other proposal newer
than Swift 6.2; not for everyday `async`/actor code. Statuses are from the proposals' own status lines in
`swiftlang/swift-evolution`. On a newer toolchain, re-read the status line and
`swiftc -print-supported-features` before relying on this page.

## Implemented in Swift 6.4

| Proposal | What | Availability | Where in this skill |
|---|---|---|---|
| SE-0528 | `Continuation` and `withContinuation(of:throwing:)`: noncopyable, double resume is a compile error | `anyAppleOS 27.0` | [bridging.md](bridging.md), continuations |
| SE-0504 | `withTaskCancellationShield` (sync and async) | `anyAppleOS 27.0` | [tasks-and-cancellation.md](tasks-and-cancellation.md), cleanup |
| SE-0493 | `await` inside `defer` in async contexts | language | [tasks-and-cancellation.md](tasks-and-cancellation.md), cleanup |
| SE-0518 | `~Sendable` to declare a type deliberately non-`Sendable` | language | [shared-state.md](shared-state.md), moving values |
| SE-0520 | Warning for an unused throwing unstructured task (`NoUseUnstructuredThrowingTask`) | language | [tasks-and-cancellation.md](tasks-and-cancellation.md), task lifetime |
| SE-0522 | `@diagnose(Group, as:, reason:)` scoped warning control | language | [diagnostics.md](diagnostics.md) |
| SE-0530 | `await Result { try await … }` | stdlib | [tasks-and-cancellation.md](tasks-and-cancellation.md), task lifetime |
| SE-0506 | Advanced observation tracking: `withContinuousObservation`, `withObservationTracking(options:)` | `anyAppleOS 27.0` | [bridging.md](bridging.md), `AsyncStream` and `Observations` |

Also in the 6.4 toolchain: the `ExplicitSendable` warning group (off by default), which warns on public types without a
`Sendable`, unavailable-`Sendable` or `~Sendable` declaration.

SE-0520's text says `Task.init` adopted typed throws; the 6.4 SDKs do not have it. Their throwing initializer is
declared `where Failure == any Error`, so `Task<Value, MyError>` does not compile
([tasks-and-cancellation.md](tasks-and-cancellation.md), task lifetime).

All of the "language" rows work in Swift 6 mode with no feature flag. The `anyAppleOS 27.0` APIs fail with "only
available in iOS 27.0 or newer" against an older deployment target; at this skill's baseline that never applies, as
long as the target or package sets its deployment targets to 27.

## Correct code that the 6.4.4 compiler breaks

Suspect these when a build behaves differently in Release, or a task never ends, and the code is right. All four were
reproduced with Swift 6.4.4; check each issue on a newer toolchain and drop the workaround once it is fixed.

| Shape | What happens | Write |
|---|---|---|
| An async closure or generic function that writes its result twice on one path (`return` in `do` and in `catch`, or a `var` changed in an `if`) | Release: zeros in place of the value, or a crash ([92698](https://github.com/swiftlang/swift/issues/92698)) | One `return` after a `let` ([tasks-and-cancellation.md](tasks-and-cancellation.md#one-write-per-path-in-release-builds)) |
| An `async rethrows` function that passes to another one a closure which builds an enum case with two or more associated values | Debug and Release: when the closure throws, the task never resumes, and no `defer` or `catch` runs ([91937](https://github.com/swiftlang/swift/issues/91937)) | `async throws`, or typed throws (`throws(Failure)`), in the outer function; or build the case in a separate function |
| A library without NonisolatedNonsendingByDefault: an `async` overload in a protocol extension that takes an enum with a large payload and forwards to the requirement, called through `any P` from another module | Release: crash ([94195](https://github.com/swiftlang/swift/issues/94195)) | Turn that upcoming feature on in the library, or mark the overload `nonisolated(nonsending)` |
| A reference-counted property (`Data`, an array) of a `~Copyable` struct that also stores an `Any`, copied to a local that is used after a `consuming` call | Release: the local reads freed memory ([95718](https://github.com/swiftlang/swift/issues/95718)) | Use the copy before the `consuming` call, or have that method return the value |

## From earlier releases (Swift 6.0 to 6.3), still often missed

| Proposal | Release | What |
|---|---|---|
| SE-0481 | 6.3 | `weak let`: an immutable weak reference, so a `final class` holding one to a `Sendable` class passes the `Sendable` check with no `@unchecked` (a `weak var` is rejected as mutable state) |
| SE-0491 | 6.3 | Module selectors: `_Concurrency::Task { … }` reaches Swift's `Task` in an app with a model named `Task`. Renaming the model is still clearer |
| SE-0461 | 6.2 | `nonisolated(nonsending)` and `@concurrent`; the default behaviour needs NonisolatedNonsendingByDefault |
| SE-0466 | 6.2 | Default `MainActor` isolation per module |
| SE-0470 | 6.2 | Isolated conformances (`extension T: @MainActor P`) |
| SE-0472 | 6.2 | `Task.immediate`, `addImmediateTask` |
| SE-0469 | 6.2 | Task names |
| SE-0371 | 6.2 | `isolated deinit` |
| SE-0475 | 6.2 | `Observations` async sequence (`anyAppleOS 26.0`) |
| SE-0449 | 6.1 | `nonisolated` on types and extensions |
| SE-0433, SE-0410 | 6.0 | `Mutex`, `Atomic` |

## Accepted or in review, not in Swift 6.4

Do not recommend these on Swift 6.4; mention them only when the user asks what is coming.

| Proposal | Status |
|---|---|
| SE-0564 split continuations | Implemented (Swift 6.5) |
| SE-0540 default target settings for packages | Implemented (Swift 6.5) |
| SE-0538 `disconnected` | Accepted |
| SE-0553 task identity | Accepted |
| SE-0526 `withDeadline` | Accepted with modifications |
| SE-0568 `withTaskCancellationScope` | Accepted: for now, a child task in a group is what you cancel on its own |
| SE-0478 file-level isolation (`default @MainActor`) | Accepted: until then, set it per module or annotate the types |
| SE-0571 `@once` functions | In review (closures run exactly once could consume noncopyable captures such as a `Continuation`) |
| SE-0505 delayed enqueuing | Returned for revision |

See also `bridging.md`, `tasks-and-cancellation.md` and `settings.md`.
