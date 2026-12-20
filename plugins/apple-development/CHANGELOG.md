# Changelog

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
