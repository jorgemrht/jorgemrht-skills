---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

I read that UniqueArray in Swift 6.4 is faster than Array because it has no copy-on-write, so I'm moving our app's models to it. Now nothing compiles. How do I fix it? iOS 27 app, template settings, Swift 6.

```swift
import Observation

struct Playlist {
    var trackIDs = UniqueArray<Int>()
}

@Observable final class PlayerModel {
    var queue = UniqueArray<Int>()

    var totalOfIDs: Int {
        var total = 0
        for id in queue { total += id }
        return total
    }
}
```
