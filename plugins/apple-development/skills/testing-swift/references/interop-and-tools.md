# XCTest interop and running tests

Read when XCTest and Swift Testing share a target or a helper, when choosing `swift test` or `xcodebuild test`
flags and destinations, when repeating tests to catch flakiness, when measuring coverage, or when checking what
arrives after Swift 6.4.

## XCTest and Swift Testing in one target

Both frameworks can live in the same test target and the same file. Keep each test in one framework:
`#expect`/`#require` in `@Test` functions, `XCTAssert*` in `XCTestCase` methods.

- `@Test` cannot be applied inside an `XCTestCase` subclass: it is a compile error.
- Interop modes (Swift 6.4+, ST-0021, XCTest interoperability) decide what a failing XCTest check inside a `@Test`
  does. A passing one does nothing in any mode, so no mode lists where XCTest is used: to find XCTest calls in
  Swift Testing code, search the files that contain `@Test` for `XCTAssert`, `XCTFail`, `XCTUnwrap` and `XCTSkip`.

  | Mode | A failing XCTest check inside a `@Test` |
  |---|---|
  | `none` | Ignored; the test passes |
  | `limited` | A warning, plus a "Replace XCTest API…" warning; the test passes |
  | `complete` | Fails the test, plus the same warning |
  | `strict` | Stops the whole test process with `fatalError` at the first failing check, so tests still running or not yet started report nothing. Use it locally to find failing call sites, not as the only CI signal |

- Which mode a run uses:

  | Run | Mode |
  |---|---|
  | `swift test` | From the package's `swift-tools-version`: `complete` from 6.4, `limited` below |
  | Xcode, through a test plan | The plan's Swift Testing and XCTest Interoperability Mode, `"testInteropMode"` in the `.xctestplan`'s options. A plan without the key (any plan made before the setting existed) runs `limited`; Xcode 27.3's Test Plan template writes `complete` |
  | Xcode, a project scheme with no test plan | `complete` (Xcode 27.3) |
  | `xcodebuild test` on a package with no test plan | `complete`, whatever the tools version (Xcode 27.3): a package below 6.4 can pass in `swift test` and fail here |
  | One run, any of these | `SWIFT_TESTING_XCTEST_INTEROP_MODE=<mode> swift test`, or `TEST_RUNNER_SWIFT_TESTING_XCTEST_INTEROP_MODE=<mode> xcodebuild test …` (the prefix passes the variable to the test runner) |

- In every mode except `none`, `#expect` and `#require` used inside an `XCTestCase` report failures to XCTest.
- A helper that both frameworks call must work in both:
  - It skips with `try Test.cancel("reason")`: XCTest reports the calling method as skipped and Swift Testing
    reports the `@Test` as cancelled. `XCTSkip` thrown inside a `@Test` is just an error there: the test fails
    with "Caught error: XCTSkip(…)", in every mode.
  - It checks with `#expect` and the caller's `SourceLocation` (the location parameters of `makeOrder` in
    [design.md](design.md)), never with `XCTAssert*`. An XCTest check inside a `@Test` fails it only in
    `complete` (`strict` ends the process), and `swift test` prints it as "Issue recorded", without the message or
    the values. `#expect` fails the `@Test` in every mode, prints the expression and each value at the caller's
    line, and reports to XCTest when an `XCTestCase` calls it.

```swift
func requireFixtureServer() throws {
    guard ProcessInfo.processInfo.environment["FIXTURE_SERVER"] != nil else {
        try Test.cancel("FIXTURE_SERVER is not set")
    }
}

func expectPositive(
    _ value: Int,
    fileID: String = #fileID, filePath: String = #filePath, line: Int = #line, column: Int = #column
) {
    #expect(value > 0, "value must be positive",
            sourceLocation: SourceLocation(fileID: fileID, filePath: filePath, line: line, column: column))
}
```

What stays in XCTest:

- `measure(metrics:)` performance tests: launch time, hitches ([ui-tests.md](ui-tests.md)). A `measure` test fails
  only against a baseline: until one is set in Xcode's performance report (Set Baseline, with a Max STDDEV), it
  records its numbers and passes, however much they vary. Run performance tests from a test plan of their own with
  code coverage and sanitizers off, in a scheme that builds for testing in Release with Debug executable off
  ([Writing and running performance
  tests](https://developer.apple.com/documentation/xcode/writing-and-running-performance-tests)). Release is not
  built for testing by default, so `@testable import` fails there ("module … was not compiled for testing"):
  measure through the module's public API.
- UI tests on Xcode 27.0 to 27.2 ([ui-tests.md](ui-tests.md)).
- Checks that code raises an Objective-C exception (`NSException`: KVC, `NSInvalidArgumentException` paths). Write
  them as an Objective-C `XCTestCase` with `XCTAssertThrows` or `XCTAssertThrowsSpecificNamed`. No Swift test can
  catch one in either framework: an exception thrown through a Swift frame is undefined behaviour, and through an
  `async` function it usually ends the test process. Swift code that wraps such an API should turn the exception
  into an `Error` in a small Objective-C shim, and the Swift tests then check the `Error`.

A helper for those XCTest tests takes `file: StaticString = #filePath, line: UInt = #line`, the defaults XCTest's own
assertions declare, and passes them on. Never default `file` to `#file`: in Swift 6 that is the short file ID, and
the compiler warns that a `#file` default is passed to a `#filePath` parameter.

```swift
@MainActor
func waitForList(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertTrue(app.collectionViews.firstMatch.waitForExistence(timeout: 5), file: file, line: line)
}
```

Sources: Apple, [Migrating a test from XCTest](https://developer.apple.com/documentation/testing/migratingfromxctest);
Xcode 27.3's Test Plan template and its description of the interoperability setting; `man xcodebuild`
(`TEST_RUNNER_<VAR>`); the XCTest interface of the 27.3 SDKs (the `file:` and `line:` defaults of `XCTFail` and
`XCTAssert*`).

## `swift test` flags

| Need | Flag |
|---|---|
| Run some tests | `--filter <regex>` (matches suite and test names), `--skip <regex>` |
| Keep attachments | `--attachments-path <existing directory>`; without it none are saved |
| Repeat to find or confirm flakiness | `--maximum-repetitions <n> --repeat-until pass\|fail` (Swift 6.4+) |
| Turn parallelism off globally | `--no-parallel`; also makes `.serialized` meaningless |
| Measure coverage | `--enable-code-coverage` (below) |

- **Run the suite optimized too, before a release**: `swift test -c release`, or `xcodebuild test … -configuration Release
  ENABLE_TESTABILITY=YES` (without the setting, `@testable import` fails in Release). Tests normally run a Debug build, and
  Swift 6.4 has optimizer bugs that only a Release build shows (`concurrency-swift`, `swift-6-4.md`).

`swift test` runs on the host, so a package's tests run on macOS there. To run them on another platform, use
`xcodebuild` with a destination (below). Source: `swift test --help`.

## `xcodebuild test` and destinations

```sh
xcodebuild test -scheme MyApp -destination 'platform=iOS Simulator,name=iPhone 17e'
xcodebuild test -scheme MyApp -destination 'platform=macOS'
xcodebuild test -scheme MyApp -destination 'platform=macOS,variant=Mac Catalyst'
xcodebuild test -scheme MyApp -destination 'platform=tvOS Simulator,name=Apple TV 4K (4th generation) (at 1080p)'
xcodebuild test -scheme MyApp -destination 'platform=watchOS Simulator,name=<watch name>'
xcodebuild test -scheme MyApp -destination 'platform=visionOS Simulator,name=<device name>'
```

- List the exact names with `xcodebuild -showdestinations -scheme <scheme>`; device names change with each
  Xcode. For a Swift package, run from the package directory with the scheme `<PackageName>-Package`
  (see `xcodebuild -list`); a package scheme runs on the iOS simulator and on Mac Catalyst too.
- Platform-only APIs need `#if` guards in targets that build for several platforms: exit tests (macOS, Mac
  Catalyst), image attachment types, UIKit or AppKit fixtures.
- `-only-testing:<Target>/<Suite>/<test>()` and `-skip-testing:` select tests. A raw-identifier name keeps its
  backticks: `` -only-testing:'ET/`zero is allowed`()' `` runs one test, while `ET/zero is allowed` matches
  nothing and the run still prints TEST SUCCEEDED. After filtering, read the "Test run with N tests" line and make
  sure N is what you expected.
- Copy identifiers from `xcodebuild test -enumerate-tests -test-enumeration-style flat -scheme <S> -destination
  <D>`: it lists every test, without running it, in the form `-only-testing` takes, backticks included
  (``ShopTests/PriceTests/`Formats zero`()``).
- `-parallel-testing-enabled NO` (or parallel testing turned off in the scheme or test plan) also runs Swift
  Testing's tests one at a time: four tests of 0.5 s take about 2 s with it and 0.5 s without. The worker-count
  flags set how many test runner processes are spawned.

Source: `xcodebuild -help`.

## Repeating tests to catch flakiness

- Packages: `swift test --filter "<test>" --maximum-repetitions 200 --repeat-until fail` stops at the first
  failure; `--repeat-until pass` retries a failing test to confirm it is intermittent (ST-0024, per-test-case
  repetitions). It is no CI retry: when an early repetition failed and a later one passed, the summary says
  "passed" and `swift test` still exits with status 1.
- Xcode projects: `xcodebuild test -only-testing:<id> -test-iterations 200 -run-tests-until-failure`, or
  `-retry-tests-on-failure` to retry. Retrying in CI hides races; use it to measure, then fix the cause
  ([async-and-isolation.md](async-and-isolation.md)).

## Coverage: what no test reaches

After writing tests for a unit, run them with coverage and read the lines of the code under test that ran 0
times: each is a branch, error path or `precondition` that still needs a case (an exit test for a
`precondition`, [diagnostics.md](diagnostics.md)). Coverage says a line ran, not that a check would catch a bug
there; breaking the code on purpose is still how you prove a test can fail.

- Packages: `swift test --enable-code-coverage`. `swift test --show-codecov-path` prints the JSON report; the
  `default.profdata` next to it gives per-line counts with `xcrun llvm-cov show <test bundle executable under
  .build> -instr-profile <that folder>/default.profdata`, or per file with `llvm-cov report`.
- Xcode projects: `xcodebuild test -enableCodeCoverage YES -resultBundlePath R.xcresult`, then `xcrun xccov view
  --report R.xcresult` (per target, file and function) and `xcrun xccov view --archive --file <absolute path>
  R.xcresult` (per line). Check that the target under test is in the report before you read it.

## Coming in Swift 6.5

Accepted or implemented for Swift 6.5 at the time of writing; use them only once the installed toolchain has them,
and confirm the final API in Apple's documentation or the Testing interface:

- Public `#sourceLocation` macro (ST-0027).
- Built-in `.taskLocal` trait (ST-0026); like any trait that takes a `TaskLocal`, it cannot name one declared in
  the test target ([traits.md](traits.md)).
- Running and skipping tests by tag from the command line (ST-0025).
- Revised `Encodable` attachment interfaces (ST-0028).

Not available: saving attachments only when a test fails (ST-0018, returned for revision).

To check what the installed Xcode has, read the Testing interface, for example
`$(xcode-select -p)/Platforms/iPhoneSimulator.platform/Developer/Library/Frameworks/Testing.framework/Modules/Testing.swiftmodule/arm64-apple-ios-simulator.swiftinterface`,
or the overlays next to it (`_Testing_Foundation`, `_Testing_UIKit`, `_Testing_CoreTransferable`).

See also `async-and-isolation.md`, `diagnostics.md` and Apple's `modernize-tests`, which converts XCTest and
XCUIAutomation suites to Swift Testing.
