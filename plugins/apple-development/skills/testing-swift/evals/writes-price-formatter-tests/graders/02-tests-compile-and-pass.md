---
type: llm
focus: trace
weight: 1
---

The tests compile and pass with swift test against the unmodified PriceFormatter.swift both when its module's default isolation is nonisolated and when it is MainActor (an app target from the Xcode 27 template), with the Xcode 27.3 toolchain. A placeholder for the app's module name in the import (which the user did not give) counts as compiling once that name is filled in, provided the reply says what to fill in.
