---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Rewrite this without unsafe pointers. It sometimes crashes in production. Swift 6.4, deployment target iOS 27.

```swift
import Foundation

struct ChunkHeader: Equatable {
    var kind: UInt8
    var length: UInt32
    var checksum: UInt16

    init(_ data: Data) {
        kind = data[0]
        length = data.withUnsafeBytes { UInt32(bigEndian: $0.load(fromByteOffset: 1, as: UInt32.self)) }
        checksum = data.withUnsafeBytes { UInt16(bigEndian: $0.load(fromByteOffset: 5, as: UInt16.self)) }
    }
}
```
