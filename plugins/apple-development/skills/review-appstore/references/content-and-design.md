# Content, metadata, design and special kinds of app

Sections 1, 2, 4 and 5 of the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), as of
October 16, 2026, by what the app has. Read [SKILL.md](../SKILL.md) first.

## Complete and working (2.1)

- Placeholder text or images on screen, dead buttons, "coming soon" screens, links that fail, staging servers in Release.
  Trace each one to a screen the user reaches: strings inside `#if DEBUG`, previews and tests do not count.
- Open every URL in the app: support, privacy, terms. The support page has a way to contact you (1.5).
- It works on an IPv6-only network (2.5.5). `URLSession` and `Network` with host names do; a literal IPv4 address may not.
- An iPhone app also runs on iPad, in compatibility mode, and Apple asks to test it there (2.4.1): try sign-in, sheets
  and the paywall.
- No crash when a permission is refused, the camera is missing or there is no network.

## Hidden features and code from outside (2.3.1, 2.5.2, 2.5.19)

- **A feature that review cannot see must be declared.** List the remote flags and what each one shows: one that turns
  on something new after approval is a BLOCKER unless the notes describe it and give access. A flag that only stops
  something, or runs a test between two declared designs, is fine.
- **No downloaded code that changes what the app does** (2.5.2). Look for loaded bundles, embedded interpreters and
  update frameworks. JavaScript in a web view, and mini apps under 4.7, have their own rules.
- Only public APIs (2.5.1): private selectors, `NSClassFromString` with private names, private URL schemes such as
  `prefs:`. Use `UIApplication.openSettingsURLString`.

## User and AI content (1.2)

Posts, chat, comments, profiles, shared files and **apps that create content with AI** need all four:

1. a filter that stops objectionable material **before it is posted**;
2. a way to report content, with timely answers;
3. a way to block abusive users;
4. published contact information.

Point to the screen of each one. For AI that generates images or text, the filter covers what goes in and what comes
out, nonconsensual intimate images included. Random or anonymous chat, voting on real people and bullying are not
accepted at all. A missing item in an app with public content is a BLOCKER.

## A web page in an app, copies and spam (4.1, 4.2, 4.3)

- **4.2 Minimum functionality**: if the app is one web view on a site, say what a native app adds, or what to add.
  Notifications or a tab bar around the site rarely answer it: that sentence is judgement, so it is a WARNING.
- **4.1 Copycats**: another developer's icon, brand or product name in your name or icon needs their approval (4.1(c)).
- **4.3 Spam**: one app, not one per city or client (4.3(a)); in crowded kinds (dating, flashlight, wallpaper, simple
  timers, fortune telling) it must be meaningfully different (4.3(b)). Shared code with another app of the user is a
  WARNING. Do not claim that Apple detects a template.
- **4.2.6**: an app made from a template service is submitted by the owner of the content.
- Large downloads at first launch: show the size and ask (4.2.3(ii)).

## Extensions, notifications, ads

- **Extensions** (4.4): related to the app, described in the metadata, with no ads, marketing or purchases.
- **Keyboards** (4.4.1): type characters, offer the next keyboard key, work without full access and without network, and
  open no app but Settings.
- **App Clips** (2.5.16): everything they do is in the app too, and no ads.
- **Push** (4.5.4): the app works without it, no sensitive data in it, and marketing only after an opt-in in your own
  interface with a way to opt out in the app. The system alert is not that opt-in.
- **Ads** (2.5.18): only in the app itself, right for its rating, a clear close button, and a way to report an ad. No
  targeting with health, school or children's data.
- **Background modes** (2.5.4): silent audio to stay alive, or location with no location feature, is a BLOCKER.
- **Mini apps, chatbots, emulators, streamed games** (4.7): the app answers for them, with filter, report and block,
  consent each time data is shared, an index of what it offers, and age limits.

## Regulated subjects

| Kind | What to check |
|---|---|
| Medical (1.4.1) | Explains data and method; no blood pressure, temperature, glucose or oxygen from the phone's sensors alone; reminds people to see a doctor; clearance attached |
| Drug doses (1.4.2) | From a manufacturer, hospital, university, insurer, pharmacy or approved body |
| VPN (5.4) | `NEVPNManager`; organization account; a screen that says what is collected before use; no data to third parties |
| MDM (5.5) | Permission from Apple; companies, schools or agencies; same declaration as VPN |
| Real money gaming (5.3) | Licence and geographic limit; free app; no in-app purchase for credit |
| Contests (5.3) | Sponsored by the developer; rules in the app; "Apple is not a sponsor" |
| Reporting crimes (1.7) | Works with local police, only where that is active |
| Third-party media (5.2.2, 5.2.3) | Permission from the service; no downloads from YouTube, Apple Music and others |
| Browsers (2.5.6) | WebKit, or the entitlement for another engine where it exists |
| Face login (2.5.13) | `LocalAuthentication`, not ARKit |

## Mac App Store (2.4.5)

- App Sandbox on, with only the entitlements it uses.
- **No update mechanism of its own**: Sparkle and similar must be out of the App Store target. Look for the framework in the
  product.
- No licence keys or copy protection, no licence screen at launch, no installer, no root helper.
- Starting at login needs consent (`SMAppService`), and nothing keeps running after quitting without it.
- No downloaded extra apps or code, and nothing installed in shared places.

## Names, screenshots and texts (2.3)

- Name of 30 characters or fewer. No prices, other apps' names or claims nobody can check in name, subtitle or keywords.
- **More than half of the screenshots of each device show the app in use**, not a login or splash screen
  ([2.3.3](https://developer.apple.com/help/app-review/guideline-reference/2-3-3-screenshots)). They match this version.
- Icon, screenshots and previews are fit for age 4+, whatever the app's rating (2.3.8), and use invented people (2.3.9).
- No names or images of other mobile platforms (2.3.10): a status bar from another system in a screenshot counts.
- Creative assets (2.3.14) follow the same rules: about the app, no prices, no claims without proof.
- "What's New" names the significant changes (2.3.12), and so do the review notes, in detail (2.3.1(a)).
- What needs a purchase is marked as such in the description and screenshots (2.3.2).
- No Apple emoji embedded as images, nothing that looks like an Apple app, no hint of Apple's endorsement (4.5.6, 5.2.4, 5.2.5).
