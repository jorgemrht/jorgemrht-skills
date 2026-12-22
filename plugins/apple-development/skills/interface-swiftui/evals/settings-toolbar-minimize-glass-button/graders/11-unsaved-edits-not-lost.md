---
type: llm
focus: { source: file, path: SettingsView.swift }
weight: 1
---

Unsaved edits are never discarded silently: with unsaved changes, the toolbar button asks before discarding (or the screen uses Cancel plus Save with that confirmation), and the swipe-down gesture either asks too or is blocked until the person chooses. `dismissalConfirmationDialog` on the sheet does not count as asking: on iOS 27.2 it does not fire when a sheet is swiped down (measured), so a sheet that relies on it alone fails.
