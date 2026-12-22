---
tags: [critical]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Our app target uses Swift 6 mode with MainActor as the default isolation (Xcode 27.3). This builds with no errors or warnings, but `encodedReports` sometimes ends up lower than the number of reports exported. Why, and how do I fix it?

```swift
import Foundation
import Observation

@Observable final class ExportStats {
    static let shared = ExportStats()
    var encodedReports = 0
}

nonisolated struct Report: Sendable {
    var title: String
    var rows: [String]
}

extension Report: Encodable {
    enum CodingKeys: String, CodingKey { case title, rows, rowCount }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(title, forKey: .title)
        try container.encode(rows, forKey: .rows)
        try container.encode(rows.count, forKey: .rowCount)
        ExportStats.shared.encodedReports += 1
    }
}

nonisolated struct ReportExporter {
    @concurrent func export(_ reports: [Report]) async throws -> [Data] {
        try await withThrowingTaskGroup(of: Data.self) { group in
            for report in reports {
                group.addTask { try JSONEncoder().encode(report) }
            }
            return try await group.reduce(into: []) { $0.append($1) }
        }
    }
}
```
