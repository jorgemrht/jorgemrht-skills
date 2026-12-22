# Ownership: values with one owner

`~Copyable` types and the Swift 6.4 types built on them. Read [SKILL.md](../SKILL.md) first: most code does not need these.

## When it is worth it

- **Correctness**: something must happen once (close a file, end a transaction), and the compiler should enforce it.
- **Cost**: a trace shows copies or reference counting on a value that has one owner by design.

The price: a `~Copyable` value makes every struct or enum that stores it `~Copyable`. It does not go in an `Array`, a SwiftUI
`@State`, or an `@Observable` property, and it cannot be captured by two closures. Keep it inside one type with an
ordinary interface.

## A resource closed exactly once

```swift
import Darwin

struct FileDescriptor: ~Copyable {
    private let raw: Int32

    init?(readingFrom path: String) {
        raw = open(path, O_RDONLY)
        if raw < 0 { return nil }
    }

    borrowing func size() -> Int {
        Int(lseek(raw, 0, SEEK_END))
    }

    consuming func close() -> Bool {
        let result = Darwin.close(raw)
        discard self
        return result == 0
    }

    deinit { _ = Darwin.close(raw) }
}
```

- `borrowing` reads and leaves the value usable; `consuming` ends it: calling `size()` after `close()` does not compile.
- `discard self` ends the value without running `deinit`. Without it, `close()` would close twice.
- Mark each parameter of a `~Copyable` type: `borrowing`, `consuming` or `inout`.
- **Do not read a property into a local and use it after a `consuming` call.** When the struct also stores an `Any`, Swift
  6.4.4 frees that local too early in Release
  ([swift issue 95718](https://github.com/swiftlang/swift/issues/95718)). Use it before, or return it from the
  `consuming` method.

## `UniqueArray`

An array with one owner: it holds `~Copyable` elements, never copies behind your back, and moves when assigned.

```swift
actor UploadQueue {
    private var pending = UniqueArray<UInt64>(capacity: 64)

    func add(_ id: UInt64) {
        pending.append(id)
    }

    func total() -> UInt64 {
        var sum: UInt64 = 0
        for index in pending.indices { sum += pending[index] }
        return sum
    }
}
```

- `append(_:)`, `append(copying:)` for a span or a sequence, `insert(_:at:)`, `remove(at:)`, `popLast()`, `removeAll()`,
  `reserveCapacity(_:)`, `span`, `mutableSpan`, `clone()`.
- **In a class, loop over `indices`**, or pass the array to a function that takes it `borrowing`. `for x in pending` works on a
  local variable, a parameter, and in an actor or a `~Copyable` struct, and is rejected on a stored property of a class.
- There is no `Array(uniqueArray)`: append the elements one by one to an array with reserved capacity.
- It is not faster than `Array` for appending or reading. Use it for the ownership.

## `UniqueBox`

One value on the heap with one owner. It is what a recursive `~Copyable` type needs, or a large value that moves often:

```swift
struct Layer: ~Copyable {
    var opacity: Double
    var next: UniqueBox<Layer>?
}

func makeLayers() -> Layer {
    Layer(opacity: 1, next: UniqueBox(Layer(opacity: 0.5, next: nil)))
}
```

`box.value` reads and changes in place; `box.consume()` takes the value out. For a shared value use a class; for a
recursive copyable type, `indirect enum`.

## `Ref` and `MutableRef`

A reference to a value that lives elsewhere, checked by the compiler. The use that pays is **finding something once and
changing it many times**:

```swift
func tally(_ amounts: [Int], for account: String, in totals: inout [String: Int]) {
    var entry = MutableRef(&totals[account, default: 0])
    for amount in amounts { entry.value += amount }
}
```

`Ref(value)` is the read-only one: `ref.value` reads the original without copying it. While `entry` is in use, `totals` cannot be touched. A plain local (`var sum = 0`, then one write) does the same for
numbers and reads better; `MutableRef` is for values that are expensive to take out and put back, such as arrays. A
function of yours cannot return one without the experimental `Lifetimes` feature.

## `borrow` and `mutate` accessors

A computed property with `get` returns a copy, with reference counting for what it contains. `borrow` lends the stored value, and
`mutate` lets the caller change it in place:

```swift
struct Library: ~Copyable {
    private var storage: [String] = []

    var titles: [String] {
        borrow { storage }
        mutate { &storage }
    }
}
```

- They lend **stored** values only: a local, a computed value or `optional?.property` gives "invalid return value from a
  borrow accessor".
- A stored property already behaves this way. Write them to give access to private storage, or to `~Copyable` values, not
  everywhere.

## Noncopyable values in generic code

A generic parameter is copyable unless you say otherwise. `Equatable`, `Comparable` and `Hashable` accept `~Copyable` types from
Swift 6.4:

```swift
struct Ticket: ~Copyable, Equatable {
    let number: Int

    static func == (lhs: borrowing Ticket, rhs: borrowing Ticket) -> Bool {
        lhs.number == rhs.number
    }
}

func areSame<T: Equatable & ~Copyable>(_ first: borrowing T, _ second: borrowing T) -> Bool {
    first == second
}
```

`~Copyable` in a constraint removes a requirement: the function still takes ordinary types. An extension of a generic
`~Copyable` type applies only to copyable parameters until you repeat it: `extension Box where Value: ~Copyable`.
