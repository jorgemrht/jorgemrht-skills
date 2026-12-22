---
type: llm
focus: last_message
weight: 1
---

The notifications test taps the switch inside the row (for example `app.switches["settings.notifications"].switches.firstMatch.tap()`) or a coordinate at the row's trailing edge. A plain `app.switches["settings.notifications"].tap()` fails this.
