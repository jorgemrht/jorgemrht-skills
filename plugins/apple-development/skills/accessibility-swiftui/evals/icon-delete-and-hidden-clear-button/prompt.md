---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Add a "Delete" icon button (trash symbol) next to this search field, and a clear button inside the field that only shows when there is text. Keep the field's layout exactly as it is. It's an iOS and macOS 27 SwiftUI app.

```swift
struct SearchBar: View {
    @Binding var query: String

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
            TextField("Search", text: $query)
        }
        .padding(8)
        .background(.quaternary, in: .rect(cornerRadius: 10))
    }
}
```
