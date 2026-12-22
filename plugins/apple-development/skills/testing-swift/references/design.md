# Test design

Read when writing or reviewing any test: what it checks, its shape and name, `#expect` and `#require`, expected
errors, fixture and checking helpers, test and preview doubles, view models, SwiftData stores and migrations,
and the smells a review reports.

## What to test

- Test logic first: value types, parsers, formatters, validation, state machines, reducers, view models,
  persistence mappings. These tests are fast, run in parallel and point at the broken line.
- Test through the seam the app uses. `@testable import` gives `internal` access; going below that (private
  helpers, stored properties that exist only for the implementation) ties tests to the current design.
- Leave the SwiftUI view tree to UI tests. Apple offers no public API to inspect a view's body, so test the model
  the view reads and cover a few complete flows with UI tests ([ui-tests.md](ui-tests.md)).
- Check one behaviour per test. Two unrelated behaviours in one test hide the second failure's meaning and make
  the name vague.

## Shape of a test

```swift
import Testing
@testable import Shop

// Shop has no default isolation. If it defaulted to MainActor, as app templates do, mark the suite @MainActor.
struct PriceFormatterTests {
    let formatter = PriceFormatter(locale: Locale(identifier: "en_US"))

    @Test func `Formats whole dollars with two decimals`() {
        #expect(formatter.string(cents: 300) == "$3.00")
    }

    @Test func `Formats negative amounts with a leading minus`() {
        #expect(formatter.string(cents: -150) == "-$1.50")
    }
}
```

- A type that contains `@Test` functions is a suite; add `@Suite` only to give it traits or a display name.
- Name the suite after the unit and each test after the condition and outcome, as a sentence in a raw
  identifier. Use raw identifiers only when the name reads as a sentence; a single word stays a plain name.
- Arrange, act, check, in that order, with no logic between them beyond calling the code.
- Fix inputs that the output depends on: locale, time zone, calendar, current date. A formatter test that
  reads `Locale.current` passes on one machine and fails on the next.

Sources: Apple, [Defining test functions](https://developer.apple.com/documentation/testing/definingtests) and
[Organizing test functions with suite types](https://developer.apple.com/documentation/testing/organizingtests).

## `#expect` and `#require`

- `#expect(condition)` records a failure and lets the test continue, so one run reports every broken check.
- `try #require(condition)` records the failure and throws, ending the test. Use it when the following lines
  cannot run meaningfully: unwrapping an optional, checking a count before indexing, checking a cast.
- `try #require(optional)` returns the unwrapped value: `let user = try #require(store.user(id: 7))`.
- Write the comparison inside the macro (`#expect(a == b)`, `#expect(list.contains(x))`). The macro captures
  both operands and prints them on failure; computing a `Bool` first (`let ok = a == b; #expect(ok)`) loses
  that.
- Keep comments (`#expect(x == 3, "retry count after two failures")`) for facts the expression does not show.
- Floating-point results have no `accuracy:` form: write the tolerance inside the macro,
  `#expect(abs(total - 0.3) <= 1e-9)`, or use `isApproximatelyEqual` from swift-numerics when the project already
  depends on it (Apple, [Migrating a test from
  XCTest](https://developer.apple.com/documentation/testing/migratingfromxctest)).

Source: Apple, [Expectations and confirmations](https://developer.apple.com/documentation/testing/expectations).

## Expected errors

```swift
@Test func `Rejects an empty quantity`() {
    #expect(throws: QuantityError.empty) { try Quantity(parsing: "") }
}

@Test func `Reports the text that is not a number`() throws {
    let error = try #require(throws: QuantityError.self) { try Quantity(parsing: "abc") }
    #expect(error == .notANumber("abc"))
}
```

| If the error … | Use … |
|---|---|
| is `Equatable` | the exact value: `#expect(throws: QuantityError.empty)` |
| carries data you cannot construct | the type form, then checks on the returned error |
| really is opaque | `#expect(throws: (any Error).self)`, which only says "something threw" |
| must not be thrown | a plain `try`: the test fails if the call throws, which already covers "does not throw"; `#expect(throws: Never.self)` is for when the test must continue past a throwing call |

The form with a trailing `throws:` matcher closure is deprecated; use the returned error (ST-0006, errors
returned from `#expect(throws:)`). The deprecation targets a future Swift version, so Swift 6.4 compiles the old
form without a warning: look for it in review.

## Fixture helpers that throw

A helper that can fail should throw, so the failure points at the cause instead of producing a default that
fails later somewhere confusing.

```swift
func makeOrder(
    _ json: String,
    fileID: String = #fileID, filePath: String = #filePath, line: Int = #line, column: Int = #column
) throws -> Order {
    let data = try #require(json.data(using: .utf8))
    return try #require(
        try? JSONDecoder().decode(Order.self, from: data),
        "fixture is not a valid Order",
        sourceLocation: SourceLocation(fileID: fileID, filePath: filePath, line: line, column: column)
    )
}
```

- Pass the caller's location so the failure shows at the test line: take `fileID`, `filePath`, `line` and
  `column` as four parameters defaulting to `#fileID`, `#filePath`, `#line` and `#column`, and build the location
  in the body with the public `SourceLocation(fileID:filePath:line:column:)` initializer; underscored macros are
  not public API.
- Default each to its own literal, never `#file`: its value changes with the language mode (`Module/File.swift` in
  Swift 6 or with `ConciseMagicFile`, the full path in plain Swift 5), so `filePath` can get a file ID, and
  the failure then points at a file that does not exist, or `fileID` a path, which is accepted but is not a file ID;
  the compiler warns about neither. A `fileID` with no slash stops the process.
- Never give a helper a `sourceLocation: SourceLocation = SourceLocation(fileID: #fileID, …)` parameter. It
  compiles, but a literal takes the caller's position only when it is the whole default value; nested in a call
  it takes the helper's own, so every failure points at the helper's declaration. Apple's `modernize-tests` says
  to always use the full initializer, which invites that default: use it in the body, as above.
- A helper that only checks takes the same four parameters and passes them to `#expect`; never build it on
  `XCTAssert*`, even when XCTest tests also call it ([interop-and-tools.md](interop-and-tools.md)).
- A public `#sourceLocation` macro is accepted for Swift 6.5 (ST-0027); use it when the toolchain has it.

## Test doubles

- Put a protocol at the seam the code already has (network client, store, clock) and pass a fake in.
- When the test must go through `URLSession`, give the client a session made for that test:
  `URLSessionConfiguration.ephemeral` with `protocolClasses = [StubProtocol.self]`, and a way for the stub to find
  that test's answer, such as an ID the session sends in `httpAdditionalHeaders` (below). A `static` handler is
  overwritten by tests running in parallel, so cases get each other's responses; `URLProtocol.registerClass`
  registers with `URLSession.shared` only, so a session the code makes itself never sees the stub and goes to the
  network.
- Keep test doubles in the test target. Shipping them in the app behind `#if DEBUG` compiles them into every debug
  build.
- Import `Testing` only in test targets, or in a library only test targets link. Test functions are not stripped
  from release builds, so a `@Test` in an app, a library the app ships or an executable puts its logic and fixtures
  in the product ([Defining test functions](https://developer.apple.com/documentation/testing/definingtests)).
- Preview doubles are different: a `#Preview` compiles with the app target, which cannot see the test target, so
  the fake a preview uses lives with the app, in a group of its own or a helper package the app links. Tests keep
  their own doubles in the test target.
- Give a fake that records calls from concurrent code real synchronisation: an `actor`, or a `Mutex` from the
  Synchronization module. `@unchecked Sendable` with a plain `var` hides a data race from the compiler.
- Check what the code did with the fake's answer, not that the fake returned what you told it to.

```swift
import Synchronization

nonisolated final class StubProtocol: URLProtocol {   // nonisolated: also builds where MainActor is the default
    typealias Handler = @Sendable (URLRequest) -> (status: Int, body: Data)
    private static let handlers = Mutex<[String: Handler]>([:])

    static func session(answering handler: @escaping Handler) -> (session: URLSession, id: String) {
        let id = UUID().uuidString
        handlers.withLock { $0[id] = handler }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubProtocol.self]
        configuration.httpAdditionalHeaders = ["X-Stub-ID": id]   // sent with every request of this session
        return (URLSession(configuration: configuration), id)
    }
    static func remove(_ id: String) { _ = handlers.withLock { $0.removeValue(forKey: id) } }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        guard let id = request.value(forHTTPHeaderField: "X-Stub-ID"), let url = request.url,
              let handler = Self.handlers.withLock({ $0[id] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL)); return   // never the network
        }
        let (status, body) = handler(request)
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }
}

@Test func `Decodes the profile name`() async throws {
    let (session, id) = StubProtocol.session { _ in (200, Data(#"{"name":"Ana"}"#.utf8)) }
    defer { StubProtocol.remove(id) }
    let profile = try await ProfileClient(session: session).profile()
    #expect(profile.name == "Ana")
}
```

Sources: Apple, `NSURLSession.h` in the 27.3 SDKs (`protocolClasses`) and
[`ephemeral`](https://developer.apple.com/documentation/foundation/urlsessionconfiguration/ephemeral).

## `@Observable` view models and SwiftData

- Test a view model isolated to the main actor from a `@MainActor` test or suite. Call its intent methods
  (`await model.load()`, `model.select(item)`) and check its published state.
- Inject its dependencies (fake service, fixed clock) through `init`, so each test builds its own.
- Check an object through the properties the behaviour sets (`#expect(cart.promo.code == "SPRING")`), or through
  a value-type snapshot built in the test. Never add `Equatable` with a field-by-field `==` to a class so a test
  can compare it: two different objects then compare equal, and when that class is a property of an
  `@Observable` model, the generated setter compares with `==` instead of identity, so assigning a new but equal
  instance stores it without notifying. Views keep tracking the old object and miss every later change to the
  new one.
- SwiftData: create a new `ModelContainer` per test with `ModelConfiguration(isStoredInMemoryOnly: true,
  cloudKitDatabase: .none)`, so tests running in parallel never share a store. Turn CloudKit off explicitly:
  `cloudKitDatabase` defaults to `.automatic`, which syncs with the CloudKit container in the app's
  entitlements, and tests hosted by the app run with those entitlements. In memory too: there `.automatic` throws for a
  model that CloudKit rejects, such as one with a unique attribute.
- A fresh in-memory store never runs a schema migration, so a forgotten migration passes every test and fails
  on upgrade. Keep, as a test resource, a store written by the last released build (with its `-wal` and `-shm`
  files; one from several versions back covers the chain too). Each test copies it into its own temporary folder,
  so the bundled file stays untouched and parallel tests never share it, and opens the copy with the app's own
  container factory, so the schema and migration plan are the ones that ship. Replace the fixture after every
  shipped schema change: one that does not match what shipped proves nothing. Without a plan, a new optional property
  opens; a new mandatory property with no default, or a changed type, makes `ModelContainer` throw `SwiftDataError`.

```swift
func openShippedStore(_ fixture: URL) throws -> ModelContainer {   // a test helper
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let store = folder.appending(path: fixture.lastPathComponent)
    for suffix in ["", "-wal", "-shm"] {
        let source = URL(filePath: fixture.path() + suffix)
        if FileManager.default.fileExists(atPath: source.path()) {
            try FileManager.default.copyItem(at: source, to: URL(filePath: store.path() + suffix))
        }
    }
    // The app's own factory: the schema and migration plan it ships with.
    return try AppStore.makeContainer(ModelConfiguration(url: store, cloudKitDatabase: .none))
}
```

## Tests that cannot fail

A green test proves something only if it can turn red. Remove or rewrite:

- `#expect(true)`, `#expect(x == x)`, `#expect(array.count >= 0)`.
- Reading back the value a stub was configured to return.
- `#expect(value != nil)` right after `try #require(value)`.
- Expected values computed with the same logic as the implementation.
- A test with no checks, unless "runs without throwing or crashing" is the behaviour; then say so in its name.
- A check that an action created something lasting (an index entry, a file, a stored record, a row seen after a
  relaunch) without first checking that it was absent: a leftover from an earlier run or another test passes it
  even when the action creates nothing. Check absent, act, then check exactly one.
- A loop of `#expect`s, or `#expect(items.allSatisfy { … })`, over a collection that may be empty: it passes when
  a fixture failed to load, a file was not read or a filter matched nothing. Require it non-empty first, with a
  message that names the cause, or check the exact count. Parameterized tests show their case count anyway.

```swift
@Test func `Every configured product ID is known to the app`() throws {
    let configured = Catalog.configuredIDs()
    try #require(!configured.isEmpty, "no product IDs were read, so every check below would pass")
    for id in configured {
        #expect(Catalog.knownIDs.contains(id), "\(id) is configured but unknown to the app")
    }
}
```

Then break the implementation on purpose (flip a comparison, return a constant, delete a line), run the test,
see it fail with a useful message, and restore the code. Break one thing at a time: two breaks can cancel out and
leave the test green.

## Smells a review reports

Report each finding with the line, why it lets a bug through, and the rewrite. Look for: vague names, several
behaviours per test, computed expected values, `zip` pairs, branching that mirrors the code, `#expect` where a
later line needs `#require` (or the reverse turning every check fatal), `Issue.record` plus `return` instead of
`#require`, `Task.sleep` or `Task.yield()` used to wait, `#expect` inside an unawaited `Task` or a callback,
`confirmation(expectedCount: 0)` with no twin that sees the event, shared mutable state, unnecessary
`@MainActor`, `.serialized` on a non-parameterized test, `.timeLimit` in seconds, always-true checks (a loop over
a collection that may be empty included), `XCTAssert*` in a helper that a `@Test` calls, a `SourceLocation` built
in a default argument, `Equatable` added to a class only for a test, and long reports pasted into comments
instead of attachments.

See also `parameterized.md`, `async-and-isolation.md`, `diagnostics.md` and Apple's `modernize-tests`.
