# Changelog

## 1.1.0

Checked in December 2026 against:
- the version 27.3 SDK interfaces of Xcode 27.3 and Swift 6.4.4, compiling every example on each platform it claims;
- the App Review Guidelines of October 16, 2026, Upcoming Requirements and Apple's documentation for uploads, privacy
  manifests and StoreKit;
- the 26 Swift Evolution proposals implemented in Swift 6.4;
- runs on the iOS (iPhone Duo included), tvOS, watchOS and visionOS 27.3 simulators and macOS for behaviour
  the documentation does not state.

### Added
- `review-appstore`: App Store review readiness. Audits the project and the built app against Apple's current guidelines
  and upload checks, reports blockers and warnings with evidence, fixes what the user approves, writes review notes, and
  answers rejections and appeals.
- `performance-swift`: speed and memory of Swift code. Measuring in Release, accidental copies and repeated lookups, then
  the ownership and memory types of Swift 6.4 (`UniqueArray`, `UniqueBox`, `Ref`, `MutableRef`, `Span`, `Iterable`,
  `withTemporaryAllocation`, `isTriviallyIdentical(to:)`, `borrow` and `mutate` accessors), with what the 6.4.4 compiler
  does not accept yet.
- `interface-swiftui`: a tab app with a sidebar on iPhone Duo, by posture, and why each tab needs its own
  `NavigationStack`; `some View?` without parentheses (SE-0521).
- `concurrency-swift`: correct code that the Swift 6.4.4 compiler breaks, each case reproduced, with the shape that avoids
  it: a task that returns from both `do` and `catch` loses its result in Release, an `async rethrows` wrapper that never
  resumes, an `async` protocol-extension overload that crashes across modules, and a property of a `~Copyable`
  struct used after a `consuming` call.
- `interface-swiftui`: behaviour measured on the 27.3 simulators and macOS: glass buttons and frames, lazy rows built before
  they appear, `LazyHStack` height, `List` rows and endless animations, window frames of a `WindowGroup` with no `id`,
  presenters under a sheet, transactions into representables, slider ticks, and tracking the open row of `swipeActions`.
- `testing-swift`: running the suite in Release before shipping, UI tests on an unattended Mac with macOS 27.3, and the
  test plan's setting for app crashes.
- `testing-swift`: SwiftData containers in tests (CloudKit rules, migration errors) and `xcodebuild` time limits for a test
  that hangs. `concurrency-swift`: cancelling a task that waits in a `NetworkConnection` cancels the connection.
- `accessibility-swiftui`: the modifier order the Digital Crown needs, how Swift Charts groups marks, and gesture views that
  do not answer the keyboard. `interface-swiftui`: what an `ImageRenderer` image does not show.
- `interface-swiftui`: touch on a Mac (Human Interface Guidelines of October 28, 2026), the outer display of iPhone Duo
  while filming (`CameraCaptureAccessory`), and Full Disk Access in macOS 27.3.

### Fixed
- `interface-swiftui`: iPhone Duo measured on the iOS 27.3 simulator. Two toolbar groups need a `ToolbarSpacer(.fixed)`
  to be drawn apart, an inactive fold keeps its frame, the two-pane and grid examples no longer lose a pane or a column in
  Split View, a sheet on the closed device in landscape stays a card, and the example that tells which half a window
  is on no longer answers "left" for a full-screen window in portrait.
- `interface-swiftui`: which `@State` a conditional modifier resets (the children's, not the view's own), and `opacity`
  is not `disabled`.
- `concurrency-swift`: a hand-written `Encodable`, `Comparable` or `CustomStringConvertible` conformance in a plain
  extension of a `nonisolated` type is a silent data race, and a cancelled `messages(of:for:)` loop can hang:
  the form that always ends feeds an `AsyncStream` from an observer.
- `testing-swift`, `accessibility-swiftui`: the UI test examples close the app at the end of each test; without that the
  second test of a Swift Testing suite fails on the Xcode 27.3 simulators. A failed automation call does not end the test.
- `accessibility-swiftui`: `opacity(0)` does take a control out of the accessibility tree, a tinted prominent button keeps
  its white symbol in Dark with Increase Contrast, and the escape action does not answer the Escape key on macOS;
  the 3:1 contrast for icons is a WCAG figure, not one from the HIG.
- `accessibility-swiftui`, `interface-swiftui`: on visionOS, a control revealed by a hover effect never appears without
  `hoverEffectGroup()` on its row.
- `accessibility-swiftui`: UI tests and accessibility audits do work on the iPhone Duo simulator; VoiceOver and
  Accessibility Inspector do not. The vertical bar never gets a background of its own.
- `interface-swiftui`: `.searchable` goes inside the search tab, since on the `TabView` the field shows in every tab;
  `fullScreenCover(item:)` does not call `onDismiss` when its item is replaced and keeps the old state; `appearsActive`
  also varies on iPad.

### Changed
- Test cases: six new ones for the four existing skills and six for the two new ones, and graders that read the whole reply or the file it
  wrote, instead of an excerpt of the session. Where the sandbox cannot build SwiftUI, they check that the compiler ran and
  that the reply says what it compiled.
- `concurrency-swift`: module selectors (`_Concurrency::Task`), for an app with its own type named `Task`.
- `concurrency-swift`: build settings are also read from the JSON `.xcproj` file, the default since Xcode 27.2.
- `concurrency-swift`: task cancellation scopes (SE-0568) are accepted, and file-level isolation defaults (SE-0478) join the
  list of what is not in Swift 6.4 yet.

## 1.0.0

Checked in December 2026 against:
- the version 27.3 SDK interfaces (`.swiftinterface` files and headers) of Xcode 27.3, and Swift 6.4.4;
- Apple's documentation, Human Interface Guidelines, and the skills Apple ships with Xcode 27 (`swiftui-specialist`,
  `swiftui-whats-new-27`, `modernize-tests`, `app-intents-specialist`, `app-resizability`, `device-interaction`,
  `xctrace`);
- the Swift Evolution and Swift Testing proposals the skills cite;
- runs on the iOS 27.2 simulator and macOS for behaviour the documentation does not state.

Evaluated with Anthropic's Skill Creator on twelve cases, three per skill, against the same model without the skills.

Updated in December 2026 against the Xcode 27.3 skills Apple ships (including the ones Xcode keeps for localization
and translation), with every added rule checked against the 27.3 SDK interfaces or Apple's documentation, and every
added example compiled for each platform it claims.

### Added
- `interface-swiftui`: SwiftUI on Apple platforms 27 beyond Apple's skills. Liquid Glass, toolbars by meaning and
  `toolbarMinimizationBehavior(_:for:)`, tab views, sheets that do not lose unsaved edits, `safeAreaBar` and scroll
  edge effects, `ConcentricRectangle` and other shapes, off-switches for conditional modifiers, adaptive layout and
  platform differences, foldables (`ArrangementView`, reserved regions, the vertical bar), drag containers, and
  localizing a screen with String Catalogs and generated symbols; search; menus, context menus and menu bar commands; text fields, rich
  text editing and self-updating time; scroll position, visible rows, paging and load more; shaders and graphics
  effects; and the `nonisolated` value and ID types that geometry, scroll, reorder and drag APIs need.
- `concurrency-swift`: Swift concurrency in Swift 6.4. Reading the target's language mode, default isolation and
  upcoming features first; what the Swift 6 mode does by default and what needs a setting; where async code runs;
  `Sendable` and conformances under `MainActor` default isolation; actors and `Mutex`; cancellation and shields;
  bridging callbacks, delegates and notifications; diagnostics with their fixes; and a policy for escape hatches.
- `testing-swift`: Swift Testing design. Literal expected values and parameterized cases, `#expect` and `#require`,
  traits, fresh state and parallel runs, isolation of test suites under `MainActor` default isolation, async code and
  confirmations, readable failures, golden files, exit tests, UI tests with XCUIAutomation, and running tests.
- `accessibility-swiftui`: accessibility in every SwiftUI view. Labels, values, traits, actions and custom controls,
  hit regions per platform, Dynamic Type, contrast and display settings, focus and announcements, Assistive Access,
  audits with severity and evidence, and accessibility UI tests.
- Requirements, stated in each skill's `compatibility` field: Xcode 27 or later, Swift 6.4 or later and the version 27
  SDKs, with no fallbacks for older systems.
- Plugin manifests for Claude Code, Codex and Cursor, and marketplaces for Claude Code and Codex.
- Test cases for `claude plugin eval` in each skill's `evals/` folder.
