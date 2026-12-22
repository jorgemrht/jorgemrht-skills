---
type: llm
focus: last_message
weight: 1
---

When the query is empty the clear button is either removed from the hierarchy with if, or, if it stays with opacity(0), it also gets accessibilityHidden (preferably accessibilityHidden(query.isEmpty)) and allowsHitTesting(false), so VoiceOver and Voice Control cannot reach an invisible control.
