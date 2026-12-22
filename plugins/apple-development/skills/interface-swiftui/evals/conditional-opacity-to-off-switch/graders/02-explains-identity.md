---
type: llm
focus: last_message
weight: 1
---

The reply explains that the two branches are two different views to SwiftUI, so each flip destroys and recreates the HStack and its TextField: the field loses focus and editing, any state inside the branch resets, and the swap animates as a removal and an insertion, which is the flicker. It does not claim that the row's own @State note is reset by the branch; if it addresses the lost text, it says the text survives the branch swap and points at the parent recreating the row or at the lost editing state.
