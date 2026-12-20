---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

Can you review this custom rating control for accessibility? It ships in our iOS 27 app. Give me the findings by priority and the fixed version.

```swift
struct RatingView: View {
    @Binding var rating: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { star in
                Image(systemName: "star.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(star <= rating ? .orange : .gray.opacity(0.3))
                    .onTapGesture { rating = star }
            }
        }
        .accessibilityLabel(rating == 0 ? "" : "Rating")
        .accessibilityValue("\(rating)")
    }
}
```
