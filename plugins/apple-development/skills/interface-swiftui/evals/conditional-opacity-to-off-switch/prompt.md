---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

This row flickers and loses its text field contents every time `isDisabled` changes. Fix it, iOS 27 only.

```swift
struct ReminderRow: View {
    let reminder: Reminder
    let isDisabled: Bool
    @State private var note = ""

    var body: some View {
        if isDisabled {
            content.opacity(0.5)
        } else {
            content
        }
    }

    private var content: some View {
        HStack {
            Image(systemName: reminder.isDone ? "checkmark.circle.fill" : "circle")
            TextField("Note", text: $note)
        }
    }
}
```
