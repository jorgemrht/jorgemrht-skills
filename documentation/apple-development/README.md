# Apple Development

![Apple Development](images/apple-development.jpg)

Six skills for building and shipping apps on Apple platforms 27 with Xcode 27 and Swift 6.4. They load by themselves when a task
matches them, and each one adds what Apple's own agent skills leave out, so they work together with Apple's skills:
export those from Xcode too ([Apple's skills they complement](#apples-skills-they-complement)).

| Skill | What it covers | Loads when |
|---|---|---|
| [Interface SwiftUI](interface-swiftui.md) | SwiftUI 27 views, Liquid Glass, toolbars, sheets, shapes, layout, platforms, foldables, localization | A SwiftUI view is written, reviewed or refactored |
| [Concurrency Swift](concurrency-swift.md) | Swift 6.4 concurrency: settings, isolation, `Sendable`, actors, `Mutex`, tasks, cancellation, bridging, diagnostics | Async code is written or reviewed, a target moves to Swift 6, or a data-race error appears |
| [Testing Swift](testing-swift.md) | Swift Testing design: expected values, parameterized cases, traits, isolation, async tests, UI tests | A test is written, reviewed or fixed, or tests are slow, serial or flaky |
| [Accessibility SwiftUI](accessibility-swiftui.md) | VoiceOver, Voice Control, Switch Control, keyboard, hit regions, Dynamic Type, display settings, audits, accessibility tests | A SwiftUI view or control is written or reviewed, even when nobody says accessibility |
| [Performance Swift](performance-swift.md) | Copies, repeated lookups, allocations, `~Copyable` types, `UniqueArray`, `Ref`, `Span`, `InlineArray`, binary data without unsafe pointers | Swift code is slow or allocates too much, one of those types is chosen, or a lifetime or ownership error appears |
| [Review App Store](review-appstore.md) | App Review Guidelines, upload checks, privacy manifests, purchases, account deletion, review notes, rejections | An app is prepared for TestFlight or the App Store, or App Review sends a message |

## Install

All six, for every project:

```bash
npx skills add jorgemrht/jorgemrht-skills -g
```

One of them:

```bash
npx skills add jorgemrht/jorgemrht-skills --skill testing-swift
```

As a plugin that updates itself, in Claude Code:

```text
/plugin marketplace add jorgemrht/jorgemrht-skills
/plugin install apple-development@jorgemrht-skills
```

Codex, Cursor and project-wide setup are in the [main README](../../README.md#install-as-a-plugin).

## How they work together

The skills split the work by topic and point to each other, so a task usually loads one or two of them:

- **A new screen** loads Interface SwiftUI and Accessibility SwiftUI: the first decides the APIs and the layout, the
  second makes the first draft accessible.
- **A data-race error in a view model** loads Concurrency Swift; the tests for that view model load Testing Swift.
- **Slow tests after setting `MainActor` default isolation** sit between Concurrency Swift and Testing Swift; both
  give the same answer: no default isolation on the test target, and `nonisolated` pure types.
- **Slow code on the main thread** loads Performance Swift to remove the work, and Concurrency Swift when what is left has to
  move off the main actor.
- **Before a submission**, Review App Store finds what would be rejected and sends the interface, accessibility and test
  fixes to the other skills.
- **An accessibility UI test** loads Accessibility SwiftUI for what to check and Testing Swift for how to write it.

## What all six do

- **Start from the target's settings.** Deployment target, language mode, default isolation and upcoming features
  decide what compiles. With no project to read, the skills write for an app target from the Xcode 27 template moved
  to the Swift 6 mode: default isolation `MainActor`, Approachable Concurrency on.
- **Follow Apple first.** When sources disagree, the SDK's `.swiftinterface` files and the compiler win, then
  Apple's documentation and the Human Interface Guidelines, then Apple's skills, then these skills.
- **Do what was asked and invent nothing.** They write the files the request names, keep what you showed of a file
  and leave a clearly named placeholder for a value they cannot know.
- **Compile before answering.** They build the project when there is one; otherwise they type-check the code with
  the target's settings for each platform, and say what they checked and what they did not run.

## Apple's skills they complement

These skills are a complement to Apple's agent skills, not a replacement: where Apple's skill teaches a topic, these
skills send the agent to it and do not repeat it. Apple ships its skills inside Xcode 27; export them to the folder
your agent reads skills from, for example Claude Code's:

```bash
xcrun agent skills export --output-dir ~/.claude/skills
```

Run it again with `--replace-existing` after each Xcode update. Without Apple's skills, the topics in the first column
below go uncovered.

| Apple's skill | What it covers | Added to by |
|---|---|---|
| `swiftui-specialist` | View structure, data flow, `@Observable`, environment, `ForEach` identity, animation, localization basics | Interface SwiftUI, Accessibility SwiftUI |
| `swiftui-whats-new-27` | What is new in SwiftUI 27: `@State` macro errors, `reorderable()`, swipe actions outside `List`, toolbar overflow | Interface SwiftUI, which corrects its `toolbarMinimizeBehavior` to the SDK's `toolbarMinimizationBehavior(_:for:)` |
| `modernize-tests` | Moving an XCTest suite to Swift Testing | Testing Swift, which leaves migration to it |
| `app-resizability` | Windows, scenes and resizing, iPhone Duo | Interface SwiftUI, for the SwiftUI 27.1 foldable APIs |
| `audit-xcode-security-settings` | Security build settings | Review App Store, which leaves them to it |
| `app-intents-specialist` | App Intents | Concurrency Swift, for the isolation of `perform()` |
| `device-interaction`, `xctrace` | Checking an app on a simulator; profiling | All of them point to these when they need them |

## What you need

Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs, for apps whose deployment target is 27 on every Apple
platform: iOS, iPadOS, macOS, watchOS, tvOS, visionOS and Mac Catalyst, and Apple's agent skills exported from Xcode
(above). The skills use the 26 and 27 APIs directly
and give no `#available` checks or fallbacks for older systems; below 27 they say the target is out of scope.

## How they are checked

Each skill carries test cases in its `evals/` folder, in the format `claude plugin eval` reads: a prompt, the files
it needs and the assertions a good answer meets. The facts in the skills were checked against the Xcode 27.3 SDKs,
Swift 6.4.4, Apple's documentation and the Swift Evolution proposals; the
[changelog](../../plugins/apple-development/CHANGELOG.md) lists what each version checked.
