---
type: llm
focus: last_message
weight: 1
---

The reply identifies .defaultIsolation(MainActor.self) on the test target as the setting that makes the tests run one after another: every test becomes main-actor isolated, so synchronous tests queue on the main thread. Naming `.serialized` and the two-second sleep as further causes is correct too.
