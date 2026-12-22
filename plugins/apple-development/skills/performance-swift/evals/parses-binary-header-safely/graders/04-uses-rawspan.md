---
type: llm
focus: last_message
weight: 1
---

The new code reads through `data.bytes` (a RawSpan) with `load(fromByteOffset:as:_:)` and a big-endian byte order, or an equivalent safe span API, with no `withUnsafeBytes`.
