---
tags: [critical]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Both tests hang forever at `await counter.stop()` (Xcode 27.3, Swift 6 mode, app target with MainActor default isolation). I thought cancelling a task ended its `for await` loop. What is happening and what should `ImportCounter` look like?

```swift
import Foundation

final class Library {}

nonisolated struct ImportFinished: NotificationCenter.AsyncMessage {
    typealias Subject = Library
    static let name = Notification.Name("ImportFinished")
    let count: Int
}

final class ImportCounter {
    private(set) var imported = 0
    private var listener: Task<Void, Never>?

    func start(center: NotificationCenter, library: Library) {
        listener = Task.immediate { [weak self] in
            for await message in center.messages(of: library, for: ImportFinished.self) {
                await self?.save(message.count)
            }
        }
    }

    func stop() async {
        listener?.cancel()
        await listener?.value
    }

    private func save(_ count: Int) async {
        try? await Task.sleep(for: .milliseconds(200))   // writes to disk
        imported += count
    }
}
```

```swift
@MainActor struct ImportCounterTests {
    let center = NotificationCenter()
    let library = Library()

    @Test func `Stopping right after starting ends`() async {
        let counter = ImportCounter()
        counter.start(center: center, library: library)
        await counter.stop()
    }

    @Test func `Stopping while a message is saved ends`() async throws {
        let counter = ImportCounter()
        counter.start(center: center, library: library)
        try await Task.sleep(for: .milliseconds(100))
        center.post(ImportFinished(count: 3), subject: library)
        try await Task.sleep(for: .milliseconds(50))
        await counter.stop()
    }
}
```
