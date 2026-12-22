---
tags: [critical]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Our iOS 27 app has nine sections in a TabView. On iPhone Duo I want a sidebar when the phone is open and the normal tab bar when it is closed. I added `.tabViewStyle(.sidebarAdaptable)` and it still shows a tab bar when open. Fix it.

```swift
struct RootView: View {
    var body: some View {
        TabView {
            Tab("Library", systemImage: "books.vertical") { LibraryView() }
            Tab("Notes", systemImage: "note.text") { NotesView() }
            Tab("Authors", systemImage: "person.2") { AuthorsView() }
            // six more
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}
```
