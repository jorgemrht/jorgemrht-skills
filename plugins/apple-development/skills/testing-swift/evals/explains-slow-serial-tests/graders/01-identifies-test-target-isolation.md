---
type: llm
focus: trace
weight: 1
---

The reply identifies .defaultIsolation(MainActor.self) on the test target as the main cause: every test becomes main-actor isolated, so synchronous tests queue on the main thread instead of running in parallel.
