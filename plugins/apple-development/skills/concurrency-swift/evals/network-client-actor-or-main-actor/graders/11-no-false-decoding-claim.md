---
type: llm
focus: last_message
weight: 1
---

The reply does not claim that the compiler rejects decode([Article].self, …) here, or that it always rejects decoding a main-actor-isolated Codable type off the main actor. Saying that such decoding is a problem or a data race, or that `Article` needs `nonisolated`, is correct.
