---
type: llm
focus: last_message
weight: 1
---

The reply advises against .defaultIsolation(MainActor.self) on the library target: it would make Themes.standard main-actor isolated, so nonisolated client code could no longer read it synchronously, and SE-0466 says MainActor default is not meant for libraries.
