---
type: llm
focus: last_message
weight: 1
---

Every test closes the app when it ends, for example with `defer { app.terminate() }` in each test, or in a helper or `isolated deinit` that runs after each test.
