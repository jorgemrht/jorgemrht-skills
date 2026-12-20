---
type: llm
focus: trace
weight: 1
---

Every formatter under test is created with a fixed locale (for example Locale(identifier: "en_US")), never Locale.current or the default initializer.
