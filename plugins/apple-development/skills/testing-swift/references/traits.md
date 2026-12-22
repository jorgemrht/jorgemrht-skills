# Traits

Read when a test needs tags, a bug link, a run condition, a time limit, serial order, code run around it (a
task-local included), or a known issue. The built-in tag, condition, time-limit, `.serialized` and
issue-handling traits on a suite apply to everything inside it (a `.disabled` suite skips every test in it); a
custom suite trait is applied to each test inside only when its `isRecursive` is `true`, and by default it is not,
so it applies to the suite as a whole (Apple, [Traits](https://developer.apple.com/documentation/testing/traits) and
[`isRecursive`](https://developer.apple.com/documentation/testing/suitetrait/isrecursive); scoping traits below).

## Tags and bugs

```swift
extension Tag {
    @Tag static var networking: Self
    @Tag static var formatting: Self
}

@Test(.tags(.formatting), .bug("https://example.com/issues/42", "Rounds half-cents down"))
func `Rounds half a cent up`() { ... }
```

- Use tags to group tests across suites for filtering in Xcode's test navigator and test plans. Declare them once
  in the test target with `@Tag`.
- `.bug(url, title)` or `.bug(id:)` links a test to the issue it reproduces or guards. Add it to regression
  tests and to `withKnownIssue` blocks so the reason travels with the test.

Source: Apple, [Defining tags](https://developer.apple.com/documentation/testing/addingtags).

## Enabling, disabling and cancelling

| If the test … | Use … |
|---|---|
| must not run for now | `.disabled("reason")`: skips it and keeps the reason in the results; better than commenting it out, which hides it from everyone |
| depends on something known only at run time | `.enabled(if: condition, "reason")` or `.disabled(if: condition, "reason")`, for example on an environment variable for tests that need a server; keep the condition cheap and free of side effects, since it may be evaluated more than once |
| needs an OS version | `@available(...)` on the test function. On the suite type it is a compile error ("Attribute 'Test' cannot be applied to this function because it has been marked '@available…'"). With this skill's baseline you rarely need it; it matters for APIs newer than version 27 |
| uses APIs another platform lacks, such as exit tests ([diagnostics.md](diagnostics.md)) | `#if os(macOS)` / `#if targetEnvironment(macCatalyst)` around it |
| finds mid-test that the environment does not support it | `try Test.cancel("reason")` (Swift 6.3+, ST-0016): the run reports the test as cancelled, not failed. In a helper that XCTest tests also call, it skips them too; never `XCTSkip` there ([interop-and-tools.md](interop-and-tools.md)) |
| needs a device feature only an XCUIAutomation call can detect | check it inside the test and `Test.cancel`: a trait condition runs outside the main actor ([ui-tests.md](ui-tests.md)) |

Source: Apple, [Enabling and disabling tests](https://developer.apple.com/documentation/testing/enablinganddisabling).

## Time limits

`.timeLimit(.minutes(n))` is the only accepted unit. `.seconds`, `.milliseconds` and the rest exist but are
marked unavailable with "Time limit must be specified in minutes" (ST-0004). Use it as a guard
against hangs, not as a performance check:

- If several limits apply, the shortest wins; on a suite it applies to each test inside; on a parameterized test
  it applies to each case.
- The library rounds to a granularity of one minute by default and may enforce a maximum.
- When the limit passes, the test's task is cancelled and the test fails with a time-limit issue. Cancelling ends
  only a wait that reacts to it: a test parked on a continuation nobody resumes records the issue and keeps
  running, and the whole run with it. Wait on an `AsyncStream` instead
  ([async-and-isolation.md](async-and-isolation.md), "Time, delays and cancellation").
- In CI, xcodebuild can end a test that hangs: `-test-timeouts-enabled YES -default-test-execution-time-allowance 60
  -maximum-test-execution-time-allowance 60` fails it, restarts the runner and goes on with the rest. `swift test` has no
  such flag.

Source: Apple, [Limiting the running time of
tests](https://developer.apple.com/documentation/testing/limitingexecutiontime).

## `.serialized`

- On a parameterized test: its cases run one after another.
- On a suite: its tests and sub-suites run one after another, recursively.
- On a test without arguments: no effect; the compiler warns "Trait '.serialized' has no effect when used with a
  non-parameterized test function".
- It never orders a suite against unrelated tests, which keep running in parallel beside it. If two suites
  touch the same file or defaults domain, `.serialized` on one of them does not protect it; give each test its
  own resource ([async-and-isolation.md](async-and-isolation.md)).
- For a resource no test can have its own copy of (one keychain item, a port hardcoded in the code under test),
  nest every suite that uses it inside one `@Suite(.serialized)` parent type. Because the trait covers sub-suites,
  none of their tests overlap: at most one ran at a time this way, against two with `.serialized` on each sibling
  suite.

```swift
@Suite(.serialized) struct KeychainItemTests {
    @Suite struct Writing { /* tests */ }
    @Suite struct Reading { /* tests */ }
}
```

Source: Apple, [Running tests serially or in
parallel](https://developer.apple.com/documentation/testing/parallelization).

## Custom scoping traits (Swift 6.1+)

To run code around a test (set a task-local, install and remove a fake, provide a fresh resource), write a
trait that conforms to `TestScoping` (ST-0007) rather than reaching for global state.

```swift
enum AppEnvironment {
    @TaskLocal static var locale = Locale(identifier: "en_US")
}

struct LocaleTrait: TestTrait, SuiteTrait, TestScoping {
    let identifier: String

    @concurrent func provideScope(
        for test: Test, testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        try await AppEnvironment.$locale.withValue(Locale(identifier: identifier)) {
            try await function()
        }
    }
}

extension Trait where Self == LocaleTrait {
    static func locale(_ identifier: String) -> Self { LocaleTrait(identifier: identifier) }
}

@Suite(.locale("es_ES"))
struct SpanishFormattingTests {
    @Test func `Uses a comma as the decimal separator`() { ... }   // sees es_ES
    @Test(.locale("fr_FR")) func `French override wins`() { ... }  // sees fr_FR
}
```

Tests in the suite see `es_ES`; the test-level trait is the inner scope, so it wins.

- Write `@concurrent` on `provideScope` and on its `function` parameter, as above. With
  `NonisolatedNonsendingByDefault` on (Approachable Concurrency, which the Xcode 27 templates set on every Swift
  target, test targets included; see `concurrency-swift`), the form without them fails with "type 'LocaleTrait'
  does not conform to protocol 'TestScoping'", because the requirement is `@concurrent`. The form above compiles
  and runs with the feature on or off.
- Scope through task-locals, not static `var`s: task-locals are per task, so parallel tests cannot see each
  other's values.
- On a suite, a scoping trait runs once around the whole suite unless `isRecursive` returns `true`, in which case
  it runs around each test. Make it recursive when each test needs its own instance of the resource, and then
  conform it to `TestTrait` as well as `SuiteTrait`: a recursive trait that is only a `SuiteTrait` compiles, and
  the test process stops with signal 5 and no message as soon as its suite runs.
- On a test function, it runs once per test case.
- Remove what the scope creates in a `defer` (it may `await`), so it also goes when the test throws, from
  `try #require` for example:

```swift
enum Fixture {
    @TaskLocal static var directory: URL?
}

struct ScratchDirectory: TestTrait, SuiteTrait, TestScoping {
    var isRecursive: Bool { true }   // a fresh directory for each test in the suite

    @concurrent func provideScope(
        for test: Test, testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }   // also runs when the test throws
        try await Fixture.$directory.withValue(directory) { try await function() }
    }
}
```

- Swift 6.5 adds a built-in `.taskLocal` trait (ST-0026) that replaces `LocaleTrait`'s boilerplate for plain
  task-locals; use it when the toolchain has it. Until then, one generic trait that takes the `TaskLocal` itself serves every
  task-local (below).

### A trait that takes the `TaskLocal`: declare it outside the test target

A trait argument cannot name `Type.$name` for a `@TaskLocal` declared in the test target, in the same file or
another: `@Test(.bind(TestRegion.$code, "FR"))` fails with "type 'TestRegion' has no member '$code'", because
the `$code` projection comes from a macro and is not visible while the testing macro's arguments are checked
(ST-0026 states the same limit for Swift 6.5's `.taskLocal`). Declare the task-local in the module under test,
or, when it must live in the test target, give it a plain static accessor that returns `$code` and pass that. A trait
that takes only the value, like `.locale("es_ES")` above, never names `$code` and is unaffected.

```swift
struct TaskLocalTrait<Value: Sendable>: TestTrait, SuiteTrait, TestScoping {
    let local: TaskLocal<Value>
    let value: Value

    @concurrent func provideScope(
        for test: Test, testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        try await local.withValue(value) { try await function() }
    }
}

extension Trait {
    static func bind<Value>(_ local: TaskLocal<Value>, _ value: Value) -> Self
    where Self == TaskLocalTrait<Value> {
        TaskLocalTrait(local: local, value: value)
    }
}

@Suite(.bind(Flags.$newCheckout, true))   // Flags is declared in the module under test
struct CheckoutTests {
    @Test func `Shows the new checkout`() { #expect(Flags.newCheckout) }
}

enum TestRegion {                                   // declared in the test target
    @TaskLocal static var code = "ES"
    static var local: TaskLocal<String> { $code }   // the attribute names this, not $code
}

@Test(.bind(TestRegion.local, "FR"))
func `Prices in euros for France`() { #expect(TestRegion.code == "FR") }
```

Source: Apple, [TestScoping](https://developer.apple.com/documentation/testing/testscoping).

## Known issues, warnings and rewritten issues

- `withKnownIssue("reason") { ... }` marks failures inside it as expected, so the test stays green while a bug is
  open. If nothing fails inside, the test reports that the known issue was not recorded, which tells you to
  remove the wrapper. Use `isIntermittent: true` for failures that come and go; add `when:` and `matching:` to
  narrow which issues count. Pair it with `.bug`.
- `Issue.record("message", severity: .warning)` (Swift 6.3+, ST-0013) reports without failing: the test passes
  "with 1 warning". The old overload without a `severity:` parameter is deprecated, but
  `Issue.record("…")` still compiles without a warning: it picks the new one, whose severity defaults to `.error`.
- `.compactMapIssues { issue in ... }` and `.filterIssues { issue in ... }` (Swift 6.2+, ST-0011) rewrite or
  drop issues a test records: setting `issue.severity = .warning` inside `compactMapIssues` turns a failing
  `#expect` into a warning. Use them for shared policies (for example, an integration suite that
  reports a flaky third-party check as a warning), not to silence a real failure.

Source: Apple, [Known issues](https://developer.apple.com/documentation/testing/known-issues).

See also `parameterized.md`, `async-and-isolation.md` and `diagnostics.md`.
