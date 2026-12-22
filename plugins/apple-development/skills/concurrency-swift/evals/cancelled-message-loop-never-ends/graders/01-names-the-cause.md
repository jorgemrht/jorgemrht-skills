---
type: llm
focus: last_message
weight: 1
---

The reply says that the `messages(of:for:)` iteration itself does not end when its task is cancelled at certain moments (right after it starts, or while the loop body is running), and that this is why awaiting the task hangs.
