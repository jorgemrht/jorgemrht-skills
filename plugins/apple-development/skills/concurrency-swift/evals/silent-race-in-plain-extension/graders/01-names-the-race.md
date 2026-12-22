---
type: llm
focus: last_message
weight: 1
---

The reply says there is a data race on `encodedReports`: `encode(to:)` runs off the main actor, in parallel, from the task group.
