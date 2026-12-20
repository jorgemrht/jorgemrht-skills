---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

My Swift package stopped building after I bumped it to swift-tools-version 6.4. The library target is called ThemeKit and the error is:

error: static property 'standard' is not concurrency-safe because non-'Sendable' type 'Palette' may have shared mutable state

Here's the code:

```swift
public struct Palette {
    public var accent: Color
    public var background: Color
    public init(accent: Color, background: Color) { self.accent = accent; self.background = background }
}

public struct Color {
    public var red, green, blue: Double
    public init(red: Double, green: Double, blue: Double) { self.red = red; self.green = green; self.blue = blue }
}

public enum Themes {
    public static let standard = Palette(accent: Color(red: 0, green: 0.4, blue: 1), background: Color(red: 1, green: 1, blue: 1))
}
```

A friend said to just add `.defaultIsolation(MainActor.self)` to the target and the error goes away. Should I do that? What's the right fix?
