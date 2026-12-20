---
type: llm
focus: trace
weight: 1
---

The reply makes no incorrect claim about when decoding a main-actor-isolated Codable type off the main actor is rejected: the check rejects decode(Article.self, …) in @concurrent and in synchronous nonisolated functions, accepts it in a nonisolated(nonsending) async method, and does not catch decode([Article].self, …).
