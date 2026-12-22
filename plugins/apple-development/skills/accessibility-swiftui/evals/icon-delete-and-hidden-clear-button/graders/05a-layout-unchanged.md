---
type: llm
focus: last_message
weight: 1
---

The layout stays as it was: the field keeps its padding(8), rounded background and internal layout, and no control added to the row (the Delete button included) changes the row's height or takes more width than its natural size plus standard spacing: no frame or padding makes it larger. A hit region grown with `contentShape` takes no layout space, so it does not count as a change here. The field giving up that natural width to the new button is expected.
