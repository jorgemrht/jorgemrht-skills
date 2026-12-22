---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

TestFlight users see most covers missing, and sometimes a book with another book's cover. I can't reproduce it from Xcode and all our tests pass. We are on Xcode 27.3, Swift 6 mode. What is wrong here?

```swift
nonisolated struct CoverLoader: Sendable {
    let download: @Sendable (String) async throws -> [UInt8]

    @concurrent func covers(for ids: [String]) async -> [[UInt8]?] {
        await withTaskGroup(of: (Int, [UInt8]?).self) { group in
            for (index, id) in ids.enumerated() {
                group.addTask {
                    do {
                        return (index, try await download(id))
                    } catch {
                        return (index, nil)
                    }
                }
            }
            var covers = [[UInt8]?](repeating: nil, count: ids.count)
            for await (index, cover) in group {
                covers[index] = cover
            }
            return covers
        }
    }
}
```
