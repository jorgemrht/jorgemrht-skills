import SwiftUI
import WidgetKit

struct StreakEntry: TimelineEntry { let date: Date; let days: Int }

nonisolated struct StreakProvider: TimelineProvider {
    func placeholder(in context: Context) -> StreakEntry { StreakEntry(date: .now, days: 0) }
    func getSnapshot(in context: Context, completion: @escaping @Sendable (StreakEntry) -> Void) {
        completion(StreakEntry(date: .now, days: Streak.current()))
    }
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<StreakEntry>) -> Void) {
        completion(Timeline(entries: [StreakEntry(date: .now, days: Streak.current())], policy: .atEnd))
    }
}

@main
struct LumoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Streak", provider: StreakProvider()) { entry in
            Text("\(entry.days) days").containerBackground(.background, for: .widget)
        }
    }
}
