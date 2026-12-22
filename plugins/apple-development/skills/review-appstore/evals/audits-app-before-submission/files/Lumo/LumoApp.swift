import SwiftUI

@main
struct LumoApp: App {
    @AppStorage("hasSeenIntro") private var hasSeenIntro = false

    var body: some Scene {
        WindowGroup {
            if hasSeenIntro {
                TabView {
                    Tab("Plans", systemImage: "star") { PaywallView() }
                    Tab("Settings", systemImage: "gear") { SettingsView() }
                }
            } else {
                SignInView(finish: { hasSeenIntro = true })
            }
        }
    }
}
