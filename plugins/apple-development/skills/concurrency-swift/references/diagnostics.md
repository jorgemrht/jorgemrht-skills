# Compiler diagnostics: message → group → fix

Read it when the user pastes a compiler error or wants to control a warning group.

## Diagnostic groups and the toolchain's notes (Swift 6.4)

Most concurrency errors and warnings in Swift 6.4 end with their diagnostic group in brackets, for example
`[#MutableGlobalVariable]` (region-isolation ones with a parent: `[#RegionIsolation::SendingRisksDataRace]`), followed
by a link to `docs.swift.org/compiler/documentation/diagnostics/<name>`; the rows marked "(isolation error)" below
print no group. The same notes ship with Xcode, which is the authoritative, offline copy for the
installed toolchain:

```sh
ls "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain/usr/share/doc/swift/diagnostics/"
```

Read the note for the group before fixing: it names the fixes the compiler team intends, in order. Link it in your
answer rather than paraphrasing it at length.

## Common concurrency messages and their fixes (Swift 6.4)

Messages below are as Swift 6.4.2 to 6.4.4 print them.

| Message (start) | Group · note file | Usual fix |
|---|---|---|
| static property 'x' is not concurrency-safe because non-'Sendable' type 'T' may have shared mutable state | `MutableGlobalVariable` · `mutable-global-variable.md` | Make `T` `Sendable` (public types need it written); else isolate the property to a global actor. [shared-state.md](shared-state.md), "Global and static state". |
| static property 'x' is not concurrency-safe because it is nonisolated global shared mutable state | `MutableGlobalVariable` | `let`, a global actor, or `nonisolated(unsafe)` with a real lock. |
| conformance of 'T' to protocol 'P' crosses into main actor-isolated code and can cause data races | `ConformanceIsolation` · `conformance-isolation.md` | `extension T: @MainActor P`; for `Shape`, `Transferable` and other `Sendable` protocols, `nonisolated struct T`. If `T` is already `nonisolated`, the conformance or a witness sits in a plain extension: write `nonisolated extension`. If `P` is your protocol refining `Identifiable`, `Hashable` or `Codable`, declare `P` `nonisolated`. [isolation.md](isolation.md). |
| main actor-isolated conformance of 'T' to 'P' cannot be used in nonisolated / @concurrent context | `IsolatedConformances` · `isolated-conformances.md` | Declare `T` `nonisolated` if it is used off the main actor; otherwise keep the use on the main actor. |
| main actor-isolated conformance of 'T' to 'Hashable' cannot satisfy conformance requirement for a 'Sendable' type parameter | `IsolatedConformances` | An API requires `Hashable & Sendable` or `Equatable & Sendable` (scroll, reorder and drag IDs, `onGeometryChange`). Declare `T` `nonisolated`; `: Sendable` alone does not help. |
| call to main actor-isolated instance method 'm()' in a synchronous nonisolated context | `ActorIsolatedCall` · `actor-isolated-call.md` | Make the caller `@MainActor` or `async` and `await`; or make `m` `nonisolated` if it touches no isolated state. |
| main actor-isolated property 'p' can not be mutated from a Sendable closure, or call to main actor-isolated instance method 'm()' in a synchronous nonisolated context, as a **warning** in Swift 6 mode | (isolation error) · `ActorIsolatedCall` | A real race, not a style warning. The closure goes to an SDK API that types it `@Sendable` in an Objective-C or `@preconcurrency` declaration (`DispatchQueue.global().async`, `OperationQueue.addOperation`, a `URLSession` or `Timer` block), which turns the error into a warning, and nothing checks it at run time: the main-actor code runs on the API's thread. Use the async API, or hop inside with `Task { @MainActor in … }`. When the same message is an error, the `@Sendable` type is your own: type a callback that runs on the main actor `@MainActor () -> Void`, which is already `Sendable`. |
| main actor-isolated initializer 'init(…)' cannot be called from outside of the actor | (isolation error) | The type became `@MainActor` through default isolation and the caller is `nonisolated` or `@concurrent`. Mark the type `nonisolated` (and `Sendable` if it crosses tasks); `: Sendable` alone does not change its isolation and the error stays. Writing `@MainActor` on the type changes nothing either (default isolation already made it so); only the `await` the user adds makes it compile, by hopping to the main actor, so the work then runs there. Say this when the user reports that `@MainActor` plus `await` "fixed" it. |
| main actor-isolated default value in a nonisolated context | (isolation error) | Typical in a nonisolated test suite whose stored property calls into a `MainActor`-default app target. Mark the suite `@MainActor`, or make the type `nonisolated` if it is pure logic. A `static let` of the type in a `nonisolated` type gets it too. When the type must stay on the main actor, give it a `nonisolated init` that touches no main-actor state: it can then be created anywhere, and its state stays main-actor. In an `@Observable` class, assigning a tracked property in that init fails ("main actor-isolated property … can not be mutated from a nonisolated context"): give those properties default values. |
| call to main actor-isolated initializer 'init(…)' in a synchronous nonisolated context | `ActorIsolatedCall` | Same cause from a test body or `@concurrent` code: `@MainActor` on the caller, `await` from an `async` caller, or a `nonisolated` type. |
| main actor-isolated static property 'x' can not be referenced from a nonisolated context | (isolation error) | Usually a `MainActor`-default target made the property isolated; mark the type or property `nonisolated` and make its type `Sendable`. A custom `UTType` constant: `nonisolated extension UTType`. |
| main actor-isolated property 'p' (or instance method 'm()') cannot be accessed / called from outside of the actor, inside a `@concurrent` member | (isolation error) | A `@concurrent` member of a main-actor type reaches the type's other state only with `await`. Pass what it needs as parameters, `await` it, or move the function into a `nonisolated` type ([tasks-and-cancellation.md](tasks-and-cancellation.md)). |
| sending 'x' risks causing data races (only a build or `-emit-sil` reports it, not `-typecheck`) | `SendingRisksDataRace` · `sending-risks-data-race.md` | Stop using `x` after sending it, send a copy, or make its type `Sendable`. When it names `self` or `self.helper`, a non-`Sendable` value is shared between child tasks or sent to a `@MainActor` member of a non-`Sendable` class: give each child its own instance ([shared-state.md](shared-state.md)), or give the class one isolation ([isolation.md](isolation.md)). On a call to a `@concurrent` method, the method's type is not `Sendable`: make it `Sendable` or the method `static` ([tasks-and-cancellation.md](tasks-and-cancellation.md)). |
| sending value of non-Sendable type '@concurrent () async -> ()' risks causing data races | `SendingRisksDataRace` | A `Task { }` in an actor method that does not use `self`, or in a `nonisolated(nonsending)` function, is nonisolated; do not keep using what it captured, or capture `Sendable` copies. `[self]` in the capture list does not count as a use (it also warns "capture 'self' was never used", `NoUsage`); use the actor's state in the task to keep it on the actor. With '() async -> ()' instead, an async helper runs a caller's closure: make it `nonisolated(nonsending)` ([isolation.md](isolation.md)). |
| passing closure as a 'sending' parameter risks causing data races between code in the current isolation context and concurrent execution of the closure (for example a task-group child that mutates a captured `var`) | `SendingClosureRisksDataRace` · `sending-closure-risks-data-race.md` | Return each child's result and combine them in the parent; or capture an immutable copy. In an actor method ("… between 'self'-isolated code and …"), the `Task` does not use `self` and captures a parameter: as in the row above. A `Task` started inside a non-`Sendable` type that touches `self`: take `isolation: isolated (any Actor)? = #isolation` and use it in the closure ([isolation.md](isolation.md)). |
| referencing initializer 'init(name:priority:operation:)' on 'Task' requires the types 'E' and 'any Error' be equivalent | — | Swift 6.4 has no typed-throws `Task`; return a `Result<Value, E>` from the task ([tasks-and-cancellation.md](tasks-and-cancellation.md)). |
| capture of 'x' with non-Sendable type 'T' in a '@Sendable' closure | `SendableClosureCaptures` · `sendable-closure-captures.md` | Capture a `Sendable` value instead (copy out what you need), or make the type `Sendable`. |
| reference to (or mutation of) captured var 'x' in concurrently-executing code (in `@Sendable` closures) | `SendableClosureCaptures` | Capture an immutable copy (`[x]`), or collect results through the task's return value. |
| type 'Sub' does not conform to the 'Sendable' protocol, for a `@MainActor` class; or the warning "class 'Sub' cannot conform to the 'Sendable' protocol; this will be an error in a future Swift language mode" | `NonSendableSuperclass` · `non-sendable-superclass.md` | A global-actor class is `Sendable` only when its superclass is, because the inherited state could be reached through an upcast (SE-0434). Use composition instead of subclassing, isolate the base class to the same actor if you own it, or audit it and use `@unchecked Sendable` with a comment. A direct `NSObject` subclass is exempt, so `@MainActor final class Coordinator: NSObject, …Delegate` stays `Sendable`. |
| instance method 'wait' is unavailable from asynchronous contexts (also 'lock', class property 'current', 'isMainThread') | — | `DispatchSemaphore.wait()`, `DispatchGroup.wait()`, `NSLock.lock()`, `Thread.current` and `Thread.isMainThread` are rejected in async code. Await the work instead; never move the wait into a synchronous wrapper, which compiles and deadlocks on the main actor ([blocking.md](blocking.md)). To check where code runs, see "Checking where work runs" below. |
| non-Sendable type 'T' of property 'p' cannot exit actor-isolated context | `NonSendableExitingActor` · `getting-non-sendable-values-out-of-actors.md` | Return a `Sendable` value, or a `sending` result built fresh. |
| unstructured throwing task created by 'init(name:priority:operation:)' is not used | `NoUseUnstructuredThrowingTask` · `no-use-throwing-unstructured-task.md` | Catch inside the task, or keep it and `try await task.value`. |
| 'weak' ownership of capture 'self' differs from implicitly-captured strong reference in outer scope (a warning; for example `Task { [weak self] in … }` inside a closure that `self` stores) | `ImplicitStrongCapture` · `implicit-strong-capture.md` | The outer escaping closure has no capture list for `self`, so it holds `self` strongly and the inner `weak` changes nothing. Write the intended ownership on the outer closure: `[weak self]` when `self` stores it or it outlives `self`, `[self]` when the strong capture is meant. `[weak self = self]` on the inner closure only silences the warning; the outer capture stays strong. |
| public struct 'S' does not specify whether it is 'Sendable' or not | `ExplicitSendable` · `explicit-sendable-annotations.md` | `: Sendable`, or `: ~Sendable` when deliberate. |
| 'async' call in a function that does not support concurrency | — | Make the caller `async`; from synchronous UI code, start a `Task`. |
| cannot pass function of type '(inout sending T) async -> …' to parameter expecting synchronous function type (`Mutex.withLock`; with NonisolatedNonsendingByDefault the type reads '@concurrent (inout sending T) async -> …') | — | Do the async work outside the lock; copy the value out first. |

Other concurrency notes worth knowing by name: `sendable-metatypes.md`, `nonisolated-nonsending-by-default.md`,
`non-sendable-superclass.md`, `non-sendable-values-in-async-conformances-and-overrides.md`,
`actor-isolated-mutating-async.md`, `conversion-from-isolated-any-to-synchronous.md`, `preconcurrency-import.md`,
`add-preconcurrency-import.md`, `non-sendable-types-and-objective-c-interoperability.md`.

## Controlling warning groups

- **Whole module.** `swiftc -Wwarning <Group>` / `-Werror <Group>`. SwiftPM: `.treatWarning("<Group>", as: .warning)`
  or `.error` in the target's `swiftSettings`, which reaches `swiftc` as that flag. Xcode: add the flag to
  `OTHER_SWIFT_FLAGS`.
- **One declaration (SE-0522, Swift 6.4).** `@diagnose(<Group>, as: error | warning | ignored, reason: "…")` changes a
  group's behaviour inside the declaration's scope only, for example `@diagnose(ExplicitSendable, as: ignored,
  reason: "…")`. Always give the `reason`: it is the documentation the escape-hatch policy asks for. It controls
  warnings only: an error stays an error under `@diagnose(…, as: warning)` or `as: ignored`, as under `-Wwarning`,
  for example `MutableGlobalVariable` or `SendingRisksDataRace` in the Swift 6 mode (SE-0522).

`ExplicitSendable` is off unless enabled. Turn it on for library targets to audit every public type; leave it off in
app targets, where public types are rare.

## Checking where work runs

A clean build does not prove that work left the main actor: plain `async`, `Task {}` and synchronous `nonisolated`
helpers all stay on the caller's actor, and an `async let` of a main-actor function runs on the main actor. In async
code `Thread.isMainThread` does not compile; assert with `MainActor.assertIsolated()` or
`dispatchPrecondition(condition: .notOnQueue(.main))` instead. After moving work, name its task (`Task(name:)`),
profile a Release build with the **Swift Concurrency** template (instruments Swift Tasks, Swift Actors, Swift
Executors), and read the task-state table: each interval reads "Ran for … on actor Main Actor" or "… on Global
Concurrent Executor". From the command line:

```sh
xcrun xctrace record --template 'Swift Concurrency' --output run.trace --launch -- ./App
xcrun xctrace export --input run.trace \
  --xpath '/trace-toc/run[@number="1"]/data/table[@schema="SwiftTaskStateTable"]' | grep -oE 'fmt="Ran for [^"]*"'
```

Your own actors appear there as `<SwiftActorClass # n>`; their type names are in the `SwiftActorLifetime` table.
Apple's `xctrace` covers recording, hangs and the rest of Instruments.

While stopped in async code, inspect tasks with LLDB rather than threads: `language swift task info` (the current
task, its priority and children), `language swift task tree`, `language swift task list`, `language swift task
backtrace` and `language swift task select` (switch to a task's thread). `tree` can miss an unstructured task that is
neither running nor waiting and has no running descendant (LLDB's own help says so); one more reason to name long-lived
tasks.

See also `isolation.md`, `shared-state.md`, `settings.md` and `swift-6-4.md`.
