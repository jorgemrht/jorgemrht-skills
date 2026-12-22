---
tags: [critical]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Write UI tests with Swift Testing for our iOS 27 app (Xcode 27.3). There is no project here, so give me the whole file in your reply. I need three tests: the settings screen opens, the profile screen opens, and notifications can be turned on in settings.

The app starts with two buttons, identifiers `settings` and `profile`. The screens have the titles `settings.title` and `profile.title`. This is the settings screen:

```swift
struct SettingsView: View {
    @AppStorage("notifications") private var notifications = false

    var body: some View {
        Form {
            Text("Settings").accessibilityIdentifier("settings.title")
            Toggle("Notifications", isOn: $notifications)
                .accessibilityIdentifier("settings.notifications")
        }
    }
}
```
