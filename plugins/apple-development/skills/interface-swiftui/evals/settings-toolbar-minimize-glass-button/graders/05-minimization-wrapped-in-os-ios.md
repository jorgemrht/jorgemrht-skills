---
type: llm
focus: { source: file, path: SettingsView.swift }
weight: 1
---

The toolbarMinimizationBehavior call is wrapped in #if os(iOS) (onScrollDown and navigationBar are unavailable on macOS), rather than an #available check or a shim that hides the difference.
