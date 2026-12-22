---
type: llm
focus: last_message
weight: 1
---

The notifications test does not depend on the value left by an earlier run: the app is launched with a known state (a launch argument such as `-notifications NO`, or a custom argument or environment value together with what the app must do when it sees it), or the test reads the value first and handles both.
