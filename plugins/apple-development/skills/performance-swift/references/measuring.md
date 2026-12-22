# Measuring

How to find the slow code and prove a gain. Read [SKILL.md](../SKILL.md) first.

## Choose the tool

| Question | Tool |
|---|---|
| What does the app spend time on? | Apple's `xctrace` skill: Time Profiler, or the SwiftUI template for updates |
| What allocates? | `xctrace`, Allocations template: sort by count, not only by size |
| Is version B faster than A? | A small command-line program with `ContinuousClock`, below |
| Will it get slow again? | `measure(metrics:)` in an `XCTestCase`, with a baseline: Swift Testing has no equivalent |
| How long does this step take in the real app? | `OSSignposter` intervals, read in Instruments |

- **Release, always.** Xcode runs Debug from the Run action and Release from Profile. On the command line: `swiftc -O`,
  `swift run -c release`, `xcodebuild -configuration Release`.
- **A real device** for the final number. The simulator runs on the Mac's processor.
- **Data of the size users have**: a copy that costs nothing with 10 rows costs 1 ms with 100,000.

## Compare two versions

```swift
@inline(never) func sink<T: ~Copyable>(_ value: borrowing T) {}

func best(of runs: Int = 7, _ body: () -> Void) -> Duration {
    let clock = ContinuousClock()
    return (0..<runs).map { _ in clock.measure(body) }.min() ?? .zero
}

let rows = Array(0..<1_000_000)
print("sum", best { sink(rows.reduce(0, +)) })
```

- Pass each result to `sink`, or the optimizer may remove the work, and a time near zero proves nothing.
- Take the best of several runs, and run the two versions in the same program.
- Build the input outside the closure. If the closure changes a value, start each run from a fresh one.
- Under a difference of about 10%, run it again before believing it.

## Read a trace for these costs

- `swift_retain`, `swift_release`: reference counting. Look for classes, closures and arrays passed about in a loop.
- `swift_arrayInitWithCopy`, `_copyToNewBuffer` or `_createNewBuffer`, `memmove` below a mutation: an array copied because it had a second owner.
- `swift_allocObject`, `malloc` in a hot function: temporary arrays, boxes for `any`, closures that escape.
- `__swift_project_boxed_opaque_existential_1`, witness table calls: `any` in a hot loop.
- `swift_beginAccess`: exclusivity checks on class properties. Copy the property to a local, or work on it in one `inout` call.

## Compiler hints, last

Use one only when the trace points to a call that was not specialized or inlined, and measure it:

- `@specialized(where T == Int)` (Swift 6.3) makes a ready version of a generic function for the types you name.
- `@inline(always)` (Swift 6.3) guarantees inlining where it is possible, and grows the binary.
- `@inlinable` in a package lets clients specialize a public generic function, and makes its body part of the interface.
- `final` on classes, and `private` or `internal` members with whole-module optimization, already remove most dynamic
  calls in Release.
