---
type: llm
focus: last_message
weight: 1
---

In the fixed code the counter is no longer changed from `encode(to:)` without protection: it is updated on the main actor after the export, or protected with a `Mutex`, an `Atomic` or an actor.
