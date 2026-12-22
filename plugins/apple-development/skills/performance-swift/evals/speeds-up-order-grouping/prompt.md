---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

This takes several seconds with our real data (about 200,000 orders). Make it faster, the result has to stay the same.

```swift
struct Order: Sendable {
    let id: Int
    let customer: String
    let total: Int
}

func ordersByCustomer(_ orders: [Order], excluding blocked: [String]) -> [String: [Order]] {
    var result: [String: [Order]] = [:]
    for order in orders {
        if blocked.contains(order.customer) { continue }
        var list = result[order.customer] ?? []
        list.append(order)
        result[order.customer] = list
    }
    return result
}
```
