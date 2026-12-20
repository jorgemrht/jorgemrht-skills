import Foundation

enum DiscountError: Error, Equatable {
    case outOfRange(Int)
}

/// Formats prices stored as whole cents for display in the cart and on receipts.
struct PriceFormatter {
    let locale: Locale
    let currencyCode: String

    init(locale: Locale = .current, currencyCode: String = "USD") {
        self.locale = locale
        self.currencyCode = currencyCode
    }

    /// Returns the price after an optional percentage discount, rounded to the nearest cent
    /// (half a cent rounds away from zero), formatted as currency.
    func string(cents: Int, discountPercent: Int = 0) throws(DiscountError) -> String {
        guard (0...100).contains(discountPercent) else {
            throw .outOfRange(discountPercent)
        }
        let discounted = Decimal(cents) * Decimal(100 - discountPercent) / 100
        var rounded = Decimal()
        var value = discounted
        NSDecimalRound(&rounded, &value, 0, .plain)
        let amount = rounded / 100
        return amount.formatted(.currency(code: currencyCode).locale(locale))
    }
}
