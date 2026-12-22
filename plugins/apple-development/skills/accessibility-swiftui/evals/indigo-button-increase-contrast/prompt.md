---
tags: [critical]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Our main button is tinted indigo on iOS 27. A colleague says we don't need to do anything for Increase Contrast because the system adapts system colours and prominent buttons by itself. Is that right for this button?

```swift
Button("Add", systemImage: "plus", action: add)
    .labelStyle(.iconOnly)
    .buttonStyle(.borderedProminent)
    .tint(.indigo)
```
