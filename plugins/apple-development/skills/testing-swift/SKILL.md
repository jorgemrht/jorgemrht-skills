---
name: testing-swift
description: "Swift Testing test design for Swift 6.4+ and Xcode 27+: @Test, #expect, #require, @Test(arguments:), traits (.tags, .bug, .timeLimit, .serialized, TestScoping), confirmation, Attachment, exit tests, MainActor isolation in tests, swift test, xcodebuild test, XCUIAutomation UI tests and accessibility audits. Use it when writing, reviewing or fixing any Swift test, or when tests are slow, serial or flaky or fail with 'main actor-isolated … in a synchronous nonisolated context', even when the user only says 'add tests' or 'this test is red'; to migrate XCTest use Apple's modernize-tests."
compatibility: Requires Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs or later; covers iOS, iPadOS, macOS, watchOS, tvOS, visionOS, Mac Catalyst and Swift packages.
license: MIT
metadata:
  version: "1.1.0"
  author: Jorgemrht
---

# Designing tests with Swift Testing

This skill adds test design to Swift Testing: tests that catch bugs, expected values written by hand, `@MainActor`
only where it is needed, and proof that each test can fail. Baseline: Xcode 27 or later, Swift 6.4 or later and
the version 27 SDKs or later, on every Apple platform and in Swift packages; write for that baseline only, with no
`#available` checks or fallbacks for older systems. Converting an XCTest or XCUIAutomation suite to Swift Testing
is Apple's `modernize-tests`; App Intents tests are `app-intents-whats-new-27`. Apple's documentation wins; on a
newer toolchain confirm anything version-sensitive in it (append `.md` to a
`developer.apple.com/documentation/testing/...` URL) or in the Testing interface of the installed Xcode.

## Scope: what a test task may change

- Asked for tests, write tests: don't change production code, project settings or other files unless asked.
- Propose in the reply a change that makes the code easier to test (a `nonisolated` pure type, an injected clock).
- Scope never justifies a bad test. If it can only be written well against a small API change (an `async refresh()`
  to await instead of sleeping), write it against that API and state the change as required for it to compile.
- Invent nothing. When you save a file the user showed (a test file, a `Package.swift`), keep what they showed and
  change only what the task needs; never add things they did not show (platforms, products, deployment targets).
  A rewrite keeps no `Task.sleep` and reads no expected value from production constants: ask for a value you
  cannot know, or leave a clearly named placeholder such as `<#standard shipping fee in cents#>` and say so.

## What to test and how to name it

- Unit-test logic (models, formatters, parsers, reducers, `@Observable` view models) through its public or
  `internal` API with `@testable import`. Cover private helpers through their callers, so refactors don't break
  tests that still describe correct behaviour.
- Test the model that feeds a SwiftUI view, not its body: view bodies have no public inspection API. Keep UI tests
  for a few whole flows. Write them in Swift Testing on Xcode 27.3 or later, as an `XCTestCase` on 27.0 to 27.2
  (`xcodebuild -version`); `measure(metrics:)` stays XCTest ([references/ui-tests.md](references/ui-tests.md)).
- Check one behaviour per test, through the API the rest of the code uses.
- Name each test as a sentence in a raw identifier: `` @Test func `Formats zero cents as $0.00`() ``. A name like
  `testFormatter2` forces a reader to open the body to learn what failed.

## Expected values and parameterized cases

- Write the expected value by hand. `#expect(format(250) == "$2.50")` is a claim about the world;
  `#expect(format(250) == "$" + String(Double(250) / 100))` repeats the implementation, so the same bug passes
  both sides. The same goes for expected values derived from the input (`day.rawValue`, `2 * scale`).
- Pair inputs and outputs explicitly, in an array of labelled tuples or a small case struct. Never pair with `zip`:
  it stops at the shorter collection without a word, so `zip([100, 250, 999], ["$1.00", "$2.50"])` runs two cases,
  passes, and never tests 999.
- Keep tests straight-line. An `if` in the test that mirrors the code's branch tests the branch against itself;
  split into one test per branch, or give each case its expected outcome.

```swift
// App target with default MainActor isolation, so ShippingQuote is main-actor code.
@MainActor
struct ShippingQuoteTests {
    let quote = ShippingQuote(zone: .domestic)

    @Test(arguments: [
        (orderCents: 0, expectedFee: 499),
        (orderCents: 4_999, expectedFee: 499),
        (orderCents: 5_000, expectedFee: 0),
    ])
    func `Charges 4.99 below 50.00 and nothing from 50.00 up`(orderCents: Int, expectedFee: Int) {
        #expect(quote.fee(forOrderCents: orderCents) == expectedFee)
    }
}
```

## `#expect`, `#require` and expected errors

- `#require` stops, `#expect` records. `try #require(optional)` unwraps and ends the test when the rest would be
  meaningless; `#expect` lets the test go on and report every failing check.
- Make a helper that builds fixtures `throw` through `#require` rather than fall back to a default or call
  `Issue.record` and return. A helper that checks uses `#expect` with the caller's `SourceLocation`, never
  `XCTAssert*`.
- For errors, write `#expect(throws: ParseError.empty) { ... }` or use the error that `#require(throws:)` returns.
- Prove the test can fail: flip an operator or return a constant in the code under test, run, see red, restore.
- Remove checks that cannot fail: `#expect(true)`, a value compared with itself, a stub's configured return value
  read back, `#expect(x != nil)` right after `try #require(x)`.

## Fresh state and parallel runs

- Tests run in parallel, in one process, by default. Make suites `struct`s so `init` runs before every test.
- Inject clocks, dates, `UserDefaults(suiteName:)`, a `NotificationCenter()` and temporary directories; avoid
  singletons, `NotificationCenter.default` included.
- Use `.serialized` as a last resort: it orders only tests inside its suite. Apple's `modernize-tests` adds it
  to a migrated suite whose tests share state, to keep XCTest's behaviour; new tests get fresh state instead.

## Isolation of test suites

Swift Testing runs every test on an arbitrary task, and Apple isolates to the main actor only a test that must run
there, with `@MainActor` or `MainActor.run` ([Migrating a test from
XCTest](https://developer.apple.com/documentation/testing/migratingfromxctest)). Which tests must depends on the
module under test, so read its default isolation first: `SWIFT_DEFAULT_ACTOR_ISOLATION`, or `.defaultIsolation`
in `Package.swift`.

- App targets from the Xcode 26 and 27 templates default to `MainActor`. Every type in them, a formatter or parser
  included, is main-actor code unless it is marked `nonisolated`. A plain test that touches one fails to compile
  in Swift 6: "main actor-isolated default value in a nonisolated context" for a suite property, "call to main
  actor-isolated initializer … in a synchronous nonisolated context" in a test body.
- Deliver tests that compile as the project is configured:

| If … | Use … |
|---|---|
| You were asked only for tests and the type is main-actor code | `@MainActor` on the suite (or `await` the calls in `async` tests), and tell the user that making a pure-logic type `nonisolated` would let its tests run in parallel |
| You are also writing, or allowed to change, that type | Make it `nonisolated` and keep its tests nonisolated |
| There is no project to read and the code comes from an app | Assume the template: `@MainActor` on the suite compiles under either default |
| The question is why tests are slow or serial | Isolation of the code is part of the fix. Make the pure types `nonisolated` (or drop default MainActor isolation from a library or package target, which SE-0466 does not intend for libraries), keep `@MainActor` only on the tests that touch main-actor types, and deliver test and library changes that compile together. A `@MainActor` suite still runs its synchronous tests one at a time (its async tests interleave at each `await`), so it does not answer this question |

- Never set default MainActor isolation on the test target (`.defaultIsolation(MainActor.self)` or the build
  setting; Xcode's Unit Testing Bundle template leaves it `nonisolated`). Its synchronous tests then run on the
  main thread one at a time, as in a `@MainActor` suite: four tests that each block 0.5 s take about 2 s, not 0.5 s.
- Where a test target already has it, mark the suite type `nonisolated` to take its synchronous tests off the main
  thread; `nonisolated` on a synchronous `@Test` function alone leaves that test on the main thread.

## Async code and events

- `await` async APIs directly; wrap a callback in a checked continuation, or in an `AsyncStream` when it may never
  fire: `.timeLimit` only cancels the test, and a continuation nobody resumes keeps the whole run waiting.
- Check after the work, in the test itself. An `#expect` inside a `Task` the test does not await, or inside a
  callback, runs after the test has returned and passed: its failure comes late, on a test already shown green or
  on another one, or never.
- Use `confirmation` only for events, and await the work inside its closure: the count is checked when the
  closure returns and later events are ignored. So `expectedCount: 0` proves only that nothing fired before then;
  keep a twin test that sees the same hook fire.
- To check state set before the first `await` (`isLoading`), start the call with `Task.immediate` from a test on
  the code's actor, check, then let the dependency answer: `Task { }` has not started its body yet.
- Don't synchronise with `Task.sleep` or `Task.yield()`: a sleep makes tests slow on fast machines and flaky on
  slow ones, and a yield passes almost every run, which hides the race. The exception is system work with nothing
  to await, such as Spotlight indexing in Apple's App Intents tests.

## Readable failures

- Conform argument types to `CustomTestStringConvertible`.
- Attach large output (golden-file diffs, JSON, screenshots) with `Attachment.record` instead of a long comment.

## Before you finish

1. Read the default isolation of the module under test and of the test target (above) before you write a suite.
2. **Compile.** Build the project; with none, type-check with the test target's settings (a test file has no
   default isolation unless its target sets it). `-emit-sil` also reports data-race errors that `-typecheck`
   misses and `-wmo` takes several files; Swift Testing needs `-F` for its module and `-plugin-path` for its macros.
   For iOS below; on the Mac use `--sdk macosx -target arm64-apple-macos27.0` and `MacOSX.platform`, and likewise
   the `appletvsimulator` and `watchsimulator` SDKs, targets and platform folders:

   ```sh
   P=$(xcode-select -p)
   xcrun --sdk iphonesimulator swiftc -emit-sil -wmo -o /dev/null -parse-as-library -swift-version 6 \
     -target arm64-apple-ios27.0-simulator -F $P/Platforms/iPhoneSimulator.platform/Developer/Library/Frameworks \
     -enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances \
     -plugin-path $P/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins/testing File.swift
   ```
3. **Run what you wrote.** Run the new tests in the project (`swift test --filter <Suite>` or `xcodebuild test
   -only-testing:<Target>/<Suite>`, with the identifier copied from `xcodebuild test -enumerate-tests
   -test-enumeration-style flat`), see them pass, and break the code once to see them fail. With no project, run
   them in a throwaway package whose library target has the code under test, with
   `.defaultIsolation(MainActor.self)` when that code comes from an app. UI tests need the app itself: with no
   project, type-check them for each platform (step 2) and stop there rather than building a stand-in app.
4. **Ground every symbol and invent nothing.** Every type, API and setting you write exists in the SDK or Apple's
   documentation, and a file the user showed keeps what they showed (scope, above).
5. Go through each test you wrote or touched. A test is done when every line is true:
   1. The name says the condition and the outcome; someone reading only the test navigator knows what broke.
   2. It checks one behaviour, through the API the rest of the code uses.
   3. Every expected value is a literal written by hand, not computed by the code under test or from the input.
   4. Parameterized cases carry their own expected value as explicit pairs; nothing is paired with `zip`.
   5. The body has no `if`/`switch` that picks the expectation by mirroring the production branch.
   6. Preconditions the rest of the test depends on use `try #require`; the checks themselves use `#expect`.
   7. No check is always true (a loop or `allSatisfy` over an empty collection is: require it non-empty first),
      and you have seen the test go red by breaking the code it guards.
   8. State is built fresh in the test or the suite's `init`; nothing shared and mutable survives between tests.
   9. The file compiles against the module under test as it is configured. `@MainActor` appears only where the
      test touches main-actor code, and the test target has no default MainActor isolation.
   10. Async work is awaited, never slept or yielded on, and no check runs in an unawaited `Task` or a callback;
       a `confirmation` sees its events before its closure returns.
   11. A failure prints something readable: argument descriptions, attachments for large output.
6. Say in the reply what you ran and on which platform, and any production change you propose or require.

## References

The sections above cover a plain unit test. Open only the reference the task needs, when it reaches past them.

- [references/design.md](references/design.md): Use when writing or reviewing any test: helpers, test doubles, view models, SwiftData. Covers a helper's `SourceLocation` built in a default argument or from `#file`, and test stores syncing to CloudKit unless `cloudKitDatabase: .none`.
- [references/parameterized.md](references/parameterized.md): Use when one behaviour must hold for several inputs: `@Test(arguments:)`, `allCases`, shared lists, re-running one case. Covers `InlineArray` and plain sequences not compiling as arguments, and a loop over one instance staying a loop.
- [references/traits.md](references/traits.md): Use when a test needs tags, a bug link, a run condition, a time limit, serial order, a scoping trait or task-local, a known issue or cancelling. Covers `.timeLimit` in seconds not compiling and a `TestScoping` trait without `@concurrent` failing.
- [references/async-and-isolation.md](references/async-and-isolation.md): Use when tests share state, need `@MainActor`, run slowly, serially, flakily or forever, or test async code, events, notifications, clocks or cancellation. Covers a notification posted before its iterator exists being lost.
- [references/diagnostics.md](references/diagnostics.md): Use when a failure must be readable, a test saves output (attachments, golden files, images) or checks an exit. Covers exit tests being unavailable on iOS and `ImageRenderer` drawing UIKit-backed views as placeholders.
- [references/ui-tests.md](references/ui-tests.md): Use when a flow needs the running app: launch, device state, deep links, waiting, a hinge, hitches, accessibility audits, VoiceOver, tvOS. Covers an audit stopping at its first issue while `continueAfterFailure` is `false`, and queries by index.
- [references/interop-and-tools.md](references/interop-and-tools.md): Use when XCTest shares a target or has its own helpers, for `swift test` and `xcodebuild test` flags and destinations, flaky repeats, coverage or Swift 6.5. Covers `XCTSkip` failing a `@Test` where `Test.cancel` skips both.

See also `concurrency-swift` (concurrency beyond tests), `interface-swiftui` (SwiftUI APIs), `accessibility-swiftui`
(accessibility work) and Apple's `modernize-tests`, `app-intents-whats-new-27`, `xctrace` (profiling a slow test
or the code under it) and `device-interaction` (checking an app by hand on a simulator).
