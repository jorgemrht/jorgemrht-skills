# The audit report

One Markdown report, in the language the user writes in, with guideline names in English. Answer in the chat; save a file
when the user asks or when it is too long to read there. Read [SKILL.md](../SKILL.md) first.

```markdown
# App Store review check: <App> <version> (<build>)

**Verdict: <NOT READY · READY AFTER MANUAL CHECKS · NO BLOCKERS FOUND>**
<One or two sentences: what stops it, or what is left to confirm.>

Rules: App Review Guidelines updated <date on the page>, read today. Checked: <Release build of the targets …; run on …; or
source only, because …>.

## Blockers
### B1. <What is wrong, in plain words>
- **Rule**: <number and name, or ITMS code> (<guideline | upload check>)
- **Where**: <target>, `<path:line>` or `<key in the built Info.plist>`
- **Why it fails**: <what the rule asks and what the app does>
- **Fix**: <the change>. **Done when**: <the check that will pass>

## Warnings
### W1. … (same fields; say "judgement" when it is yours)

## To check by hand
- [ ] <Where in App Store Connect, or on which device>: <the right state>

## Notes
- <Saves time; no rule asks for it>

## Checked and fine
<One line: the areas looked at with nothing to report, and the ones that do not apply.>
```

- **Verdict**: `NOT READY` with one or more blockers. `READY AFTER MANUAL CHECKS` with none, while something that would
  reject the app is still unconfirmed. `NO BLOCKERS FOUND` when nothing is pending. None of them means "approved".
- Order blockers by what stops the submission first: upload checks, then 2.1, then the rest. One problem in several places is
  one finding with several places.
- Keep it to what the user will act on. Do not list every guideline that passed.
- **Checking again**: keep the same numbers and mark each one `fixed`, `still there` or `not checked`, with the new evidence.
- End by asking which findings to fix. Offer first what can be done in the code with no decision from the user (a
  manifest, a missing key), and list apart what needs one (the text of a purpose string they must confirm, a policy
  URL, a change of business model).
