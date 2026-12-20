import Testing
import Foundation
@testable import Shop

struct DiscountTests {
    @Test(arguments: zip([1_000, 2_500, 4_999, 10_000], [900, 2_250, 4_500]))
    func testDiscount(cents: Int, expected: Int) {
        #expect(Pricing.apply(percent: 10, to: cents) == expected)
    }

    @Test(arguments: [5, 15, 30])
    func testPercentages(percent: Int) {
        #expect(Pricing.apply(percent: percent, to: 2_000) == 2_000 - 2_000 * percent / 100)
        #expect(Pricing.apply(percent: percent, to: 2_000) >= 0)
    }

    @Test(arguments: [0, 4_999, 5_000, 12_000])
    func testShipping(cents: Int) {
        if cents >= Pricing.freeShippingThreshold {
            #expect(Pricing.shippingCost(forCents: cents) == 0)
        } else {
            #expect(Pricing.shippingCost(forCents: cents) == Pricing.standardShipping)
        }
    }

    @Test(.serialized)
    func testCoupon() {
        guard let coupon = Coupon(code: "SPRING10") else {
            Issue.record("coupon missing")
            return
        }
        #expect(coupon.percent == 10)
    }

    @Test func testCouponRefresh() async throws {
        let store = CouponStore()
        store.refresh()
        try await Task.sleep(for: .seconds(1))
        #expect(store.coupons.isEmpty == false)
    }
}
