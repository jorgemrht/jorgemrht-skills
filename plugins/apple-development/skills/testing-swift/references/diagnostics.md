# Diagnostics: readable failures, attachments, exit tests

Read when a failure must be readable at a glance, when a test should save output (text, data, files, images,
golden-file diffs, rendered views), or when a test must check a crash or exit path.

## Readable values

- `CustomTestStringConvertible`: implement `testDescription` on types used as test arguments or compared in
  `#expect`, when their default description is long or opaque. Put the conformance in the test target so
  production code does not carry test text. A failing case then prints `m → 5¢` instead of the memberwise dump.
- Types you do not own (SDK or another package) need `@retroactive` on that conformance; without it the compiler
  warns, for example for `DateComponents`. Types from your own package do not.
- `CustomTestReflectable` (Swift 6.4+, ST-0022): implement `customTestMirror` to choose which children the
  failure breakdown shows, for example only the fields that matter in a large model: a mirror with only `lines`
  hides `id` and `note` from the breakdown.
- A comment right before `@Test` or `@Suite` is printed once per failed test, in `swift test` and `xcodebuild` logs.

Sources: Apple,
[CustomTestStringConvertible](https://developer.apple.com/documentation/testing/customteststringconvertible),
[CustomTestReflectable](https://developer.apple.com/documentation/testing/customtestreflectable) and [Adding
comments to tests](https://developer.apple.com/documentation/testing/addingcomments).

## `!x` versus `x == false`

Both are valid; Apple's own XCTest mapping uses `#expect(!x)`. The breakdown of a failing
`#expect(!session.isLoggedIn)` prints the sub-values inverted (`!s.isLoggedIn → true`, `s.isLoggedIn → false`
when the property is `true`), while `#expect(session.isLoggedIn == false)` prints `s.isLoggedIn → true`.
Prefer `== false` when the failure output must be read quickly; leave existing `!x` alone.

## Attachments

`Attachment.record(value, named: "name.ext")` saves a value with the test results. Use it for anything too
large or structured for a one-line comment: actual output, diffs, JSON, logs, screenshots.

What can be attached (Swift 6.4+):

| Value | How to attach it |
|---|---|
| `String`, `Substring` | directly; saved as UTF-8 text |
| `[UInt8]`, `ContiguousArray<UInt8>`, `ArraySlice<UInt8>`, `Data` | directly |
| `Encodable` or `NSSecureCoding` types | declare `extension T: Attachable {}`; the implementation is provided only when the test file imports Foundation. Only the implementation is automatic, as Apple's Attachments page shows: an `Encodable` type without the declaration does not compile ("requires that 'T' conform to 'Attachable'"), although Apple's `modernize-tests` calls the conformance automatic |
| A file or directory on disk | `let a = try await Attachment(contentsOf: url)`, then `Attachment.record(a)`; directories are zipped |
| `Transferable` values | `import CoreTransferable`; `let a = try await Attachment(exporting: value, as: .pdf)` (ST-0023) |
| Images | see "Images and platform types" below |
| Anything else | conform to `Attachable` and implement `withUnsafeBytes(for:_:)` |

Where they end up:

- Xcode: in the test report.
- `swift test`: only with `--attachments-path <existing directory>`; without it nothing is saved.
- Attachments are saved whether the test passes or fails. There is no "keep only on failure" option (ST-0018 was
  returned for revision), so record bulky values only when they explain a failure.

Sources: Apple, [Attachments](https://developer.apple.com/documentation/testing/attachments); ST-0009
(attachments).

## Golden files

Compare generated output (a report, an encoded payload, rendered text) with a reviewed file kept in the test
target's resources.

```swift
@Test func `Monthly report matches the reviewed golden file`() throws {
    let url = try #require(Bundle.module.url(forResource: "monthly-report", withExtension: "txt"))
    let golden = try String(contentsOf: url, encoding: .utf8)
    let actual = ReportRenderer().render(.sample)
    if actual != golden {
        Attachment.record(actual, named: "monthly-report.actual.txt")
    }
    #expect(actual == golden, "attached monthly-report.actual.txt; diff it against the golden file")
}
```

- The `if` here only decides whether to attach evidence; the check itself is unconditional.
- Keep the comment short and point at the attachment. Pasting a whole report or diff into the message makes the
  failure unreadable in Xcode and in CI logs.
- `Bundle.module` exists in packages that declare resources; in an Xcode test target, use the test bundle
  (`Bundle(for:)` on a class in the target).
- Update a golden file on purpose, by hand or with a documented script, and review its diff in the commit.
- Fix inputs that change output: dates, locale, time zone, random seeds.

## Images and platform types

`Attachment.record(image, named: "chart", as: .png)` (or `.jpeg`); without a format the name's extension
decides. Supported types per platform, from Apple's [Attachments](https://developer.apple.com/documentation/testing/attachments)
page (ST-0014 and ST-0017, image attachments on Apple platforms):

| Platform | Image types |
|---|---|
| macOS | `CGImage`, `CIImage`, `NSImage` |
| iOS, iPadOS, tvOS, visionOS | `CGImage`, `CIImage`, `UIImage` |
| watchOS | `CGImage`, `UIImage` |

The conformances live in overlays that load only when the test file imports the image's framework next to
Testing: `Attachment.record(uiImage, …)` fails to compile with "requires that 'UIImage' conform to
'AttachableAsImage'" until the file also imports UIKit.

An image of a view made with `ImageRenderer` is not proof of what a screen shows. It draws only what SwiftUI draws
itself: text, images, shapes and views built from them. Views composited by Core Animation or backed by UIKit or
AppKit (text fields, lists, web views, media players, more complex controls) come out as a placeholder: on iOS 27.3
also the switch of a `Toggle`, `Slider`, `Stepper`, `DatePicker`, a segmented `Picker` and `ProgressView`, while
`Button` and a button-style `Toggle` do render. An attachment can then mislead, and a golden image match, while the real
screen is wrong. Render only small SwiftUI-drawn pieces this way (a badge, a chart, a card of text and shapes), look
at a new golden image once before you trust it, and attach a UI-test screenshot for a whole screen
([ui-tests.md](ui-tests.md)). Source: Apple,
[ImageRenderer](https://developer.apple.com/documentation/swiftui/imagerenderer).

## Exit tests (macOS and Mac Catalyst)

`#expect(processExitsWith: .failure) { ... }` and `#require(processExitsWith:)` run the closure in a child
process and check how it exits, so you can test `precondition` and `fatalError` paths (ST-0008).

- Available among Apple platforms on macOS only, and on Mac Catalyst. In the iOS, iPadOS, tvOS, watchOS and
  visionOS Testing interfaces the macros are marked unavailable ("Exit tests are not available on this
  platform."). Apple's page lists macOS, Linux, FreeBSD, OpenBSD and Windows. Run them with `swift test` on macOS
  or with `xcodebuild test -destination 'platform=macOS,variant=Mac Catalyst'`.
- Guard them with `#if os(macOS) || targetEnvironment(macCatalyst)` in a target that also builds for other
  platforms.
- For an iOS-only app, move the checked rule into a function you can call without crashing (for example a
  `validate(_:) throws` used by the `precondition`) and unit-test that, or test the logic in a Swift package
  that runs on macOS.
- Pass the values the body needs in an explicit capture list (`{ [food] in ... }`); each must be `Sendable` and
  `Codable` (Swift 6.3+, ST-0012).
- Observe output with `observing: [\.standardOutputContent]` and check the returned `ExitTest.Result`.
- An exit test cannot run inside another exit test.

Source: Apple, [Exit testing](https://developer.apple.com/documentation/testing/exit-testing).

See also `parameterized.md`, `ui-tests.md` and `interop-and-tools.md`.
