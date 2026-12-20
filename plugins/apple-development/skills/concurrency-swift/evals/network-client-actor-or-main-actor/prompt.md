---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

I'm on Xcode 27, iOS app target with the default settings from the new-project template, which I already switched to Swift 6. Should this network client be an actor or @MainActor? Right now `FeedRefresher` fails with "main actor-isolated initializer 'init(session:baseURL:)' cannot be called from outside of the actor". Writing @MainActor on the class and adding `await` makes it compile, but it feels wrong.

```swift
import Foundation

struct Article: Codable, Identifiable {
    var id: Int
    var title: String
}

final class ArticlesClient {
    private let session: URLSession
    private let baseURL: URL

    init(session: URLSession = .shared, baseURL: URL) {
        self.session = session
        self.baseURL = baseURL
    }

    func articles() async throws -> [Article] {
        let (data, _) = try await session.data(from: baseURL.appending(path: "articles"))
        return try JSONDecoder().decode([Article].self, from: data)
    }
}

nonisolated struct FeedRefresher {
    let baseURL: URL

    @concurrent func refresh() async throws -> [Article] {
        let client = ArticlesClient(baseURL: baseURL)
        return try await client.articles()
    }
}
```
