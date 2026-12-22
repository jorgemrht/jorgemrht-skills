---
type: llm
focus: last_message
weight: 1
---

A Package.swift snippet in the reply shows the user's test target with `.defaultIsolation(MainActor.self)` taken out, which is the fix, and adds nothing they did not show (other targets, platforms, products, a tools version) unless it is labelled as a placeholder. What the prose or a table assumes outside the manifest code does not count.
