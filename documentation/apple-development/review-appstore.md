# Review App Store

![Review App Store](images/review-appstore.jpg)

`review-appstore`, part of [Apple Development](README.md).

```bash
npx skills add jorgemrht/jorgemrht-skills --skill review-appstore
```

## What it does

It looks for what would get your app rejected before App Review does. It reads Apple's current guidelines, builds the app,
checks what really ships, and reports blockers and warnings with evidence. Then it fixes what you approve, writes the
review notes, or answers a rejection.

It does not promise approval: people review apps, and part of the answer lives in App Store Connect, where only you can
look. The report says what it could not check.

## When it loads

When you prepare a TestFlight or App Store submission, ask whether Apple will accept an app, mention a guideline number
or an ITMS error, or paste a message from App Review. To call it by name: `$review-appstore` in Codex,
`/apple-development:review-appstore` in Claude Code.

| You ask … | The skill makes sure … |
|---|---|
| Is this app ready to ship? | it reads today's guidelines, builds Release and reads the product, not only the source |
| Will Apple reject my paywall? | price and period are clear on the screen, and terms, privacy policy and restore are there or one tap away |
| We only have Google login, is that a problem? | it checks the equivalent login and the five exemptions of 4.8, instead of always asking for Sign in with Apple |
| An upload rejected for a required reason API | it finds the API and the bundle that uses it, and declares the true reason in that bundle |
| Apple rejected us for 2.1, write the reply | it separates fixing, explaining and appealing, and claims nothing that is not true |
| Write the review notes | the steps, the demo account's place, and the features a reviewer would not find alone |

## Key ideas

**Apple's text of today, not a memory of it.** The guidelines change several times a year. The skill was written against
those of October 16, 2026 and compares that date with Apple's page in every audit; when Apple's is newer, Apple's wins.

**The built app is what Apple receives.** Xcode puts together `Info.plist` from files, build settings and SDKs. A key
missing in the file may be in the product, and an extension without a privacy manifest is not covered by the app's.

**Evidence, or it is not a finding.** A blocker has a guideline number or an ITMS code, a file or key, and a fix. What
cannot be proved from the project goes to a list of manual checks that says where to look.

**It reports before it touches.** An audit changes nothing. It fixes what you approve, never uploads or submits, and never
helps to hide something from the reviewer.

## What it covers

| Reference | Read when |
|---|---|
| [upload-checks](../../plugins/apple-development/skills/review-appstore/references/upload-checks.md) | Every audit: reading the built app, SDK minimums, launch screen, scenes, privacy manifests, purpose strings |
| [privacy](../../plugins/apple-development/skills/review-appstore/references/privacy.md) | Every audit: permissions, tracking, third-party AI, login, account deletion, health, children |
| [business](../../plugins/apple-development/skills/review-appstore/references/business.md) | Anything is sold: in-app purchase, external links, subscriptions, trials, restore, crypto |
| [content-and-design](../../plugins/apple-development/skills/review-appstore/references/content-and-design.md) | User or AI content, web wrappers, ads, extensions, push, regulated subjects, Mac App Store, names |
| [submission](../../plugins/apple-development/skills/review-appstore/references/submission.md) | App Store Connect, review notes, demo accounts, documents |
| [report](../../plugins/apple-development/skills/review-appstore/references/report.md) | Writing the audit report |
| [rejections](../../plugins/apple-development/skills/review-appstore/references/rejections.md) | Apple rejected a build: fix, reply, bug fix submission or appeal |

## With Apple's skills

| For … | Apple's skill |
|---|---|
| Security build settings and hardening | `audit-xcode-security-settings` |
| Going through the app on a simulator | `device-interaction` |
| Layout on iPad, iPhone Duo and resizable windows | `app-resizability` |

## Common questions

**Can it tell me that my app will be approved?**
No, and nobody can. It tells you that it found no blockers in what it could check, and gives you the list of what it could
not.

**Does it need my App Store Connect account?**
No. It never signs in, uploads or submits. For Apple's own validation it tells you what to run in the Organizer.

**Does it work without network?**
Yes, with the rules it carries, and the report says in its first line which date they are from.
