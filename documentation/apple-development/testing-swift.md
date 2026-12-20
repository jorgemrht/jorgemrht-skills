# Testing Swift

![Testing Swift](images/testing-swift.jpg)

`testing-swift`, part of [Apple Development](README.md).

```bash
npx skills add jorgemrht/jorgemrht-skills --skill testing-swift
```

## What it does

It adds test design to Swift Testing: tests that catch bugs, expected values written by hand, `@MainActor` only
where a test needs it, and proof that each test can fail. It compiles and runs the tests it writes, and covers UI
tests with XCUIAutomation and accessibility audits. Moving an XCTest suite to Swift Testing is Apple's
`modernize-tests`.

## When it loads

When a Swift test is written, reviewed or fixed, when tests are slow, serial or flaky, or when a test fails to
compile with "main actor-isolated … in a synchronous nonisolated context", even if you only say "add tests" or
"this test is red". To call it by name: `$testing-swift` in Codex, `/apple-development:testing-swift` in Claude
Code.

| You ask … | The skill makes sure … |
|---|---|
| Add tests for this formatter | every expected value is a literal, each test is named as a sentence, and parameterized cases pair inputs and outputs explicitly |
| Review these parameterized tests | it flags `zip`, which stops at the shorter collection and drops cases without a word |
| "Main actor-isolated initializer … in a synchronous nonisolated context" | `@MainActor` on the suite, or a `nonisolated` type when it may change the code |
| Why do my tests run one at a time? | it looks at the isolation of the code and of the test target, not at `.serialized` |
| This test is flaky | it awaits the work instead of sleeping, and uses `confirmation` only for events |
| A UI test with an accessibility audit | the audit reports every issue instead of stopping at the first one |

## Key ideas

**Write the expected value by hand.** `#expect(format(250) == "$2.50")` is a claim about the world; an expected
value computed the way the code computes it repeats the bug on both sides.

**`@MainActor` only where it is needed.** Swift Testing runs tests in parallel. In an app target from the Xcode
template every type is main-actor code unless marked `nonisolated`, so the skill reads the default isolation of the
module under test and of the test target before writing a suite, and never sets `MainActor` default isolation on
the test target, which runs its synchronous tests on the main thread one at a time.

**Prove the test can fail.** Before it is done, the skill breaks the code under test once, sees the test go red,
and restores it. Checks that cannot fail, such as a stub's configured value read back, are removed.

**A test is done when every line is true.** The skill goes through an eleven-point list for every test it writes
or touches: a name that says the condition and the outcome, one behaviour, hand-written expected values, explicit
pairs, no branch that mirrors production, `#require` for preconditions, a seen failure, fresh state, the right
isolation, awaited async work and readable failures.

## What it covers

| Reference | Read when |
|---|---|
| [design](../../plugins/apple-development/skills/testing-swift/references/design.md) | Writing or reviewing any test: what to test, names, `#expect` and `#require`, errors, fixtures, test doubles |
| [parameterized](../../plugins/apple-development/skills/testing-swift/references/parameterized.md) | One behaviour that must hold for several inputs: `@Test(arguments:)`, `allCases`, shared argument lists |
| [traits](../../plugins/apple-development/skills/testing-swift/references/traits.md) | Tags, bug links, conditions, time limits, serial order, scoping traits, known issues |
| [async-and-isolation](../../plugins/apple-development/skills/testing-swift/references/async-and-isolation.md) | Shared state, `@MainActor`, slow, serial or flaky tests, async code, `confirmation`, clocks |
| [diagnostics](../../plugins/apple-development/skills/testing-swift/references/diagnostics.md) | Readable failures, attachments, golden files, exit tests, platform limits |
| [ui-tests](../../plugins/apple-development/skills/testing-swift/references/ui-tests.md) | UI tests, launch state, waiting, accessibility audits, VoiceOver, the tvOS remote |
| [interop-and-tools](../../plugins/apple-development/skills/testing-swift/references/interop-and-tools.md) | XCTest in the same target, `swift test` and `xcodebuild test` flags, repeating flaky tests |

## With Apple's skills

| For … | Apple's skill |
|---|---|
| Moving an XCTest suite to Swift Testing | `modernize-tests` |
| Testing App Intents | `app-intents-whats-new-27` |
| Profiling a slow test or the code under it | `xctrace` |
| Checking an app by hand on a simulator | `device-interaction` |

## Common questions

**Why not just add `.serialized` when tests share state?**
It orders only the tests inside its suite and hides the shared state. The skill gives each test fresh state:
suites are `struct`s, and clocks, dates, `UserDefaults` and directories are injected.

**Will it change my production code?**
Asked for tests, it writes tests. When a test can only be written well against a small API change, such as an
`async refresh()` to await instead of sleeping, it writes the test against that API and says the change is
required. Other improvements are suggested in the answer.

**Can it run tests without my project?**
Unit tests yes: it builds a throwaway package with the code under test and the app's default isolation. UI tests
need the app itself, so without the project it type-checks them for each platform and stops there.
