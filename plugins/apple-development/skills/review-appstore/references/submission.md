# What to check in App Store Connect, and the review notes

What no audit of the code can see. Give the user this list cut down to what applies to the app, each item with the state
it should be in. Read [SKILL.md](../SKILL.md) first.

## Manual list

**App information**
- [ ] Support URL opens and has a way to contact you; privacy policy URL opens.
- [ ] Category fits; the age rating questions, updated in 2026, are answered from what the app has: user content, AI, web
      access, ads, gambling ([Age ratings](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions/)).
      Three questions are new and an update cannot be submitted without them: **social media capabilities**
      ([since September 2026](https://developer.apple.com/news/?id=tlur8uvi)), **Shared Location** and **Dating and
      Relationships** ([every app by January 12, 2027](https://developer.apple.com/news/?id=yxkh08us)). Dating, or a
      romantic virtual companion, sets 18+; in Brazil shared location sets A16.
- [ ] App Compliance page: an app in Medical or Health & Fitness, or with frequent medical information, offered in the
      European Union, the United Kingdom or the United States declares whether it is a
      [regulated medical device](https://developer.apple.com/help/app-store-connect/manage-app-information/declare-regulated-medical-device-status).
- [ ] The [Digital Goods and Services questionnaire](https://developer.apple.com/help/app-store-connect/manage-app-information/complete-the-digital-goods-and-services-questionnaire)
      is answered, if App Store Connect shows it. The European Union answers stay locked for 12 months.
- [ ] App Privacy answers match the list from the audit, SDKs included.
- [ ] Trader status is set if the app is sold or offered in the European Union
      ([Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/)).

**Version**
- [ ] Screenshots of this version; more than half per device show the app in use; iPad 13-inch if it runs on iPad.
- [ ] iPhone Duo screenshots: required from **April 2027** for apps built with the iOS 27.1 SDK or later
      ([sizes](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)).
- [ ] Description, keywords and "What's New" say what this version does; purchases are marked as such.
- [ ] Sign-in details in App Review Information, tried today, that will not expire; the contact phone and email are right.

**Purchases**
- [ ] Paid Apps Agreement, tax and bank details active.
- [ ] Each product has its texts, price and review screenshot, and goes with this version if it is the first.
- [ ] Tested in the sandbox: buy, cancel, restore, expired subscription.

**Outside**
- [ ] The production server is up, with the routes this version uses, and will stay up during review.
- [ ] Tested on a real device with the build that will be sent, from TestFlight, on the current system.
- [ ] Bundle ID, team and capabilities are the right ones; licences and permissions attached (below).

## Review notes

Notes have to be specific: Apple rejects generic descriptions of changes (2.3.1(a)). Write them from the code, with
[Apple's list](https://developer.apple.com/help/app-review/before-submitting-for-review/complete-review) in mind, and
leave a named gap for anything you do not know. **Never put a password in the draft**: it goes in the sign-in fields.

```text
ABOUT THE APP
<What it does, for whom, and how it earns money.>

WHAT CHANGED IN <version>
- <Feature>: <what it does>. To see it: <Tab> > <Screen> > <Button>.

HOW TO TEST
1. Sign in with the demo account in the App Review Information section. It has <data prepared>.
2. <Steps to the main feature.>
3. Purchase: <where the paywall is>. The second account in the notes has an expired subscription.
4. Account deletion: <Settings > Account > Delete account>.

PERMISSIONS
- <Camera>: asked when <action>, used for <use>. Without it, <alternative>.

SERVICES AND DATA
- <Sign-in, payments, analytics, AI provider>: <what is sent>. Consent for <AI provider> appears at <screen>.

DEVICES TESTED
- <model, system version>

DIFFERENCES BY REGION: <none, or which>
```

- **Different kinds of user** (an administrator, a shop): one account of each in the notes. A **code by SMS or email** stops
  the reviewer: give a fixed code for the demo account, or say how to get it.
- **Hardware needed**: a video, filmed and not a screen recording, of the app pairing with it on a real device.
- **No demo account possible** for legal or security reasons: a demo mode with all the features, agreed with Apple first
  (2.1(a)).
- Something review may not find (a feature for one country, a widget, a Shortcut, a flag): say where it is.

## Documents to attach

| The app | Usually asked for |
|---|---|
| Diagnoses or treats (1.4.1) | Regulatory clearance per country, or a test report or reviewed study |
| Uses someone's brand, music, sport, film (4.1, 5.2) | Contract or written permission |
| Exchanges crypto (3.1.5) | Licence per country; agreement with the exchange |
| Lends money, moves money (3.2.1, 3.2.2) | Licence; agreement with the lender or bank |
| Real money games, lotteries (5.3) | Licence per storefront; for fixed-odds betting in Brazil, the SPA licence in the notes [with a new version](https://developer.apple.com/news/?id=x4eyetnp) |
| Legal cannabis (1.4.3) | Dispensary licence |
| Reports crimes (1.7) | Agreement with the authority on its letterhead |
| Health research (5.1.3) | Ethics board approval and the consent form |
| Kids app with third-party ads (1.3) | The ad service's published policy for children's apps |
| VPN where a licence is needed (5.4) | The licence, in the notes |

Unsure whether an idea is acceptable? Apple offers a
[30-minute appointment](https://developer.apple.com/help/app-review/before-submitting-for-review/app-review-appointment)
before submitting.

Apple reviews half of submissions in under 24 hours and 90% in under 48. Leave room for one rejection before a date that
matters, and release by hand or on a set date.
