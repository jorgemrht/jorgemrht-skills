# Testing accessibility

Read this to set up previews, Simulator settings, Accessibility Inspector, audits in UI tests, VoiceOver tests or
a manual pass on a device.

## What to test

- Start from the main tasks on each screen (first launch, sign in, empty list, full list, editing, settings),
  then run each task with each setting and each assistive technology (Apple's *Performing accessibility testing
  for your app*, https://developer.apple.com/documentation/accessibility/performing-accessibility-testing-for-your-app).
- Automatic checks find a part of the problems; Apple says that clearing every audit issue does not guarantee an
  accessible app.

## Previews

```swift
#Preview("Largest text") {
    OrderRow(order: .sample)
        .environment(\.dynamicTypeSize, .accessibility5)
}

#Preview("Dark, bold, cross-fade") {
    OrderRow(order: .sample)
        .environment(\.colorScheme, .dark)
        .environment(\.legibilityWeight, .bold)
        .environment(\.accessibilityPrefersCrossFadeTransitions, true)
}

#Preview(traits: .assistiveAccess) {
    AssistiveAccessContentView()
}
```

- `colorSchemeContrast`, `accessibilityReduceMotion`, `accessibilityShowBorders` and most other accessibility
  environment values are read-only (27.3 SwiftUICore interface). Check contrast and control borders with the
  canvas Contrast and Control Borders Variants ([Interacting with previews in the canvas](https://developer.apple.com/documentation/xcode/interacting-with-previews-in-the-canvas)),
  and the others, Reduce Motion included, with Simulator settings or Accessibility Inspector.

## Simulator settings (`simctl ui`)

`xcrun simctl ui <device> <option>` reads or sets three settings (Xcode 27.2 `simctl help ui`):

```sh
xcrun simctl ui booted appearance dark
xcrun simctl ui booted increase_contrast enabled
xcrun simctl ui booted content_size accessibility-extra-extra-extra-large   # or increment / decrement
```

- A runtime that lacks a setting answers `unsupported`.
- Other settings (Reduce Motion, Bold Text, Show Borders, Differentiate Without Color) are in the simulator's
  Settings app or in Accessibility Inspector's Settings pane.

## Accessibility Inspector

Xcode › Open Developer Tool › Accessibility Inspector
(https://developer.apple.com/documentation/accessibility/performing-accessibility-audits-for-your-app):

- choose the simulator, device or Mac app in the target menu;
- **Audits**: run an audit on every screen and state; each issue has an explanation, a highlight, a screenshot and
  a fix suggestion; File › Save Audit Report As… exports HTML;
- **Inspection**: check each element's label, value, traits, hint and frame;
- **Settings**: toggle display settings and text size while the app runs.

**iPhone Duo.** In Device Hub, VoiceOver and the Inspector cannot read the iPhone Duo simulator's screen: a known issue
of Xcode 27.2
([release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes), Device Hub)
that the 27.3 notes do not list as fixed. UI tests can: with Xcode 27.3, queries and `performAccessibilityAudit()` work
closed, half open and flat. Check contrast by hand on the inner display, where the audit missed a failure that it
reported on the outer one. For VoiceOver use a device, or another iPhone simulator for what does not depend on the fold;
in the reply, never report a Duo check that the tools could not make.

Audit types per platform (the Inspector and `XCUIAccessibilityAuditType` share them):

| Type | iOS, iPadOS, watchOS, tvOS | macOS |
|---|---|---|
| Element description (`sufficientElementDescription`) | yes | yes |
| Hit region (`hitRegion`) | yes | yes |
| Contrast (`contrast`) | yes | yes |
| Element detection (`elementDetection`) | yes | yes |
| Dynamic Type (`dynamicType`) | yes | no |
| Clipped text (`textClipped`) | yes | no |
| Traits (`trait`) | yes | no |
| Parent/child (`parentChild`) | no | yes |
| Action (`action`) | no | yes |

visionOS and Mac Catalyst: see [platforms.md](platforms.md) for which types compile.

## Audits in UI tests

`XCUIApplication.performAccessibilityAudit(for:_:)` audits the current screen the way the Inspector does and
records each issue it finds as a test failure
(https://developer.apple.com/documentation/xcuiautomation/xcuiapplication/performaccessibilityaudit(for:_:);
`XCUIApplication.h`). It is `@MainActor` and throws. Pick the test framework by the Xcode version
(`xcodebuild -version`):

| Xcode | Write UI tests and audits in |
|---|---|
| 27.3 or later | Swift Testing: `import Testing` and `XCUIAutomation`, a `@MainActor` suite that launches the app in `init()` ([Xcode 27.3 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_3-release-notes): UI tests with Swift Testing and `XCUIAutomation`; its UI test template offers both) |
| 27.0 to 27.2 | `XCTestCase` |

Moving existing XCTest UI tests to Swift Testing is Apple's `modernize-tests`; follow testing-swift for how the
suite is organised and concurrency-swift for isolation. This file adds only what is particular to audits.

```swift
import Testing
import XCUIAutomation

@MainActor
struct OrdersAccessibilityTests {
    let app = XCUIApplication()

    init() {
        app.launch()
    }

    @Test func `Orders screen passes the accessibility audit`() throws {
        defer { app.terminate() }            // or the next test's app dies as it starts (testing-swift)
        app.buttons["Orders"].tap()
        try app.performAccessibilityAudit()

        app.buttons["Filter"].tap()          // the same screen in another state
        try app.performAccessibilityAudit()
    }
}
```

- Audit every screen and every state that changes what is shown: empty, loaded, error, editing, a sheet open.
  An audit sees only what is on screen now.
- Without a project to run against, do not build a stand-in app to run a test (building and running one takes
  the better part of an hour); say instead what only a run can show (whether a confirmation is a sheet or a
  popover on iPhone, which element an audit issue names) and how the test copes with either.
- Swift Testing has no `continueAfterFailure`. In a `@Test`, one audit call reports every issue it finds, and a failed
  XCUIAutomation call (a missing element) records an issue but does not end the test (Xcode 27.3, iOS simulator): guard
  the steps that depend on an element with `try #require(element.waitForExistence(timeout: 5))`. After such a failure
  xcodebuild restarts the runner and may run later tests again, so tests must not depend on order or on global state. To
  put the element's identifier in the report, collect the issues in the handler and record them yourself:

```swift
var issues: [String] = []
try app.performAccessibilityAudit { issue in
    issues.append("\(issue.compactDescription) [\(issue.element?.identifier ?? "no identifier")]")
    return true                                   // handled here: the audit records nothing itself
}
#expect(issues.isEmpty, "\(issues.joined(separator: "\n"))")
```

- In an `XCTestCase` (Xcode 27.0 to 27.2), keep `continueAfterFailure = true` while auditing. The XCTest UI test
  template sets it to `false` in `setUpWithError()`, and then the test stops at the first issue, so a run reports
  one issue at a time:

```swift
import XCTest

final class OrdersAccessibilityTests: XCTestCase {
    @MainActor
    func testOrdersScreenPassesAccessibilityAudit() throws {
        continueAfterFailure = true   // report every issue, not just the first
        let app = XCUIApplication()
        app.launch()

        app.buttons["Orders"].tap()
        try app.performAccessibilityAudit()
    }
}
```

- Query a confirmation dialog's buttons with `.firstMatch`: on iOS a dialog button can appear twice, nested, in
  the element tree, and then `app.buttons["Sign Out"]` matches two elements. Wait for the dialog to finish
  appearing before you audit it.
- Run the suite again with dark appearance, Increase Contrast and the largest text, set with `simctl ui` before
  `xcodebuild test`.
- Type-check a UI test in the UI test target's settings, not the app's: the Xcode 27 template sets default
  isolation `MainActor` on the app target only, and under `-default-isolation MainActor` an `XCTestCase` subclass
  does not compile (its initializers clash with the nonisolated ones of `XCTestCase`). Drop that flag from the
  type-check command and add `-F` and `-I` for the platform's `Developer/Library/Frameworks` and
  `Developer/usr/lib`; for Swift Testing also `-plugin-path <toolchain>/usr/lib/swift/host/plugins/testing`.

### Long lists, page by page

An audit sees only the rows on screen, so audit a long list one page at a time. Move it with a drag that does not
fling: `XCUICoordinate.press(forDuration:thenDragTo:withVelocity:thenHoldForDuration:)` with a short hold before
release, over less than a screen so the pages overlap. `swipeUp()` flings: the list keeps moving after the
gesture, and the rows it passes between two audits are never audited.

- On macOS that drag is a Touch Bar interaction (its documentation page): scroll with `scroll(byDeltaX:deltaY:)`,
  which scrolls by the number of pixels you pass
  ([its page](https://developer.apple.com/documentation/xcuiautomation/xcuicoordinate/scroll(bydeltax:deltay:))).
  The page does not say which sign of `deltaY` moves toward the end: check it on the first page.
- `scroll(byDeltaX:deltaY:)` sends a trackpad scroll, which iPhone does not take
  (https://developer.apple.com/forums/thread/705305); on iOS use the drag. Both calls are declared for iOS and
  macOS in the 27.2 `XCUICoordinate.h`.

```swift
struct LastRowNotReached: Error {}

/// Audits a long list one page at a time; each move covers less than a screen, so pages overlap.
@MainActor
func auditPageByPage(_ list: XCUIElement, in app: XCUIApplication, until lastRow: XCUIElement,
                     maxPages: Int = 30) throws {
    for _ in 0..<maxPages {
        try app.performAccessibilityAudit()
        if lastRow.exists && lastRow.isHittable { return }
        #if os(macOS)
        // Pixel-precise; Apple does not document the sign: if the list moves up, flip it.
        list.scroll(byDeltaX: 0, deltaY: -list.frame.height * 0.6)
        #else
        // A slow drag with a hold before release stops where the finger stops; swipeUp() would fling.
        let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        let end = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        #endif
    }
    throw LastRowNotReached()   // a thrown error fails the test in Swift Testing and in XCTest
}
```

Call it from a test (in an `XCTestCase`, with `continueAfterFailure = true`), for example on iOS
`try auditPageByPage(app.collectionViews.firstMatch, in: app, until: app.staticTexts["Zucchini bread"])`.

### Filtering a known issue

| If … | Return from the handler … |
|---|---|
| The issue is a known, tracked one you handle yourself | `true`: it is then not recorded (`XCUIApplication.h`) |
| Anything else | `false`, so the audit records it |

Filter as narrowly as possible:

```swift
try app.performAccessibilityAudit(for: [.contrast, .hitRegion]) { issue in
    // Logo artwork is decorative and fixed by the brand guide; tracked in #123.
    issue.auditType == .contrast && issue.element?.identifier == "brandLogo"
}
```

- Each issue has `auditType`, `element`, `compactDescription` and `detailedDescription`; a filter that returns
  `true` for every issue hides real problems.

## VoiceOver in UI tests: `XCUIVoiceOverService` (27)

From the 27 releases, `XCUIDevice.shared.voiceOverService` drives VoiceOver in a UI test: `enable()`,
`disable()`, `isEnabled`, `moveForward()`, `moveBackward()`, `currentSpeech()`, and on iOS and macOS `moveIn()` and
`moveOut()` for containers. Each move returns an `Output` whose `utterance` is what VoiceOver says
(https://developer.apple.com/documentation/xcuiautomation/xcuivoiceoverservice; `XCUIVoiceOverService.h` and
`XCUIVoiceOverOutput.h` in the 27.2 SDKs). The class is `@MainActor`; the SDK header does not mark it beta.

```swift
@Test func `Checkout reads in order`() throws {   // in a @MainActor suite that launches the app
    defer { app.terminate() }
    app.buttons["Checkout"].tap()

    let voiceOver = XCUIDevice.shared.voiceOverService
    try voiceOver.enable()
    defer { try? voiceOver.disable() }

    var spoken: [String] = []
    for _ in 0..<4 {
        spoken.append(try voiceOver.moveForward().utterance)
    }
    #expect(spoken[0].contains("Checkout"))
    #expect(spoken[1].contains("Total"))
    #expect(spoken.filter { $0.contains("Pay") }.count == 1)
}
```

- On Xcode 27.0 to 27.2, write the same test as an `XCTestCase` method with `XCTAssert…`.

- Use it for what audits cannot see: reading order, double reading, what a control says after a state change,
  where focus lands after a sheet closes.
- Apple does not document the exact wording of an utterance (traits, punctuation). Print the utterances once,
  then assert on the stable parts with `contains`.
- It runs in the iOS 27.3 simulator, although Apple's testing article says VoiceOver is not available there. Utterances
  come in the simulator's language, so fix the language before asserting on a trait. `moveIn()` and `moveOut()` need the
  Groups navigation style.
- Turn it off in a `defer`. After an interrupted run it can stay on and make the next suite fail: check it first.

## Manual passes on a device

Apple says VoiceOver, Voice Control, Switch Control and Assistive Access are not available in Simulator; what does run
there is VoiceOver driven by `XCUIVoiceOverService` (above). One setting or technology at a time, through the main tasks
(Apple's testing article):

- **Settings** (Settings › Accessibility): Bold Text, Larger Accessibility Sizes, Button Shapes / Show Borders,
  On/Off Labels, Reduce Transparency, Increase Contrast, Differentiate Without Color, Color Filters, Reduce
  Motion, Dim Flashing Lights.
- **Media** (apps with audio or video): Audio Descriptions, Subtitles & Captioning › Closed Captions + SDH and
  Show Audio Transcriptions.
- **VoiceOver**: with the screen curtain on (three-finger triple tap). Every task possible, every element
  announced with the right name and state, order logical. Set up the Accessibility Shortcut first to turn it off.
- **Voice Control**: "Show names", "Show numbers", "Tap …"; every control reachable by voice.
- **Switch Control**: every task reachable with switches.
- **Full Keyboard Access** (iOS, iPadOS, macOS, visionOS): Tab through every control, activate everything.
- **Assistive Access** (iOS, iPadOS): see [assistive-access.md](assistive-access.md).
- Per platform: on macOS, VoiceOver with Command-F5; on tvOS, the remote alone; on visionOS, Pointer Control and
  Zoom; see [platforms.md](platforms.md).

## Reading the accessibility tree from an agent

- Apple's `device-interaction` skill captures the running app's UI hierarchy
  (element types, labels, frames, hit points) on the run destination; Apple runs it in a subagent. Use it to
  confirm labels, frames and that hidden controls are gone, to look for truncated or overlapping text at large
  sizes, and quote what you read as evidence in the audit.

See also `audit-checklist.md`, `platforms.md`, `testing-swift` and `concurrency-swift`.
