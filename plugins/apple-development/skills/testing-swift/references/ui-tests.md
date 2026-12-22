# UI tests

Read when a flow can only be checked by launching the app: UI tests with XCUIAutomation, which framework to write
them in, launch and device state, waiting, a hinge, hitches, accessibility audits, VoiceOver, the tvOS remote,
languages.

## When a UI test is worth it

UI tests launch the real app in another process and drive it like a person: slow, and the first to break when
the layout changes. Keep logic in unit tests and use UI tests for a few flows only they can reach: launch,
navigation across screens, system alerts and permissions, multi-app interactions, accessibility of whole
screens.

## Platforms

- UI tests run on iOS, macOS, tvOS and watchOS; iPad apps use the iOS one.
- UI testing is not available to apps built with the visionOS SDK; iPhone and iPad apps running on visionOS
  can still be UI tested (Apple's [XCUIAutomation](https://developer.apple.com/documentation/xcuiautomation)
  overview). The visionOS simulator SDK still ships an XCUIAutomation interface, so a UI test that type-checks
  there proves nothing.
- tvOS has no touches: move focus with `XCUIRemote.shared.press(.down)` (and `.select`, `.menu`, the other
  remote buttons), then check `hasFocus` on the element.
- Run each platform on its own destination ([interop-and-tools.md](interop-and-tools.md)).

Sources: Apple's XCUIAutomation overview and the XCUIAutomation headers of the version 27 SDKs.

## Swift Testing or XCTest for UI tests

Pick the test framework by the Xcode version (`xcodebuild -version`): Swift Testing UI tests arrived in Xcode 27.3
([release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_3-release-notes)), whose
UI Testing Bundle template offers XCTest or Swift Testing under Testing System.

| Xcode | Write UI tests in |
|---|---|
| 27.3 or later | Swift Testing: `import Testing` and `XCUIAutomation`, a `@MainActor` suite that launches the app in `init()` (XCUIAutomation's API is main-actor isolated), `@Test` functions, `#expect`/`#require`, as Apple's [Recording UI automation for testing](https://developer.apple.com/documentation/xcuiautomation/recording-ui-automation-for-testing) shows |
| 27.0 to 27.2 | `XCTestCase` |
| any version, for a measurement with `measure(metrics:)` (launch time, hitches) | XCTest: Swift Testing has no `measure` ("Hitches while scrolling" below). To find out why something is slow, profile with Apple's `xctrace` |

Converting existing XCTest UI tests to Swift Testing is Apple's `modernize-tests`, which also covers how Swift
Testing runs UI tests and what a failed automation call does. The design rules below apply to both frameworks.

```swift
import Testing
import UIKit
import XCUIAutomation

@MainActor
struct CheckoutFlowTests {
    let app = XCUIApplication()

    init() {
        app.launchArguments += ["-ui-testing"]
        app.launchEnvironment["STORE"] = "in-memory"
        app.launch()
    }

    @Test func `Paying with an empty cart shows the empty-cart message`() throws {
        defer { app.terminate() }   // or the next test's app dies as it starts
        let pay = app.buttons["checkout.pay"]
        try #require(pay.waitForExistence(timeout: 5))
        pay.tap()
        #expect(app.staticTexts["checkout.emptyCartMessage"].waitForExistence(timeout: 5))
        #expect(pay.wait(for: \.isEnabled, toEqual: false, timeout: 2))
        Attachment.record(app.screenshot().image, named: "empty-cart", as: .png)
    }
}
```

`import UIKit` is what makes `UIImage` attachable ([diagnostics.md](diagnostics.md)); on macOS import AppKit.

- **End every Swift Testing UI test in the target with `defer { app.terminate() }`.** On the Xcode 27.3 simulators, when a
  test leaves the app running, the next one fails because its app dies as it starts: the second test of a suite failed in
  every run, launched in `init()` or in the test, and never with the app closed. One suite that leaves it running can also
  fail a later suite that closes it. `terminate()` before `launch()` does not help; `XCTestCase` is not affected.
  In a suite written as a `final class`, one `isolated deinit { app.terminate() }` does it for every test.
- Decide inside the test whether the device can run it, and call `try Test.cancel("reason")` when it cannot (the
  hinge example below). A trait condition runs outside the main actor, so `.enabled(if: XCUIDevice.shared.hinge !=
  nil)` warns "main actor-isolated class property 'shared' can not be referenced from a Sendable closure"; the
  same holds for any XCUIAutomation call in a trait.

**A Mac that runs UI tests with nobody at it** needs `automationmodetool enable-automationmode-without-authentication` once.
Since macOS 27.3 it no longer reads the administrator's password from standard input: a CI script that pipes it fails. Run
it by hand in an administrator's session; the setting survives restarts
([macOS 27.3 release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes)).

**The app crashing during a UI test** is a failure by default. The test plan can set it to off, warning or fatal failure
(Xcode 27): check that setting when a run is green and the app crashed.

## Finding elements

- Query by accessibility identifier, set in the app with `.accessibilityIdentifier("checkout.pay")`. Labels change
  with localization and copy edits; identifiers do not, and they are not read to people.
- Avoid queries by index (`buttons.element(boundBy: 2)`) and by long element paths; both break when the layout
  changes.
- Use one stable identifier scheme (`screen.element`): it makes failures readable.
- Give a repeated view (list row, grid cell, card) an identifier built from its model's stable id, so a test picks
  one without its position or its localized text:

```swift
// App
List(orders) { order in
    NavigationLink(value: order) { OrderRow(order: order) }
        .accessibilityIdentifier("order.row.\(order.id)")
}
// UI test
app.buttons["order.row.1042"].tap()
```

## Waiting

- `waitForExistence(timeout:)` returns a `Bool`; wrap it in `#require` when the rest of the test needs the
  element, in `#expect` when it is the check.
- `waitForNonExistence(timeout:)` for spinners and dismissed sheets.
- `wait(for: \.isEnabled, toEqual: true, timeout:)` waits for an `Equatable` element property (`\.isEnabled`,
  `\.isSelected`, `\.label`, `\.exists`). `\.value` is `Any?`, so `wait(for: \.value, …)` does not compile: wait
  instead for an element whose value matches, `app.switches.matching(NSPredicate(format: "identifier == %@ AND
  value == %@", id, expected)).firstMatch.waitForExistence(timeout: 5)`, and read a value with a cast
  (`element.value as? String`).
- A switch's `value` is the string `"1"` or `"0"`. On iOS, `tap()` on a full-width SwiftUI `Toggle` hits the middle of the
  row and changes nothing: tap the switch inside it, `app.switches["id"].switches.firstMatch.tap()`.
- `exists` stays `true` for an element hidden with `accessibilityHidden(true)`, so a query cannot prove that VoiceOver
  skips it: check that with `XCUIVoiceOverService` (`accessibility-swiftui`).
- Never `sleep` or `Task.sleep`. A fixed delay is too long on a fast machine and too short on CI.

Sources: Apple,
[`waitForNonExistence(timeout:)`](https://developer.apple.com/documentation/xcuiautomation/xcuielement/waitfornonexistence(timeout:))
and
[`wait(for:toEqual:timeout:)`](https://developer.apple.com/documentation/xcuiautomation/xcuielement/wait(for:toequal:timeout:)).

## Controlled launch state

- Each test launches the app itself and leaves nothing behind; tests must pass in any order and alone.
- Pass test configuration with `launchArguments` and `launchEnvironment`. The app reads them to use an
  in-memory store, fixed dates, stubbed network responses and a known signed-in state, so tests do not depend
  on servers or on what the previous test created.
- Test one flow per test, named after what the person achieves.
- When the app has a URL scheme or universal links, start on the screen under test with `app.open(url)`: it
  launches the app with that URL and returns once the app takes events, as `launch()` does. A test that taps
  through three screens first fails when any of them changes. Use `XCUIDevice.shared.system.open(url)` only when
  the routing itself is under test, since it opens the URL in whichever app the system picks; then `try
  #require(app.wait(for: .runningForeground, timeout: 5))` before querying. `app.open(url)` applies `launchArguments`
  and `launchEnvironment`, as `launch()` does; `system.open(url)` does not pass them.

```swift
@MainActor
struct CartLinkTests {
    let app = XCUIApplication()   // no launch() in init: open(_:) launches the app

    @Test func `A shared cart link opens the cart`() throws {
        defer { app.terminate() }
        app.open(try #require(URL(string: "shop://cart/42")))
        #expect(app.staticTexts["cart.title"].waitForExistence(timeout: 5))
    }
}
```

- Orientation, light or dark appearance and simulated location belong to the device (`XCUIDevice.shared`), not to
  one launch of the app. Set the ones a suite depends on in its `init`, before `launch()`, in every suite that
  depends on them, instead of relying on the state the device was left in. `orientation` exists on iOS and iPadOS
  only, `appearance` everywhere except watchOS, `location` on every platform.

```swift
init() {   // the file also imports CoreLocation
    #if os(iOS)
    XCUIDevice.shared.orientation = .portrait
    #endif
    XCUIDevice.shared.appearance = .light
    XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 40.4168, longitude: -3.7038))
    app.launch()
}
```

Source: Apple, the `XCUIApplication.h`, `XCUISystem.h` and `XCUIDevice.h` headers of the 27.3 SDKs.

## A device with a hinge (Xcode 27.3)

On Xcode 27.3 or later, `XCUIDevice.shared.hinge` drives the hinge of an iPhone Duo. It needs no `#available`
check: XCUIAutomation ships with Xcode, not with the OS. The layout itself is `interface-swiftui`
(`references/foldables.md`) and Apple's `app-resizability`.

- Set `hinge.angle`, in radians, then wait for the layout you expect: setting it can move the app to the other
  display, and the angle alone does not tell which layout the app shows. In the simulator `.pi` is flat, `2 * .pi / 3`
  partly open and `0` closed.
- Set the angle in one step. Raised little by little from closed, the app stays on the outer display until about 170°.
- Check the window's size, not the orientation you set: `XCUIDevice.shared.orientation = .portrait` gives the inner
  display its landscape window (951 × 669).
- `hinge` is `nil` on a device without one, so cancel the test there instead of failing it.
- On a physical device, opening a closed hinge from a test is not supported and fails the test.

```swift
@Test func `Laying the hinge flat shows the library sidebar`() throws {
    defer { app.terminate() }
    guard let hinge = XCUIDevice.shared.hinge else {
        try Test.cancel("Needs a device with a hinge, such as iPhone Duo")
    }
    hinge.angle = .pi   // radians: 180°
    #expect(app.otherElements["library.sidebar"].waitForExistence(timeout: 5))
}
```

Source: Apple, [Xcode 27.3 release
notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_3-release-notes) and `XCUIHinge.h`.

## Hitches while scrolling (XCTest)

To guard scrolling or an animation against hitches, measure `XCTHitchMetric(application:)` in an XCTest UI test
(not available on visionOS) and set a baseline, without which it never fails
([interop-and-tools.md](interop-and-tools.md)). `measure` runs its block `iterationCount + 1` times (5 + 1 by
default, the first run discarded), so each run must start where the previous one did: set
`invocationOptions = [.manuallyStop]`, call `stopMeasuring()` right after the gesture being measured, and put the
UI back after it, outside the measurement.

```swift
import XCTest

final class FeedScrollingPerformanceTests: XCTestCase {
    @MainActor
    func testScrollingTheFeedDoesNotHitch() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-ui-testing"]
        app.launch()
        let feed = app.scrollViews["feed.list"]
        XCTAssertTrue(feed.waitForExistence(timeout: 5))

        let options = XCTMeasureOptions()
        options.invocationOptions = [.manuallyStop]
        measure(metrics: [XCTHitchMetric(application: app)], options: options) {
            feed.swipeUp(velocity: .fast)
            stopMeasuring()
            feed.swipeDown(velocity: .fast)   // puts the feed back for the next run; not measured
        }
    }
}
```

Source: Apple, `XCTMetric.h`, `XCTMetric+UIAutomation.h` and `XCTMeasureOptions.h` in the 27.3 SDKs.

## Accessibility audits

- `try app.performAccessibilityAudit()` runs the system audit on the current screen and fails on issues such as
  missing labels, small hit targets, low contrast and clipped Dynamic Type. Pass audit types to scope it
  (`performAccessibilityAudit(for: [.dynamicType, .textClipped])`); the issue handler returns `true` for an
  issue to ignore, so keep a reason next to every ignored type. Available on iOS, macOS, tvOS and watchOS.
  `.dynamicType`, `.textClipped` and `.trait` exist on iOS, tvOS and watchOS only; macOS has `.action` and
  `.parentChild` instead, so the scoped call above does not compile for macOS.
- In an `XCTestCase`, set `continueAfterFailure = true` before auditing: the XCTest UI test template sets it to
  `false`, and then the test stops at the first issue.
- Accessibility specifics are in `accessibility-swiftui` (`references/testing.md`), including how to make an audit
  in a Swift Testing `@Test` report every issue.

Source: Apple,
[`performAccessibilityAudit(for:_:)`](https://developer.apple.com/documentation/xcuiautomation/xcuiapplication/performaccessibilityaudit(for:_:)).

## VoiceOver from a UI test (27 SDKs)

`XCUIDevice.shared.voiceOverService` (version 27 SDKs and later) drives VoiceOver from a UI test. `try enable()`,
then `try moveForward()`, `moveBackward()`, `moveIn()`, `moveOut()` or `currentSpeech()` return an output whose
`utterance` is what VoiceOver spoke; `try disable()` at the end. `moveIn()` and `moveOut()` exist on iOS and macOS
only; the tvOS and watchOS SDKs do not have them.

```swift
@Test func `VoiceOver reads the pay button`() throws {
    defer { app.terminate() }
    let voiceOver = XCUIDevice.shared.voiceOverService
    try voiceOver.enable()
    defer { try? voiceOver.disable() }
    let output = try voiceOver.moveForward()
    #expect(output.utterance == "Pay, button")
}
```

Source: Apple, [`voiceOverService`](https://developer.apple.com/documentation/xcuiautomation/xcuidevice/voiceoverservice).

## Languages and evidence

- Identifier queries let one suite run unchanged in every language. Run it also in the app's longest-text
  language and in a right-to-left language the app ships, with `xcodebuild test -testLanguage de` or
  `-testLanguage ar -testRegion SA` (ISO 639-1 and ISO 3166-1 codes), or as test plan configurations: truncation
  and mirrored layouts show only there.
- Attach a screenshot (`app.screenshot().image`) or the element tree (`app.debugDescription`) at the step
  that matters, so the failure shows what was on screen.
- Xcode's automatic screen capture of UI tests keeps the recording only when a test fails ("On, and delete if
  test succeeds"). To keep it for passing runs too, set Automatic Screen Capture to "On, and keep all" in the
  test plan (`"uiTestingScreenshotsLifetime" : "keepAlways"` in its options).

See also `diagnostics.md`, `interop-and-tools.md`, `accessibility-swiftui` for accessibility design,
`app-intents-whats-new-27` for App Intents tests (`AppIntentsTesting`), and Apple's `device-interaction` to check
an app by hand on a simulator instead of writing a UI test.
