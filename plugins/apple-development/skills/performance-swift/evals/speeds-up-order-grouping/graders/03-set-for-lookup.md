---
type: llm
focus: last_message
weight: 1
---

The final code turns `blocked` into a `Set` once, before the loop, or takes a `Set`, instead of calling `contains` on the array for each order.
