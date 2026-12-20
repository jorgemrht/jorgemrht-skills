# Parameterized tests

Read when one behaviour must hold for several inputs: `@Test(arguments:)`, input and expected pairs, `allCases`,
readable and re-runnable cases, what `arguments:` accepts and when to share a list.

## When to parameterize

- Use `@Test(arguments:)` when one behaviour must hold for several inputs. Each element becomes a test case: it
  runs in parallel with the others, reports its own arguments on failure, and can be re-run alone. A `for` loop
  inside one test gives none of that: the first failure hides which input broke and the loop keeps going.
- Keep different behaviours in different tests, even when the code looks similar. If the expected outcome changes
  kind across inputs (a value for some, an error for others), write two tests.
- Keep the loop when each step builds on the previous one in the same instance: a counter, a state machine, a
  cache filling up. Every case of a parameterized test gets a fresh suite instance, so as arguments each case
  tests only the first step (cases 2 and 3 of `[1, 2, 3]` each saw a new counter and failed). Only loops over
  independent inputs become arguments.

```swift
@Test func `Each increment adds one to the previous value`() {
    var counter = Counter()
    for expected in [1, 2, 3] {   // one instance through a sequence: keep the loop
        counter.increment()
        #expect(counter.value == expected)
    }
}
```

Source: Apple, [Implementing parameterized
tests](https://developer.apple.com/documentation/testing/parameterizedtesting).

## Input and expected pairs

```swift
@Test(arguments: [
    (cents: 0, expected: "$0.00"),
    (cents: 5, expected: "$0.05"),
    (cents: 250, expected: "$2.50"),
    (cents: 100_000, expected: "$1,000.00"),
])
func `Formats cents as US dollars`(cents: Int, expected: String) {
    #expect(PriceFormatter(locale: Locale(identifier: "en_US")).string(cents: cents) == expected)
}
```

| If the cases need … | Use … |
|---|---|
| an input and its answer | an array of labelled tuples: each input sits next to its answer, so a missing or extra value is visible in review; the tuple is destructured into the function's parameters |
| more fields, or a name per case | a small `struct` with `CustomTestStringConvertible` |
| a key-value mapping | a dictionary literal, which also pairs keys and values (cases arrive as key-value tuples); order is not kept, which does not matter for independent cases |

### Never pair with `zip`

`zip(inputs, expected)` stops at the shorter collection and says nothing:
`@Test(arguments: zip([100, 250, 999], ["$1.00", "$2.50"]))` runs two cases and passes; 999 is never tested.
Apple documents `zip` as the way to avoid a Cartesian product of two collections, which is fine when you want
exactly that over values that need no expected answer; for input/expected pairs, write the pairs.

### Two collections multiply

`@Test(arguments: Food.allCases, 1...100)` runs every combination (5 × 100 cases). Use it on purpose, for a
property that must hold for every combination; `arguments:` accepts at most two collections, so for more
dimensions build the cases yourself.

## Expected values are literals

The expected value is the specification; it must not come from the code under test or from the input.

```swift
// Repeats the implementation: a wrong discount formula passes.
@Test(arguments: [10, 25])
func discount(percent: Int) {
    #expect(price(1000, off: percent) == 1000 - 1000 * percent / 100)
}

// States the answer.
@Test(arguments: [(percent: 10, expected: 900), (percent: 25, expected: 750)])
func `Applies a percentage discount`(percent: Int, expected: Int) {
    #expect(price(1000, off: percent) == expected)
}
```

Watch for quieter forms: `expected: weekday.rawValue`, `expected: input.uppercased()`, `expected: 2 * scale`,
or the output of the default configuration used as the expected value for a custom one.

## No branching on the argument

```swift
// The test re-implements the rule; the rule is tested against itself.
@Test(arguments: Plan.allCases)
func access(plan: Plan) {
    if plan == .pro { #expect(canExport(plan)) } else { #expect(!canExport(plan)) }
}
```

Give each case its expected flag (`(plan: .pro, canExport: true)`, `(plan: .free, canExport: false)`), or write
one test for the plans that can and one for the plans that cannot.

## `allCases` for properties of every case

- Use `arguments: Plan.allCases` when the check is the same for every case and needs no per-case answer:
  encoding then decoding returns the same value, `init(rawValue:)` round-trips, every case has a non-empty title,
  rotating four times is the identity. New cases are then covered automatically.
- For a case-to-value map, list the pairs; otherwise a new case silently joins a test whose expected value was
  computed, not written.

## Readable and re-runnable cases

- Failing cases print their arguments. A type with a noisy `description` is easier to read with
  `CustomTestStringConvertible` ([diagnostics.md](diagnostics.md)): with `testDescription` implemented, a failing
  case prints `m → 5¢`.
- Xcode can re-run one case only when every argument of that case conforms to one of, in
  precedence order: `CustomTestArgumentEncodable`, `RawRepresentable` with an `Encodable` raw value,
  `Encodable`, `Identifiable` with an `Encodable` ID. Plain value types used as arguments are usually cheap to
  make `Encodable`.

Source: Apple, [CustomTestArgumentEncodable](https://developer.apple.com/documentation/testing/customtestargumentencodable).

## Argument lists, serial cases and limits

- `arguments:` takes one `Collection`, two of them, or a `Zip2Sequence` of two; each collection and its elements
  must be `Sendable` (the three `@Test` overloads under Test parameterization in [Swift
  Testing](https://developer.apple.com/documentation/testing)). Arrays, dictionaries, ranges such as `1...100` and
  `allCases` qualify. A sequence that is not a collection, such as `stride(from:to:by:)`, does not compile: wrap
  it in `Array(...)`. `InlineArray` is neither a `Sequence` nor a `Collection` and does not compile either, so it
  cannot keep two lists the same length; write the pairs.
- `arguments:` accepts `try` and `await`; the expression is evaluated lazily, only if the test will run.
- Share an argument list between tests with a `static` property or function only when it holds inputs alone, like
  Apple's `Food.bestSelling` in [Implementing parameterized
  tests](https://developer.apple.com/documentation/testing/parameterizedtesting). Input and expected pairs stay
  literal in the test's own `@Test(arguments:)`, where the reader sees each answer next to its input.
  `arguments:` reads the shared list outside the main actor, so in a module that defaults to `MainActor` mark
  it `nonisolated`.
- `.serialized` on a parameterized test runs its cases one at a time; on a test without arguments it does
  nothing (the compiler warns). See [traits.md](traits.md) and Apple's [Running tests serially or in
  parallel](https://developer.apple.com/documentation/testing/parallelization).
- A time limit applies to each case separately.
- To skip one argument the environment cannot run, call `try Test.cancel("reason")` in the body: only that case
  ends, not as a failure, and the other cases run. Xcode's test results mark the case skipped with the reason
  (`swift test` prints it as passed); a `guard … else { return }` reports a pass that checked nothing
  ([`Test.cancel`](https://developer.apple.com/documentation/testing/test/cancel(_:sourcelocation:))).
- Huge ranges (`0..<Int.max`) never finish; pick boundary values instead: zero, one, the limits, one past them.

See also `design.md`, `traits.md` and `diagnostics.md`.
