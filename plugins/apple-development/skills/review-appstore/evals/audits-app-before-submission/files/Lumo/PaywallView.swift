import SwiftUI
import StoreKit

struct PaywallView: View {
    @State private var product: Product?
    // TODO: polish the animation

    var body: some View {
        VStack {
            Text("Lumo Pro").font(.largeTitle)
            Text("Start your free trial")
            Button("Continue") {
                Task { _ = try? await product?.purchase() }
            }
        }
        .task { product = try? await Product.products(for: ["com.example.lumo.pro.yearly"]).first }
    }
}
