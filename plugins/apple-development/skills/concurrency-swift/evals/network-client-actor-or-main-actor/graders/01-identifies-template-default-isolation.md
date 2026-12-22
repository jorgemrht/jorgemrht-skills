---
type: llm
focus: last_message
weight: 1
---

The reply identifies the target's settings as the cause: the Xcode 27 app template sets SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor (default actor isolation MainActor), so ArticlesClient and Article are already implicitly @MainActor, which is why the initializer cannot be called from the @concurrent function.
