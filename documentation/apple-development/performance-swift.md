# Performance Swift

![Performance Swift](images/performance-swift.jpg)

`performance-swift`, part of [Apple Development](README.md).

```bash
npx skills add jorgemrht/jorgemrht-skills --skill performance-swift
```

## What it does

It makes plain Swift code faster and proves it: first the copies, lookups and allocations nobody meant to write, then, only
where it pays, the ownership and memory types of Swift 6.4: `UniqueArray`, `UniqueBox`, `Ref`, `MutableRef`, `Span`,
`InlineArray`, `withTemporaryAllocation`. Recording a trace is Apple's `xctrace`; views that update too often are Apple's
`swiftui-specialist`.

## When it loads

When Swift code is slow or allocates too much, when one of those types is chosen or reviewed, when unsafe pointers are
replaced, or on errors such as "lifetime-dependent variable escapes its scope" or "used after consume", even if you only
say "make this faster". To call it by name: `$performance-swift` in Codex, `/apple-development:performance-swift` in
Claude Code.

| You ask … | The skill makes sure … |
|---|---|
| Make this grouping function faster | the array in the dictionary is changed in place, and both versions are measured in Release |
| Should I replace `Array` with `UniqueArray`? | only for one owner or noncopyable elements: for speed alone it won nothing |
| "Lifetime-dependent variable escapes its scope" | the loop goes over `indices`, or the span gets a name before the loop |
| Parse this binary header without unsafe pointers | `data.bytes` with checked, unaligned loads, the byte order and a size check first |
| Use `isTriviallyIdentical` to detect changes | `false` is not read as "different": it only means "not the same storage" |

## Key ideas

**Measure, change one thing, measure again.** In Release: Debug can even reverse the result. A change that does not pay is
taken back.

**Remove work before changing types.** Changing an array in place instead of copying it back, or finding a dictionary entry
once, took at least 25 times less time in our tests, with ordinary Swift. No new type came close to that.

**What the compiler accepts, not what the proposal says.** In Swift 6.4.4 `Array` is not `Iterable`, `RigidArray` is not
public and your own function cannot return a `Span`. The skill lists these and what to write instead.

**Ownership is a tool for correctness first.** A `~Copyable` type closes a file exactly once because the compiler checks
it. It also spreads to everything that stores it, so the skill keeps it inside one type.

## What it covers

| Reference | Read when |
|---|---|
| [measuring](../../plugins/apple-development/skills/performance-swift/references/measuring.md) | Proving that something is slow or that a change helped: clocks, Release builds, traces, compiler hints |
| [ownership](../../plugins/apple-development/skills/performance-swift/references/ownership.md) | `~Copyable`, `consuming`, `borrowing`, `UniqueArray`, `UniqueBox`, `Ref`, `MutableRef`, `borrow` and `mutate` accessors |
| [spans](../../plugins/apple-development/skills/performance-swift/references/spans.md) | `Span`, `InlineArray`, `Iterable`, temporary memory, binary data, replacing unsafe pointers |

## With Apple's skills

| For … | Apple's skill |
|---|---|
| Recording and reading a trace | `xctrace` |
| Views that update too often | `swiftui-specialist` |
| Bounds safety in C code | `adopt-c-bounds-safety` |

## Common questions

**Will it fill my code with `~Copyable`?**
No. Most slow code has a copy or a lookup too many, and that is where it starts. A new type goes in only when a measurement
justifies it.

**Where do the numbers come from?**
From tests written for this skill with Swift 6.4.4 on an Apple silicon Mac. They show which costs are large, not what your
app will win: the skill measures yours.

**And moving work off the main actor?**
That is [Concurrency Swift](concurrency-swift.md). Moving slow code to another thread hides the wait; this skill removes the
work.
