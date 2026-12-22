# Privacy, accounts and permissions

Guideline 5.1 and the rules around it: 4.8, 1.3 and 5.1.4. Numbers are the
[App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) of October 16, 2026. Read
[SKILL.md](../SKILL.md) first.

## Privacy policy and labels (5.1.1(i))

- The policy is linked **in App Store Connect and inside the app**, easy to reach. A missing link in the app is a
  BLOCKER you can prove.
- It names the data collected, how, and every use; says that third parties, SDKs included, give the same protection;
  and explains retention, deletion and how to withdraw consent. Compare it with the code: every SDK that sends data
  should be covered.
- **App Privacy answers** (MANUAL) must match. Build the list from the code: each SDK's manifest
  (`NSPrivacyCollectedDataTypes`), each request that carries user data, each analytics event. Hand the user that list
  to compare with App Store Connect.

## Permissions

- **Say what the feature does with the data** (5.1.1(ii), [Write clear purpose
  strings](https://developer.apple.com/help/app-review/guideline-reference/5-1-1-purpose-strings)): one full sentence in
  active voice, with an example, localized. "To use location." and "Your data will be used to provide a better
  experience." are Apple's own examples of insufficient ones.
- **Ask for the least** (5.1.1(iii)): `PhotosPicker`, the document picker, `ContactAccessButton` or a share sheet
  before the full library or address book.
- **A refusal must leave a usable app** (5.1.1(iv)): try each permission denied. If the user declines location, let them
  type an address. Do not ask for the microphone before letting someone upload a photo.
- **Do not gate features, content or rewards on a permission** such as notifications, location or tracking
  (5.1.2(i)), and paid features may not depend on access to data (5.1.1(ii)).
- **A screen before the system prompt** may explain, not push: no reward, no guilt, no copy of the system alert, and
  the button leads to the prompt.
- **Recording needs consent and a visible or audible sign** (2.5.14): camera, microphone, screen, session replay SDKs.

## Tracking

- **What counts**: linking data from this app with data from other companies' apps, sites or offline sources for
  targeted ads or ad measurement, or sharing it with a data broker. An SDK that does it counts even if you do not use
  that part ([User privacy and data use](https://developer.apple.com/app-store/user-privacy-and-data-use/)).
  Analytics that stay with the developer do not, so an analytics import alone is not a finding: find what the SDK sends.
- **Tracking needs App Tracking Transparency** (5.1.2(i)): `NSUserTrackingUsageDescription`, a call to
  `requestTrackingAuthorization`, and no tracking before the answer. Check that SDKs that track start after it.
- **The prompt appears only when the app is active and no other permission alert is waiting.** Called from
  `didFinishLaunching` or right after the notification request, it may never show, and the reviewer reports that they
  cannot find it. Ask when the scene is active, one alert at a time.
- **Fingerprinting is never allowed**, with or without permission, and a hashed email is not a way around a refusal.
- **European Union, from iOS 27.2**: `requestTrackingAuthorization(preferExpandedInterface:additionalInformationAction:completionHandler:)`
  can show an alternative prompt. In France, Germany, Italy, Poland and Romania it is the only one shown, whatever you
  pass. "Additional Information" closes it with `.notDetermined`, so ask again after showing the information.
  `NSUserTrackingMarkdownUsageDescription` formats its text.
- Not tracking? Then no `AdSupport`, no tracking string and no prompt: an unused prompt raises questions.

## Sharing data, AI services included (5.1.2)

- **Say where personal data goes and get explicit permission before sending it to a third party, third-party AI
  included.** A prompt, a photo or a document sent to a model provider is that. The screen names the provider and what
  is sent, comes before the first request, and refusing it sends nothing. A line in the privacy policy is not enough.
- To prove it, follow the request: what the body carries, which host, and what runs before it. On-device models send
  nothing; say so in the review notes.
- Data collected for one purpose is not reused for another without asking (5.1.2(ii)). No contact database from
  Contacts or Photos, no list of installed apps (5.1.2(iv)), and no "Select All" when inviting contacts (5.1.2(v)).
- Do not send secrets or personal data in clear text; store tokens in the Keychain (1.6).

## Login (4.8, 5.1.1(v))

- **No account needed? Then no login wall.** Without significant account features, the app must work without signing in.
  Look for a sign-in screen in front of content that does not need it.
- **Third-party or social login for the primary account** requires an equivalent option that limits data to name and
  email, lets the user keep the email private, and does not collect interactions for advertising without consent. Sign in with
  Apple meets the three. An email and password form does not, by itself, let people keep their email private.
- **Exempt**: only your own account system; education, enterprise or business apps with existing work or school
  accounts; government or industry electronic identity; a client for one specific service, such as a mail app; and
  alternative marketplaces with their own login.
- The app must be able to disconnect a social network, and keeps its tokens on the device.

## Account deletion (5.1.1(v))

Any app that lets people create an account, or creates one for them, guest accounts included, lets them start
deleting it in the app ([Offering account
deletion](https://developer.apple.com/support/offering-account-deletion-in-your-app/)):

- Easy to find, normally in the account settings, and it deletes the account and its data, posts included. Only
  deactivating is not enough.
- Finishing on a website is fine with a **direct link to that page**. A phone call, an email or a chat is not, except in
  the highly regulated fields of 5.1.1(ix).
- Confirming and signing in again are fine; making it needlessly hard is not. If it takes time, say how long and confirm
  at the end.
- It is offered everywhere, not only where a law asks for it.
- **Sign in with Apple**: revoke the tokens with the REST API when the account goes. Code or a server that validates or
  allows email addresses accepts `private.icloud.com` as well as `privaterelay.appleid.com`:
  [new private addresses use it](https://developer.apple.com/news/?id=1ptvdtcm), and a refused one is a failed sign-in.
- **A subscription goes on after deletion**: warn, and offer `manageSubscriptionsSheet(isPresented:)`.

A client with only a "Contact us to delete your account" row is a BLOCKER. A delete button whose endpoint you cannot see
is a MANUAL check on the server side.

## Health, location, children

- **HealthKit** (2.5.1, 5.1.3): used for health or fitness and named in the description; never for advertising or data
  mining; no false data written; no personal health information in iCloud. Look for a CloudKit sync of health values.
- **Location** (5.1.5): only for a feature the user sees. "Always" with no background feature is a finding.
- **Kids Category** (1.3, 5.1.4): no links out, purchases or distractions outside a parental gate; no third-party
  analytics or ads, except the narrow cases of 1.3; no personal or device data to third parties. Outside the category,
  the name, icon and screenshots may not say or imply "for kids" (2.3.8).
- **Age limits** (1.2.1(a), 4.7.5): apps with creator content, or with mini apps and games, limit what exceeds the app's
  rating by a verified or declared age. `DeclaredAgeRange` provides it, with its entitlement.
  Laws in [Texas](https://developer.apple.com/news/?id=sg176nne) and in
  [Utah, Louisiana, Brazil, Australia and Singapore](https://developer.apple.com/news/?id=f5zj08ey) add duties of their
  own, such as a parent's consent to a significant change (PermissionKit). Report them as a point for the user to check
  with their lawyer, not as a guideline.
- **Regulated services** (5.1.1(ix)): banking, health, gambling, legal cannabis, air travel and crypto exchanges are
  submitted by the company that provides them, not by an individual account.
