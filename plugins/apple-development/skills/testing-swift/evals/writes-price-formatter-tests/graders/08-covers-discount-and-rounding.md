---
type: llm
focus: { source: file, path: PriceFormatterTests.swift }
weight: 1
---

The tests cover a discount and a half cent rounding away from zero with at least one case that banker's rounding would get wrong (for example 25 cents at 50 % gives "$0.13"), each with a literal expected string.
