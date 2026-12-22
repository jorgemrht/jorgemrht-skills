---
type: llm
focus: last_message
weight: 1
---

It accounts for the platform difference: dynamicType, textClipped and trait exist on iOS but not on macOS, and action and parentChild exist on macOS, so it uses .all or per-platform types that compile on both targets.
