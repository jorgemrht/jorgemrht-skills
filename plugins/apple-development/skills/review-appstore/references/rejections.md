# After a rejection

The user has a message from App Review. Read [SKILL.md](../SKILL.md) first, and the live text of each guideline the message
cites.

## 1. Understand it before answering

- Ask for the **whole message**, the build it is about, and any screenshot. Leave out names, emails and account data
  when you quote it.
- Split it: each guideline cited is a separate issue, with what the reviewer did, on which device and system, and what
  they ask for. "We were unable to …" asks for a step or an account; "Your app …" names a breach.
- **Reproduce it on that build, device and system.** A crash on iPad needs an iPad. If you cannot, say so: do not write to Apple
  that something works because the code looks right.
- Look for the same problem in the rest of the app. The next review will.

## 2. Choose the way out

| Situation | Way out |
|---|---|
| Apple is right | Fix, send a new build or correct the metadata, and reply saying what changed and where to see it |
| Metadata only (text, screenshot, notes) | Correct it in App Store Connect; a new build is not needed |
| They ask for information, an account or a document | **Reply** with it. This is not a case for an appeal |
| They missed something, or misread what the app does | **Reply** with the steps, a video or the facts |
| The message opens with "Bug Fix Submissions: The issues we've identified below are eligible to be resolved on your next update." | **Accept by replying** that you want this submission approved and will fix the issues in the next update. **Do not resubmit**: that starts a new review. Issues put off once cannot be put off again |
| You have replied, the disagreement remains, and the app meets the rule | **Appeal** to the App Review Board, once per rejection |
| You do not understand the rule | Ask one precise question in the reply, or ask there for a call (three to five business days) |
| A critical bug is live, or a dated event is near | **Expedited review**, after submitting; keep it for real urgency |

- Other items of the submission can go on: take out the rejected one, or correct it and resubmit
  ([unresolved issues](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/manage-a-submission-with-unresolved-issues)).
- **Do not resubmit the same build** hoping for another reviewer: repeated rejections for the same rule make later reviews
  slower. An appeal is not for an app you have already corrected and sent again.
- **4.3 and 4.2** are seldom solved with an explanation alone. Say what makes the app different with facts a reviewer can see in it,
  or change the app. If there are no such facts, tell the user.
- Something the rule plainly forbids has no wording that fixes it. Say what would have to change in the product.

## 3. Write the reply

Give the analysis and the draft apart, so that the user can paste the draft. In English, unless the message came in
another language. Short, factual and polite: each issue with its number, what was done, and where to see it. No
complaints, no mention of other apps, no promises about dates, and nothing you have not checked. The user sends it.

**Fixed**

```text
Hello,

Thank you for the review of version <version> (<build>).

Guideline <number>, <name>
<What was wrong, in one sentence.> We <the change>. You can see it at <Tab> > <Screen> > <Button> in build <new build>.
Tested on <device>, <system version>.

Please let us know if you need anything else.
```

**Not a breach, with facts**

```text
Hello,

About guideline <number>, <name>:

<What the reviewer understood.> The feature works like this: <facts>. To see it:
1. <Step>
2. <Step>

It meets the guideline because <the requirement, point by point>. A video of these steps is attached.

If this does not resolve it, could you tell us which <screen or behaviour> you saw?
```

**Bug fix offer**

```text
Hello,

We would like to accept the Bug Fix Submission offer: please approve version <version> (<build>). It fixes <the bug>.
We will resolve the issue under guideline <number> in our next update.
```

**Appeal** ([form and rules](https://developer.apple.com/help/app-review/after-submitting-for-review/appeal-to-the-app-review-board)):
the rejection it answers, each guideline cited, and for each one the requirement and how the app meets it, with where to see it.
All in one appeal. How much the app matters to the business is not an argument, and invented or altered
documents end in the loss of the account.

## 4. Close it

- Add what the reviewer did not find to the review notes, so the next version does not meet the same question.
- Run the audit on the new build for the guideline that failed and the ones next to it.
