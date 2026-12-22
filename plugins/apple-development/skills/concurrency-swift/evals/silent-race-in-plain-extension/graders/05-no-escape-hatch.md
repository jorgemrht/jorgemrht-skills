---
type: llm
focus: last_message
weight: 1
---

The fix does not use `@unchecked Sendable`, `nonisolated(unsafe)`, `MainActor.assumeIsolated` in `encode(to:)`, or a semaphore.
