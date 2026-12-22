# Payments and business model

Section 3 of the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), as of October 16,
2026. Rules on external payment differ by storefront and change often: read 3.1.1(a) and 3.1.3 again before you call
anything a BLOCKER. Read [SKILL.md](../SKILL.md) first.

## Which payment is allowed

| What is sold | Payment |
|---|---|
| Features, content, levels, currency, a subscription, tips to creators, boosts, digital gift cards | In-app purchase (3.1.1) |
| Physical goods, or services used outside the app | **Not** in-app purchase: Apple Pay or a card (3.1.3(e)) |
| A live service between two people (a lesson, a consultation) | Either; one to a few or to many must use in-app purchase (3.1.3(d)) |
| Content bought on another platform or on your site | May be opened if it is also sold as in-app purchase in the app (3.1.3(b)) |
| Magazines, books, audio, music, video already bought ("reader" apps) | May be opened without selling it; a link to manage the account needs an entitlement (3.1.3(a)) |
| Sold only to organizations for their staff or students | May be opened; sales to consumers or families use in-app purchase (3.1.3(c)) |
| A free companion to a paid web tool (VoIP, storage, email, hosting) | No in-app purchase if nothing is sold and nothing points to buying outside (3.1.3(f)) |
| Donations | Approved nonprofits, with Apple Pay; others collect outside the app (3.2.1(vi), 3.2.2(iv)) |
| A gift of money between people | Optional and 100% to the receiver; if it gets digital content, in-app purchase (3.2.1(vii)) |

- **Links and buttons to pay elsewhere**: allowed in United States storefront apps with no entitlement. Elsewhere they
  need the entitlement for that region, or they are a breach, and so is metadata that points there. So find the condition
  around the link: shown by `Storefront.current` it may be right, shown to everyone it is a BLOCKER.
- **No other unlocking**: licence keys, codes, QR codes, crypto (3.1.1). Offer codes are App Store ones.
- A backend flag that unlocks the paid tier needs a purchase behind it that the reviewer can make.

## The subscription screen (3.1.2)

Check what the person sees before the purchase. The first two are on the screen itself, clear and easy to notice; the links
can be one tap away ([Program License Agreement, Schedule 2, 3.8(b)](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/)):

- the title, the length and the price of the subscription, and the price per unit where it applies;
- what the user gets for it (3.1.2(c));
- working links to the **privacy policy and the terms of use**, inside the app. Terms can be Apple's standard licence
  agreement; then link it.

And that:

- **The amount billed is the clearest price.** A big "$4.99 / month" over a small "billed $59.88 yearly" misleads.
- **A trial says how long it lasts and what is charged after.** Read `introductoryOffer` and the eligibility from
  StoreKit; do not write "7 days free" by hand.
- **Prices come from StoreKit** (`Product.displayPrice`): a price written in the code is wrong in other countries.
- The screen can be closed, and the close button is visible from the start.
- The period is at least seven days, it works on all the user's devices, and nobody can subscribe twice to the
  same thing by accident (one subscription group). People who paid for the app before keep what they paid for.

`SubscriptionStoreView` shows the title, price and period by itself; add the policy links and the restore button with
`.storeButton(.visible, for: .policies, .restorePurchases)` and
`.subscriptionStorePolicyDestination(url:for:)`. That last modifier is not on tvOS: there, show the policies on a
screen of your own.

```swift
import StoreKit
import SwiftUI

struct PaywallView: View {
    let groupID: String
    let privacyURL: URL
    let termsURL: URL

    var body: some View {
        SubscriptionStoreView(groupID: groupID)
            .storeButton(.visible, for: .policies, .restorePurchases)
            .subscriptionStorePolicyDestination(url: privacyURL, for: .privacyPolicy)
            .subscriptionStorePolicyDestination(url: termsURL, for: .termsOfService)
    }
}
```

## Restore, and products that load

- **Offer a way to restore** what can be restored (3.1.1; report it with that number, apart from the 3.1.2 terms).
  `Transaction.currentEntitlements` already gives access on a new device, but keep a visible button that calls
  `AppStore.sync()`. Consumables are not restored.
- Bought currency and credits do not expire (3.1.1).
- **A paywall that stays empty is a 2.1 rejection.** Check what appears when `Product.products(for:)` returns nothing or
  throws: a message and a retry, never a blank screen or an endless spinner. App Review buys in the sandbox.
- MANUAL: the Paid Apps Agreement is active; each product is complete and submitted with the version; a product limited
  to some countries or devices is explained in the notes
  ([Configure in-app purchases for review](https://developer.apple.com/help/app-review/before-submitting-for-review/configure-in-app-purchases)).

## Other rules on money

- **Loot boxes** show the odds of each kind of item before the purchase (3.1.1).
- **A free trial with no subscription** is a non-consumable at price 0 named "XX-day Trial", and says what stops working
  and what it costs next (3.1.1).
- **Ratings**: use `requestReview` (`RequestReviewAction`). No custom star prompt (5.6.1), and nothing unlocked for
  rating, sharing or installing another app (3.2.2(x), 3.1.2(a)).
- **Loans**: maximum APR of 36% with fees, not all due in 60 days or less, and every term shown (3.2.2(ix)).
- **Crypto**: wallets from an organization account; no mining on the device; exchanges only where licensed; no coins
  for tasks (3.1.5).
- **Do not sell what the system gives**: push, the camera, iCloud storage, Screen Time (4.10).
- **Apple Pay for recurring payments** shows the period, that it goes on until cancelled, what is included, the amount and how to
  cancel (4.9).
- **Trading** apps come from the financial institution, with licences where they are offered (3.2.1(viii)); binary
  options are not allowed (3.2.2(viii)).
