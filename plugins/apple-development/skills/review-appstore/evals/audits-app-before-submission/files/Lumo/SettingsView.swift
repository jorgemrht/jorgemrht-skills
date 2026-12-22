import SwiftUI

struct SettingsView: View {
    var body: some View {
        List {
            Button("Sign out") { }
            Link("To delete your account, email support", destination: URL(string: "mailto:help@example.com")!)
        }
    }
}
