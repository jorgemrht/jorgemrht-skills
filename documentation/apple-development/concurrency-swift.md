# Concurrency Swift

![Concurrency Swift](images/concurrency-swift.jpg)

`concurrency-swift`, part of [Apple Development](README.md).

```bash
npx skills add jorgemrht/jorgemrht-skills --skill concurrency-swift
```

## What it does

Apple ships no concurrency skill, and most wrong concurrency advice treats what a build setting or an upcoming
feature does as if the Swift 6 language mode did it. This skill reads each target's settings first, then covers
where async code runs, `Sendable` and conformances under `MainActor` default isolation, actors and `Mutex`,
`@concurrent`, cancellation, bridging callbacks and notifications, and the compiler's diagnostics with their fixes.
It works for apps on every Apple platform and for Swift packages.

## When it loads

When async code is written or reviewed, when a target moves to the Swift 6 mode or changes its default isolation,
and when a concurrency error appears, even if you never say concurrency. To call it by name: `$concurrency-swift`
in Codex, `/apple-development:concurrency-swift` in Claude Code.

| You ask … | The skill makes sure … |
|---|---|
| "Sending … risks causing data races" | it finds what crosses between isolation domains and fixes the type, not the warning |
| "Conformance … crosses into main actor-isolated code" | it marks the type `nonisolated`: adding `Sendable` alone is the fix people try first, and it does not work |
| Move this target to Swift 6 | it reads the language mode, default isolation and both upcoming features of every target involved, and says them in the answer |
| Run this parsing off the main thread | it writes a `@concurrent` function in a `nonisolated` type, which means the same thing in every configuration |
| Wrap this callback or delegate API | it uses `Continuation` (Swift 6.4), a checked continuation, `AsyncStream` or `Observations` |
| "Static property … is not concurrency-safe" in a package | a `let` of a `Sendable` type, `: Sendable` on a non-frozen public type, or `: ~Sendable` as a deliberate no |
| It works from Xcode and loses data in TestFlight | it looks for the shapes that Swift 6.4 compiles wrongly in Release, and rewrites them with a single return |
| Tests got slow after setting `MainActor` default isolation | no default isolation on the test target, and `nonisolated` pure types |

## Key ideas

**Settings first.** Four values per target decide what a line of code means: the language mode, the default
isolation, and whether NonisolatedNonsendingByDefault and InferIsolatedConformances are on. In Xcode,
`SWIFT_APPROACHABLE_CONCURRENCY` turns on both features; in a Swift package only the target's own
`enableUpcomingFeature` counts.

**`async` is not "background".** Where a `nonisolated async` function runs depends on NonisolatedNonsendingByDefault,
and `Task {}` inherits the current actor. To leave an actor on purpose, write `@concurrent`.

**Isolate state by who touches it.** UI state is `@MainActor`; state shared by many tasks with async work around it
is an `actor`; short synchronous critical sections use `Mutex`; data that only travels is a `Sendable` value type.

**Every escape hatch carries its reason.** `@unchecked Sendable`, `nonisolated(unsafe)`, `Task.detached`,
`@preconcurrency import` and `MainActor.assumeIsolated` each switch off a check. The skill uses one only when its
condition holds, with a comment that names what keeps the code safe.

## What it covers

| Reference | Read when |
|---|---|
| [settings](../../plugins/apple-development/skills/concurrency-swift/references/settings.md) | Reading or changing Xcode and SwiftPM settings, the Xcode 27 template defaults, moving to Swift 6 |
| [isolation](../../plugins/apple-development/skills/concurrency-swift/references/isolation.md) | Default `MainActor`, `nonisolated`, isolated conformances, `@MainActor` protocols, SwiftUI protocols |
| [tasks-and-cancellation](../../plugins/apple-development/skills/concurrency-swift/references/tasks-and-cancellation.md) | Choosing between `Task`, `Task.immediate`, `Task.detached` and task groups; cancellation, async `defer`, shields |
| [blocking](../../plugins/apple-development/skills/concurrency-swift/references/blocking.md) | Synchronous calls in async code: file I/O, keychain, child processes, pipes, semaphores |
| [shared-state](../../plugins/apple-development/skills/concurrency-swift/references/shared-state.md) | Actor, `@MainActor`, `Mutex` or `Atomic`; reentrancy; globals and statics; `sending` |
| [bridging](../../plugins/apple-development/skills/concurrency-swift/references/bridging.md) | Callback and delegate APIs, `AsyncStream`, `Observations`, typed notifications |
| [testing](../../plugins/apple-development/skills/concurrency-swift/references/testing.md) | Concurrency in tests: test-target isolation, parallel runs, `.serialized`, thread-safe doubles |
| [diagnostics](../../plugins/apple-development/skills/concurrency-swift/references/diagnostics.md) | A pasted compiler error: message, diagnostic group, fix |
| [swift-6-4](../../plugins/apple-development/skills/concurrency-swift/references/swift-6-4.md) | `Continuation`, cancellation shields, `await` in `defer`, `~Sendable`, `weak let` and other proposals newer than Swift 6.2 |

## With Apple's skills

Apple has no concurrency skill, so this one is the reference for concurrency. It defers to Apple's
`app-intents-specialist` for the isolation of `perform()`, to `building-document-based-swiftui-applications` for
document reading and writing, and to `xctrace` for hangs and work on the main thread.

## Common questions

**Why does it ask about build settings before answering?**
The same line means different things in two targets of one project. Without NonisolatedNonsendingByDefault, a
`nonisolated async` function leaves the caller's actor; with it, it stays. Advice is only correct relative to the
settings, so the skill states them in its answer.

**Should my package use `MainActor` default isolation?**
No. Default `MainActor` is meant for app and executable targets; the Swift Evolution proposal that added it rejects
it as a default for libraries.

**My target is still in the Swift 5 mode. Can it help?**
It says so and recommends moving the target to the Swift 6 mode first. Most Xcode 27 project templates still write
`SWIFT_VERSION = 5.0`.

**Which Swift 6.4 APIs does it use?**
Those Swift 6.4 ships: `Continuation`, `withTaskCancellationShield`, `await` in `defer`, `~Sendable`, `await Result`
and the warning for an unused throwing task, plus earlier ones that are still often missed, such as `weak let`,
`Task.immediate` and `Mutex`. Its `swift-6-4` reference lists the accepted proposals Swift 6.4 does not ship, so
they are not recommended.
