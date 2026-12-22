---
type: llm
focus: { source: file, path: PriceFormatterTests.swift }
weight: 1
---

Invalid discount percentages (below 0 and above 100) are tested with #expect(throws: DiscountError.outOfRange(n)) against the specific error value, not just any error.
