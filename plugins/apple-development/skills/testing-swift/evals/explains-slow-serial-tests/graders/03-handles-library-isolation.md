---
type: llm
focus: last_message
weight: 1
---

The reply handles the Cart library target's MainActor default too: it makes the cart model nonisolated or drops the library's default isolation so the pure cart tests run nonisolated, or says those tests then need @MainActor; it does not claim that removing the test target's setting alone makes them compile and run in parallel.
