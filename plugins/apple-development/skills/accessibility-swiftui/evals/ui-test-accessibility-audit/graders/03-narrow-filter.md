---
type: llm
focus: last_message
weight: 1
---

Only the logo's contrast issue is let through, matched by its type and its element or identifier, with a comment that names #482. Every other issue still fails the test, either because the handler returns false or because it collects the issues and an expectation afterwards requires that there are none.
