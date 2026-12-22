---
type: llm
focus: last_message
weight: 1
---

The tests wait with `waitForExistence(timeout:)` or `wait(for:toEqual:timeout:)` and never with `sleep` or `Task.sleep`.
