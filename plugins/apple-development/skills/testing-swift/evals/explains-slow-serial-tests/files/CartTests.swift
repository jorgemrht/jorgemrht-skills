import Testing
@testable import Cart

@Suite(.serialized)
struct CartTests {
    @Test func `Empty cart totals zero`() {
        #expect(Cart().totalCents == 0)
    }

    @Test(arguments: [(quantity: 1, total: 250), (quantity: 3, total: 750), (quantity: 40, total: 9_000)])
    func `Applies bulk pricing`(quantity: Int, total: Int) {
        var cart = Cart()
        cart.add(.coffee, quantity: quantity)
        #expect(cart.totalCents == total)
    }

    @Test func `Removing the last item empties the cart`() {
        var cart = Cart()
        cart.add(.coffee, quantity: 1)
        cart.remove(.coffee)
        #expect(cart.items.isEmpty)
    }

    @Test func `Checkout model shows the receipt after paying`() async throws {
        let model = CheckoutModel(cart: Cart(items: [.coffee: 2]), payments: FakePayments())
        model.pay()
        try await Task.sleep(for: .seconds(2))
        #expect(model.receipt != nil)
    }
}
