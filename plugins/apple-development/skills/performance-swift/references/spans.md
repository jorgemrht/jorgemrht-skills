# Spans, fixed arrays and bytes

Safe access to memory that belongs to something else. Read [SKILL.md](../SKILL.md) first.

## `Span` as a parameter

`array.span` gives a view of the elements: no copy, no reference counting, checked bounds, and the compiler stops it from
outliving the array. One function then serves `Array`, `InlineArray` and `UniqueArray` of that element; `Data` gives a
`Span<UInt8>`:

```swift
func peak(of samples: Span<Float>) -> Float {
    var highest: Float = 0
    for sample in samples { highest = max(highest, abs(sample)) }
    return highest
}

func peakOfBlock(_ block: [Float]) -> Float {
    peak(of: block.span)
}
```

- **It replaces `withUnsafeBufferPointer`**, not `Array`: summing a million integers took no less time through a span in
  Release.
- `extracting(_:)` gives a part without copying; `indices` and subscripts work as in an array.
- It cannot be stored, returned from your own functions, captured by an escaping closure or an `async let`. It can be used after an
  `await` in the same function.
- **Name the span, then loop over it.** `for x in items.span` does not compile (6.4.4: "lifetime-dependent variable … escapes
  its scope"); `let span = items.span`, then `for x in span`, does. For a stored property of a class neither that nor passing
  `items.span` to a function compiles: copy the array to a local first (`let items = self.items`, which copies no elements)
  and take its span.
- `mutableSpan` changes elements in place, without the uniqueness check at each access. It cannot add or remove.

## Any iterable

`Iterable` is the protocol for loops that lend each element instead of copying it. `Span`, `InlineArray` and `UniqueArray` conform;
**`Array`, `Set` and `Dictionary` do not in the 27.3 SDK**. Name the `Failure` type, or the loop needs `try`:

```swift
func total<Items: Iterable<Int, Never> & ~Copyable & ~Escapable>(_ items: borrowing Items) -> Int {
    var sum = 0
    for item in items { sum += item }
    return sum
}

func totalOfArray(_ values: [Int]) -> Int {
    total(values.span)
}
```

For ordinary collections keep `some Sequence<Int>` or `some Collection<Int>`.

## `InlineArray`

`[4 of Float]` stores four elements in place, with no allocation. Good for a vector, a small matrix, a fixed set of slots:

```swift
struct Biquad {
    var coefficients: [5 of Double] = [1, 0, 0, 0, 0]

    func sumOfCoefficients() -> Double {
        var sum = 0.0
        for index in coefficients.indices { sum += coefficients[index] }
        return sum
    }
}
```

- The count is part of the type and there is no `append`, `map` or `Codable`.
- **It has no copy-on-write**: assigning or passing it copies every element. With dozens of elements or more, prefer an array.

## Temporary memory

A scratch buffer that lives for one call. What you append is destroyed at the end:

```swift
func rootMeanSquare(_ samples: Span<Double>) -> Double {
    if samples.isEmpty { return 0 }
    return withTemporaryAllocation(of: Double.self, capacity: samples.count) { squares in
        for sample in samples { squares.append(sample * sample) }
        var sum = 0.0
        let view = squares.span
        for index in view.indices { sum += view[index] }
        return (sum / Double(samples.count)).squareRoot()
    }
}
```

- The closure gets an `OutputSpan`: `append` up to `capacity` (one more stops the program), then read `span` or change
  `mutableSpan`.
- Small sizes go on the stack, large ones on the heap. For a result that leaves the function, build an `Array`;
  `Array(capacity:initializingWith:)` fills one through an `OutputSpan`.
- First ask whether you need the buffer: a loop that adds as it goes needs none, this example included.

## Numbers in binary data

`data.bytes` is a `RawSpan`. `load(fromByteOffset:as:_:)` checks bounds, accepts any alignment and takes the byte order:

```swift
import Foundation

struct PacketHeader {
    let length: UInt32
    let kind: UInt16

    init?(_ data: Data) {
        let bytes = data.bytes
        guard bytes.byteCount >= 6 else { return nil }
        length = bytes.load(fromByteOffset: 0, as: UInt32.self, .bigEndian)
        kind = bytes.load(fromByteOffset: 4, as: UInt16.self, .bigEndian)
    }
}
```

- **Check `byteCount` first**: reading past the end stops the program, and the size comes from outside.
- It reads types for which every pattern of bits is valid: integers and floating point, not `Bool`, enums or your structs.
  Read field by field.
- **Offsets start at 0**, also for a slice of `Data`, whose own indices do not.

## Finding unsafe code

`SWIFT_STRICT_MEMORY_SAFETY = YES` in Xcode, or `.strictMemorySafety()` in a package's `swiftSettings`, warns at each unsafe use;
`unsafe` marks the ones you have checked. Turn it on to find what to replace with spans. It changes no speed.
