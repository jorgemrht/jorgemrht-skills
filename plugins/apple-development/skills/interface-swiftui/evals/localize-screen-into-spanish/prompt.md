---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Localize this SwiftUI screen into Spanish. English stays the source language. The project has no string catalog yet. Give me the updated Swift file and the Localizable.xcstrings content.

```swift
struct InboxView: View {
    let messages: [Message]
    @State private var isConfirmingClear = false

    var body: some View {
        List(messages) { message in
            Text(message.subject)
        }
        .navigationTitle("Inbox")
        .overlay {
            if messages.isEmpty {
                ContentUnavailableView("No Messages", systemImage: "tray", description: Text("New mail will show up here."))
            }
        }
        .toolbar {
            Button("Clear All", systemImage: "trash") { isConfirmingClear = true }
        }
        .confirmationDialog("Delete all " + String(messages.count) + " messages?", isPresented: $isConfirmingClear) {
            Button("Delete", role: .destructive) { }
        }
    }
}
```
