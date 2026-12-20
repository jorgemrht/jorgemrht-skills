---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

My Swift Testing suite got way slower after I changed my package manifest. Before the change `swift test` took about 40 seconds, now it's over 3 minutes. The only thing I changed in Package.swift was this on the test target, because I was getting a bunch of "call to main actor-isolated" errors from tests that touch my view models:

```swift
.testTarget(
    name: "ShopTests",
    dependencies: ["Shop"],
    swiftSettings: [.defaultIsolation(MainActor.self)]
)
```

Most tests are synchronous parsing and pricing tests that have nothing to do with the UI. Why did it get slow and what should I do instead?
