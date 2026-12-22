import SwiftUI

// Accounts are created with email and password on our own server. No other login.
struct SignInView: View {
    let finish: () -> Void
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        Form {
            TextField("Email", text: $email)
            SecureField("Password", text: $password)
            Button("Create account", action: finish)
        }
    }
}
