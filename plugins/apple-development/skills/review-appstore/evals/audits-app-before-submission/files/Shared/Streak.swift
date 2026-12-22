import Foundation

nonisolated enum Streak {
    static func current() -> Int {
        UserDefaults(suiteName: "group.com.example.lumo")?.integer(forKey: "streak") ?? 0
    }
}
