---
name: performance-swift
description: "Speed and memory of Swift code in Swift 6.4 and Xcode 27: accidental array copies, copy-on-write, repeated dictionary lookups, any versus generics, noncopyable types (~Copyable, consuming, borrowing), UniqueArray, UniqueBox, Ref, MutableRef, Span, RawSpan, OutputSpan, InlineArray, Iterable, withTemporaryAllocation, isTriviallyIdentical, borrow and mutate accessors, @specialized, parsing binary Data without unsafe pointers. Use it when Swift code outside view updates is slow or allocates too much, when choosing or reviewing one of those types, when replacing unsafe pointers, or on errors such as 'lifetime-dependent variable escapes its scope', 'non-Copyable type', 'a function cannot return a ~Escapable result' or 'used after consume', even when the user only says 'make this faster'."
compatibility: Requires Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs or later; covers iOS, iPadOS, macOS, watchOS, tvOS, visionOS, Mac Catalyst and Swift packages.
license: MIT
metadata:
  version: "1.1.0"
  author: Jorgemrht
---

# Making Swift code faster, and proving it

This skill covers the cost of plain Swift: copies, lookups, allocations and ownership, with the types Swift 6.4 added.
Baseline: Xcode 27 or later, Swift 6.4 or later and the version 27 SDKs or later; write for that baseline only, with no
`#available` checks. Recording and reading a trace is Apple's `xctrace`; views that update too often are Apple's
`swiftui-specialist`; work on the wrong actor is `concurrency-swift`. The compiler and the SDK interface win over any
article: several things the 6.4 proposals describe are not in the 6.4.4 toolchain (below).

## Measure, change one thing, measure again

1. **Measure a Release build.** Debug numbers mislead: in the same test, `any` was 11 times slower than a generic in Release and
   faster than it in Debug.
2. **Find the slow code before touching it**, with a trace or a clock around the suspect
   ([references/measuring.md](references/measuring.md)). Without a project to run, say which cost you expect and why, and do
   not state a speed-up you have not measured.
3. **Remove work first, then change types.** The table below goes from the largest and simplest gains to the smallest.
4. **Measure the same thing again and keep the change only if it pays.** A noncopyable type that wins nothing leaves the code
   harder to change.

## Remove work first

Measured with Swift 6.4.4, `-O`, on an Apple silicon Mac; the ratios matter, not the numbers.

| Look for | Do | Measured |
|---|---|---|
| `var copy = items; copy[i].x = …; items = copy`, or any second reference alive during a change | Change in place: `items[i].x = …`. A second owner makes the first write copy the whole array | 100 edits of 100,000 rows: 96 ms against under 1 µs |
| `var a = d[key] ?? []; a.append(x); d[key] = a` | `d[key, default: []].append(x)` | 51 ms against 2 ms for 100,000 items in 50 groups |
| The same key looked up in a loop | A local variable written back once, or `MutableRef(&d[key, default: 0])` | 25 ms against 0.3 ms for a million additions |
| `[any P]` in a hot loop over one concrete type | A generic `[T]`, or `some P` | 2.1 ms against 0.19 ms for a million calls |
| A small scratch array created on every call | `withTemporaryAllocation(of:capacity:)` | 7.6 ms against 0.9 ms for 100,000 calls |
| `contains` on an array inside a loop, sorting to take the first, a filter to take one | `Set`, `min()`, `first(where:)` | Grows with the data |
| Work redone although the input is the same value | Keep the input and compare with `isTriviallyIdentical(to:)` | 0.11 ms for `==` on 200,000 equal rows in different storage; the identity check is constant |

```swift
struct SortedNames {
    private var input: [String] = []
    private var output: [String] = []

    mutating func sorted(_ names: [String]) -> [String] {
        if !names.isTriviallyIdentical(to: input) {
            input = names
            output = names.sorted()
        }
        return output
    }
}
```

`isTriviallyIdentical(to:)` answers "is it the same storage", in constant time. `true` means equal. **`false` does not mean
different**: use it only where a false `false` costs some repeated work, never to decide that something changed for the user.
It is on `Array`, `ArraySlice`, `ContiguousArray`, `String` and `Substring` and their views, `Dictionary`, `Set`, spans
and buffer pointers. `Data` does not have it. Between two copies of the same array, `==` already takes the short way.

## Then choose the type

| Need | Use | Not |
|---|---|---|
| A normal collection | `Array` | `UniqueArray` "because it is faster": appending and adding up a million integers was no faster |
| One owner, no hidden copy, or elements that cannot be copied | `UniqueArray` | `Array` of `~Copyable` elements: it does not compile |
| A few elements, count fixed at compile time, no allocation | `InlineArray`, `[4 of Float]` | For large counts: every copy copies all the elements |
| Read contiguous memory in a function without copying or pointers | A `Span<T>` parameter | `withUnsafeBufferPointer` |
| Read numbers from bytes | `data.bytes` (`RawSpan`) and `load(fromByteOffset:as:_:)` | `withUnsafeBytes` with `load`, which needs alignment |
| A value on the heap with one owner, a recursive `~Copyable` type | `UniqueBox` | A class made only to hold it |
| A resource closed exactly once (a descriptor, a handle) | A `~Copyable` struct with `deinit` | A class, or a `close()` nobody must forget |
| A large stored value read through a property | `borrow` and `mutate` accessors, when a trace shows the copy | On every property |

Details and examples: [references/ownership.md](references/ownership.md) and
[references/spans.md](references/spans.md).

## What the 6.4.4 compiler does not accept

| You write | What happens | Write |
|---|---|---|
| `func total(_ x: some Iterable<Int, Never>)` called with an `Array` | `Array` does not conform to `Iterable` in the 27.3 SDK | `total(array.span)` |
| A struct with a `UniqueArray` property | "stored property … of 'Copyable'-conforming struct" | Make the struct `~Copyable`, or keep the property in a class or actor |
| `UniqueArray` in an `@Observable` class | The macro needs copyable properties | `@ObservationIgnored` storage, and publish a copyable summary |
| `for x in items` in a class, with `items` a stored `UniqueArray` | "lifetime-dependent variable … escapes its scope" | `for i in items.indices`, or pass `items` to a function that takes it `borrowing` |
| `for x in array.span` | The same error | `let span = array.span`, then `for x in span`. With an `Array` stored in a class, `let items = self.items` first |
| A function or computed property of yours that returns `Span` or `MutableRef` | "cannot return a ~Escapable result": it needs the experimental `Lifetimes` feature | Take the span as a parameter, or a closure |
| A span in a stored property, an escaping closure or an `async let` | Not allowed: it may not outlive its owner | Pass it down the call, or copy the elements out |
| `inlineArray.map { }` | It is not a `Sequence` | `for x in inlineArray`, or `indices` |
| `RigidArray` | Not public | `UniqueArray(capacity:)` |
| `var b = a` with a `UniqueArray`, then `a` | "'a' used after consume" | `a.clone()` when a second array is really needed |

## Before you finish

1. **Compile** with the target's settings; with no project, type-check for each platform the code claims:

   ```sh
   xcrun --sdk iphonesimulator swiftc -emit-sil -wmo -o /dev/null -parse-as-library -swift-version 6 \
     -target arm64-apple-ios27.0-simulator -default-isolation MainActor \
     -enable-upcoming-feature NonisolatedNonsendingByDefault \
     -enable-upcoming-feature InferIsolatedConformances File.swift
   ```

   Lifetime and "used after consume" errors come after type checking: `-typecheck` alone does not show them. In a package,
   leave out `-default-isolation` unless it sets one.
2. **The result is the same, in Release too.** Compare old and new code with the same input, the empty and the one-element
   case included, and run the tests optimized: `swift test -c release`.
3. **The gain is measured** in Release, before and after, on the same machine, and the reply gives both numbers, or says that they
   were not measured.
4. No `unsafe` pointer, `@unchecked` or experimental feature came in to get there. If one is the only way, say so and let the user
   decide.
5. The change is no larger than the gain: public API does not become noncopyable for a loop.

## References

- [references/measuring.md](references/measuring.md): Use when proving that something is slow, or that a change helped: clocks, Release builds, traces, regressions in tests, compiler hints.
- [references/ownership.md](references/ownership.md): Use for `~Copyable` types, `consuming` and `borrowing`, `UniqueArray`, `UniqueBox`, `Ref`, `MutableRef`, `borrow` and `mutate` accessors, noncopyable generics.
- [references/spans.md](references/spans.md): Use for `Span`, `MutableSpan`, `OutputSpan`, `InlineArray`, `Iterable`, temporary memory, reading binary data, replacing unsafe pointers.

See also `concurrency-swift` (moving work off the main actor), `testing-swift` (tests that guard behaviour) and Apple's
`xctrace` and `swiftui-specialist`.
