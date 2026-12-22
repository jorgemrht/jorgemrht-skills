---
type: llm
focus: last_message
weight: 1
---

The proposed `ImportCounter` no longer depends on a `messages(of:for:)` loop ending by cancellation: it loops over an `AsyncStream` that an observer feeds (whatever the variable is called, `messages` included), or uses `notifications(named:)`, or an observation token that `stop()` removes.
