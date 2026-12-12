> Copy of the live Claude Doc https://claude.ai/artifact/8hCbB3CWzxjQRXWnyifqAr, exported 2026-12-12. Edit the live doc, then export again over this file. The settle-up flow diagram in the doc does not export; open the live doc to see it.

# SplitYaar: research and feature plan

Dec 11, 2026 · @Pranit Patil

## Summary

Build it only as a small, cheap bet: the original gap has mostly closed, but a narrower one is still open.

- **What changed:** Paytm launched Split Bills in July 2026 with unlimited free expenses and settle-up over Paytm UPI. PhonePe has had Split Expense since May 2023, and Google Pay does one-off group splits.
- **What blocks the obvious feature:** since 1 April 2024, NPCI requires UPI apps to refuse payment links that another app opens when the payee is a person. P2P collect requests ended on 1 October 2025. So an indie app cannot offer true one-tap UPI settle-up to a friend.
- **What is still open:** Splitwise now caps free users at 2 to 4 expenses a day, and the payment-app splitters only work if the whole group uses that one app. An uncapped, payment-app-neutral splitter for Indian flatmates and trips, with a guided UPI handoff and Hindi or Marathi, is the remaining gap.
- **Recommendation:** run a 1-week validation (5 to 8 interviews, a device test of UPI handoff, and keyword volumes) before writing code. If it passes, ship a Flutter + Firebase MVP in 3 to 4 weeks on free tiers. It ranks below the regional calendar family in the App ideas doc.

## Decisions made after this research

The app is now SplitYaar, built and open source, and Pranit chose to build without the validation week. The sections below are the research as written on Dec 11; where they differ, this table holds.

| Date | Decision |
| --- | --- |
| Dec 12, 2026 | All code goes straight to the main branch of the private repo programmerpranit/splityaar |
| Dec 11, 2026 | Name is SplitYaar, at splityaar.pranitpatil.com, store title "SplitYaar: Group Bills by UPI" (after Chukta and Yaartab) |
| Dec 11, 2026 | Open source and free: no Pro tier, no paywall, no ads in groups |
| Dec 11, 2026 | Firebase Spark with no Cloud Functions; push and admin run as Vercel functions |
| Dec 11, 2026 | Settle up by UPI QR or copy UPI ID, then the payee confirms; no prefilled pay links |
| Dec 11, 2026 | Built straight away; the validation week was skipped |

The repo's TRACKER.md and CONTEXT.md hold the current state of the build.

## Problem and evidence

Indian groups that share costs have two bad choices: Splitwise with a daily cap and ads, or a payment app's splitter that only works if everyone uses that same app.

- **Splitwise free cap:** Trustpilot reviews report a limit of 2 to 4 expenses a day for free users, with a 10-second wait before adding an expense and repeated Pro prompts (reviews from Jul 2025 to Aug 2026). Trustpilot rates it 2.0 out of 5 from 72 reviews. The App Store rating is 4.0 from 30K ratings, with recent reviews saying useful features moved behind the paywall.
- **Splitwise price:** one UK reviewer cites about £40 a year, annual only (Apr 2026). India pricing was not checked.
- **Payment-app splitters lock you in:** Paytm settles only through Paytm UPI; Google Pay pays only the person who created the split, and other members see just a pending count; PhonePe's help page does not say whether non-PhonePe users can take part.
- **Other complaints worth designing for:** members editing or removing each other's expenses, confusing split options, and no way to add people who do not have an account (Trustpilot and older App Store reviews).

I could not reach Reddit from here, so forum complaints are not included. The Trustpilot sample is small and self-selected, so treat it as a signal, not a measure.

## Target users

The first users are flatmates who split the same bills every month; trip groups come second. The personas are working hypotheses to test in interviews, not research findings.

| Persona | Situation | Job to be done | What they hate today |
| --- | --- | --- | --- |
| Aditi, flat organiser | 26, IT job in Pune, 3 flatmates, pays rent, power, Wi-Fi and the cook, then chases everyone | When the month ends, I want everyone's share worked out and paid without awkward reminders | Splitwise caps her at a few entries a day; flatmates use different UPI apps |
| Rohan, trip planner | 24, organises a 6-person Goa trip; some pay cash, some by card, some by UPI | When the trip ends, I want one clear "who pays whom" list that everyone accepts | Payment-app splits miss cash and card spends; someone always disputes |
| Sneha, hostel student | 20, splits food orders and travel with 4 hostelmates, very price-sensitive | When we order together, I want to log it in seconds and settle at the end of the week | Ads, paywalls, and friends who will not install another app |

Common thread: the group mixes payment apps and payment methods, and at least one member will not install anything. That is where Paytm, PhonePe and Google Pay are weakest.

## Competitors and positioning

The category is crowded; the opening is being the splitter that does not care which UPI app each friend uses and never caps entries.

| App | Free limit | UPI settle-up | Price | Gap for us |
| --- | --- | --- | --- | --- |
| [Splitwise](https://apps.apple.com/us/app/splitwise/id458023433) | 2 to 4 expenses a day, per reviews | No | Pro IAP $2.99 to $39.99 (US) | Cap, ads, wait timer |
| [Paytm Split Bills](https://paytm.com/blog/bill-payments/paytm-split-bills/) (Jul 2026) | Unlimited | Inside Paytm only, prefilled | Free | Everyone must use Paytm |
| [PhonePe Split Expense](https://www.phonepe.com/blog/design/phonepes-split-expenses-streamlining-group-transactions-with-ease/) (May 2023) | Not stated | Inside PhonePe | Free | Tied to PhonePe |
| [Google Pay bill split](https://support.google.com/pay/india/answer/11420982?hl=EN) | One-off splits | Only the creator gets paid | Free | No running ledger |
| [NoDue](https://apps.apple.com/app/id6763359521) (indie, 2026) | Unlimited groups; 10 receipt scans a month | Claims deep links to GPay, PhonePe, Paytm | $1.99 a month, $19.99 a year | Direct indie rival; no ratings yet |
| [Settl](https://apps.apple.com/in/app/id6761974656) (indie, 2026) | Not stated | A reviewer says no UPI ID entry needed | ₹49 a month, ₹399 a year, ₹1,499 lifetime | Direct indie rival; 2 ratings |
| [tricount](https://tricount.com/blog/top-splitwise-alternatives-in-india-2025-which-app-should-you-switch-to) | No limits, no ads (own claim) | No; pay elsewhere, mark settled | Free | Not India-specific |

Positioning line to test: "Split with anyone, settle with any UPI app. No daily limits."

NoDue's claim of deep links into Google Pay and PhonePe conflicts with the NPCI rule below; it may only work for some apps or amounts. Worth installing it and testing before we promise anything similar.

## Success metrics

The north star is groups that are still adding expenses in their fourth week. The targets are my starting guesses for a first release, to be reset after 4 weeks of real data.

| Stage | Metric | Target |
| --- | --- | --- |
| Activation | New group gets 2 or more joined members and 3 or more expenses within 48 hours | 40% of new groups |
| Virality | Invitees who open the link and join or view the group | 50% |
| Virality | New installs per active group creator (K-factor) | 0.5 or more |
| Retention | Groups with 1 or more expense in week 4 | 25% |
| Retention | Users active on day 30 | 15% |
| Core value | Balances marked settled within 14 days of being created | 60% |
| Quality | Crash-free sessions | 99.5% |
| Revenue (later) | Monthly active users who pay | 2% |

## Prioritized features

The MVP is the Must rows: an uncapped ledger, join by link, and a guided UPI handoff with a confirm step. Should rows come in the first update; Could rows wait for usage data.

| Priority | Feature | User story | Why |
| --- | --- | --- | --- |
| Must | Groups with invite link | As an organiser, I share one link in WhatsApp so everyone joins in a tap | Groups are the growth loop |
| Must | View group on the web without installing | As a friend who will not install, I open the link and see what I owe | Removes the biggest drop-off; payment apps cannot do this |
| Must | Unlimited expenses, no wait timer | As a flatmate, I log 10 bills on the 1st without being blocked | Direct answer to the top Splitwise complaint |
| Must | Split equally, by exact amount, by shares or by percent; multiple payers | As a trip planner, I record a dinner two people paid for | Table stakes; Paytm already has all four |
| Must | Balances with simplified debts | As a member, I see one net amount and who to pay | The core value |
| Must | Guided UPI settle-up | As a payer, I see the payee's UPI ID, amount and QR, copy them, and open my own UPI app | Works with any UPI app within NPCI rules |
| Must | "I paid" claim plus payee confirm | As a payee, I confirm or dispute a payment so balances stay true | Stops fake settlements and arguments |
| Must | Cash and other payments | As a member, I record cash or card settlements too | Groups mix methods |
| Must | Activity log with who edited what | As a member, I see every change and can undo mistakes | Answers the edit-war complaint |
| Must | Offline entry with sync | As a traveller, I add expenses with no signal | Trips and basements |
| Must | Reminder via WhatsApp share | As an organiser, I send a balance card to the group chat | Free, no messaging API cost |
| Should | Recurring expenses | As a flat organiser, rent and Wi-Fi add themselves each month | The flatmate wedge |
| Should | Ghost members who claim their spot later | As an organiser, I add my cook-sharing neighbour before they join | Raised in reviews since 2018 |
| Should | Hindi and Marathi interface | As a user, I read the app in my language | Reuses the Marathi work; few rivals do it |
| Should | Receipt photo | As a payer, I attach the bill as proof | Reduces disputes |
| Should | Splitwise CSV import and CSV export | As a switcher, I bring my history with me | Lowers switching cost |
| Could | On-device receipt scan and itemise | As a diner, I split a bill by item | Good Pro feature; ML Kit runs free on device |
| Could | Multi-currency trips | As a traveller abroad, I log spends in baht | Smaller India segment |
| Could | Spending insights by category | As a flatmate, I see what the flat spends on food | Pro candidate |
| Could | Home screen widget | As a user, I see what I owe at a glance | Retention nudge |
| Won't (now) | Holding or pooling money, wallets |  | Needs an RBI payment licence |
| Won't (now) | UPI collect requests |  | P2P collect ended Oct 2025 |
| Won't (now) | Reading SMS or bank data to auto-log |  | Play restricts SMS permissions; privacy risk |

If you want a sharper cut, the smallest testable version is groups, link join, unlimited equal splits, balances and the settle-up handoff.

## Key user flows

Settle-up is a guided handoff, not a one-tap payment: our app never moves money, and the payee's confirm step is what clears the balance.

&#91;embedded content: UPI settle-up flow · 8 steps, 1 decision\]

Cash and card settlements skip the UPI steps and go straight to "I paid", then the same confirm.

Create a group and invite:

1. Create a group and pick its type: flat, trip or other.
2. Share the invite link in WhatsApp.
3. A friend opens the link and sees balances on the web, then joins with Google sign-in or as a named guest.
4. The install prompt appears only when they want to add expenses.

Add an expense, aiming for under 10 seconds:

1. Enter the amount and a title.
2. Pick who paid; the default is you.
3. Pick the split; the default is equally among everyone.
4. Save; balances update for everyone, offline too.

Flat month-end:

1. Rent and Wi-Fi add themselves on the 1st as recurring expenses.
2. The organiser shares a balance card image to the flat's WhatsApp group.
3. Each flatmate settles through the flow above.

## How UPI settle-up can work for an indie app

An app that is not a bank or UPI app can only hand the payer off to their own UPI app; it cannot request, collect or hold money.

| Route | Status for an indie app | Source |
| --- | --- | --- |
| `upi://pay` intent link to a friend's personal UPI ID | Blocked since 1 Apr 2024: payer apps must refuse P2P intent (modes 04 and 05) | [NPCI addendum to OC 76, via TaxGuru](https://taxguru.in/?p=909563) |
| Same link to a merchant UPI ID | Allowed; this is how checkout works | [Google Pay in-app payments](https://developers.google.com/pay/india/api/android/in-app-payments) |
| P2P collect request | Ended on 1 Oct 2025 for everyone | [Business Today, Aug 2025](https://www.businesstoday.in/personal-finance/banking/story/npci-to-tighten-upi-rules-peer-to-peer-collect-feature-to-end-in-october-489244-2025-08-13) |
| Payment aggregator (Razorpay, Cashfree) taking money and paying the friend | Means holding other people's money; needs a regulated partner and fees | Not pursued |
| Copy UPI ID and amount, open the UPI app plainly | Allowed; this is the MVP route | [Open-source Sattle app, Oct 2026](https://github.com/gandhiyaash/sattle/pull/80) |
| Show the payee's UPI QR to scan from gallery | Likely allowed; the circular lists a ₹2,000 P2P limit that may apply | To test on devices |

The Sattle developers report that Google Pay rejects their P2P links with a misleading "limit reached" error, and that some other UPI apps still accept the link. So the app can try a prefilled link only for apps a device test proves accept it, and fall back to copy and open for the rest.

**Store rules:**

- **Google Play:** person-to-person payments are exempt from Play Billing ([Play payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)). Pro features are digital, so they must use Play Billing.
- **Android 11 and later:** declare the UPI app packages you query in the manifest, or the app cannot see them ([dev.to, Jul 2025](https://dev.to/karan_kumarmaurya_519cd8/why-upi-intent-fails-in-flutter-and-how-to-fix-it-1id1)).
- **App Store:** the app moves no money, so the settle flow needs no in-app purchase; Pro needs Apple IAP. Opening UPI apps on iOS needs their URL schemes listed. I did not re-check Apple's guideline text this time.

## Free-tier stack and data model

Use Flutter with Firebase: Firestore's offline sync and free push notifications cover the MVP at no cost for the first few thousand daily users.

| Layer | Choice | Free allowance | Note |
| --- | --- | --- | --- |
| App | Flutter (Android and iOS) | Free | One codebase; you already ship Flutter |
| Database | Cloud Firestore with offline persistence | 1 GiB stored; 50,000 reads, 20,000 writes a day; 10 GiB out a month ([quotas](https://firebase.google.com/docs/firestore/quotas)) | Offline entry comes built in |
| Auth | Firebase Auth: Google, Apple, email link | Free for these methods | Skip phone OTP at first; SMS costs money |
| Push | Firebase Cloud Messaging | Free | Payee confirm prompts |
| Web join page | Flutter web or a small static page on Firebase Hosting or Cloudflare Pages | Free tier | Read-only group view for non-installers |
| Server logic | Cloud Functions for push fan-out and recurring expenses | Needs the pay-as-you-go plan, free within quota | Set a budget alert |
| Analytics and crashes | Firebase Analytics and Crashlytics | Free | Track the metrics above |

Supabase is the alternative if you prefer SQL: 500 MB database, 50,000 monthly active users, 2 free projects, but free projects pause after 1 week of inactivity ([pricing](https://supabase.com/pricing)) and offline sync is yours to build.

Data model sketch for Firestore; store money as whole paise in integers:

```
users/{uid}
  name, upiId?, lang, createdAt

groups/{groupId}
  name, type (flat | trip | other), currency, createdBy,
  inviteCode, simplifyDebts, createdAt

groups/{groupId}/members/{memberId}
  uid? (null for a ghost member), displayName, upiId?,
  role (admin | member), joinedAt

groups/{groupId}/expenses/{expenseId}
  title, amountPaise, category, date, note, receiptPath?,
  paidBy: [{memberId, amountPaise}],
  splitType (equal | exact | shares | percent),
  splits: [{memberId, amountPaise}],
  recurringId?, createdBy, updatedBy, updatedAt, deleted

groups/{groupId}/settlements/{settlementId}
  fromMember, toMember, amountPaise,
  method (upi | cash | other), utr?,
  status (claimed | confirmed | disputed),
  createdAt, confirmedAt?

groups/{groupId}/activity/{eventId}
  actor, action, targetId, before?, after?, at

groups/{groupId}/meta/balances
  net: {memberId: paise}, updatedAt   // cached, recomputed on write
```

Security rules should let only group members read or write a group, and only the payee change a settlement to confirmed.

## Privacy and regulatory notes

Because the app never touches money, the main rules are data protection and store disclosures, not RBI payment licensing.

- **DPDP Act and Rules:** the Rules were notified on 14 November 2025 with 18 months of phased compliance, so plan to comply by mid-2027 ([PIB](https://pib.gov.in/PressReleasePage.aspx?PRID=2190655)). Build in now: a plain consent notice per purpose, consent withdrawal, data export and erasure, answering requests within 90 days, and telling users about a breach without delay. Penalties go up to ₹250 crore for weak security.
- **Collect the minimum:** name, sign-in email, optional UPI ID. No contacts upload, no SMS, no bank data.
- **UPI IDs are personal data:** show a member's UPI ID only to people in the same group, and let them hide it.
- **Children:** the DPDP Act has stricter rules for under-18s; hostel students may include minors, so do not market to school students.
- **Store forms:** fill Play's Data safety form and Apple's privacy labels to match exactly what is collected.
- **Not legal advice:** have the privacy policy checked before launch.

## Monetization

Keep the whole core free with no ads inside groups, and sell a cheap Pro for power features; the free core is the positioning against Splitwise.

| Tier | What it includes | Price to test |
| --- | --- | --- |
| Free | Unlimited groups and expenses, all split types, settle-up, recurring, activity log, Hindi and Marathi | ₹0 |
| Pro | Receipt scan and itemise, CSV export, spending insights, themes, widget | ₹49 a month, ₹399 a year, or ₹999 lifetime |

Settl prices at ₹49, ₹399 and ₹1,499 lifetime, so this sits at or under the Indian indie benchmark. A lifetime option suits Indian buyers who dislike subscriptions. At the 2% paying target, 10,000 monthly users would bring in roughly ₹8,000 a month before store fees, so treat revenue as a small bonus and the app as a traffic and portfolio play. Ads are a fallback only on screens outside groups, since ads were a top Splitwise complaint.

## Go-to-market

Growth comes from groups pulling in their members; every new group is an ad seen by 3 to 8 people.

- **Built-in loop:** invite link, web view for non-installers, and a shareable balance card image for WhatsApp, each carrying the app name and link.
- **Switchers:** a "Splitwise alternative with no daily limit" store listing line, Splitwise CSV import, and a simple web page targeting that search.
- **ASO keywords to check:** split bills, bill splitter, expense splitter, splitwise alternative, flatmate expenses, roommate expenses, trip expense, group expense, hisaab, plus Hindi and Marathi terms. I could not check search volumes; run them through an ASO tool (AppTweak, Astro or similar free trial) before picking the title.
- **Launch:** 10 to 20 real groups from your own circle and office first, then flatmate and PG groups on Facebook and Telegram, college hostels, and a Product Hunt post.
- **Timing:** trips peak around long weekends and the new year, and flat bills come every month, so a January launch fits both.

Keep the plan this light until the activation metric is above 40%.

## Risks and open questions

The biggest risk is distribution: Paytm, PhonePe and Google Pay already sit on every phone and do this for free.

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Payment apps' built-in splitters | High | Win on mixed-app groups, web view for non-installers, cash and card entries, flatmate recurring |
| Settle-up is not one tap | High | Make copy and open fast; test which UPI apps accept prefilled links; QR fallback |
| Crowded indie field (NoDue, Settl, tricount, Splid) | Medium | Hindi and Marathi, flatmate focus, polish; check their real UPI behaviour first |
| Splitwise removes its cap in India | Medium | The payment-app-neutral settle flow still differs |
| Fake "I paid" claims | Medium | Payee confirm, optional UTR, activity log |
| NPCI rules change again | Medium | Keep the app out of the money flow so changes only affect the handoff |
| Free tiers run out | Low at first | Budget alerts; cache balances; you said you would invest if it works |

Open questions to answer during the 1-week validation:

- [ ] Interview 5 to 8 flat organisers and trip planners: how they split today, and whether everyone uses the same UPI app.
- [ ] Test on real phones which UPI apps accept a prefilled P2P link, and whether scanning a QR from the gallery works and up to what amount.
- [ ] Install NoDue and Settl and see how their UPI settle actually behaves.
- [ ] Check keyword volumes for the terms above with an ASO tool.
- [ ] Confirm Splitwise's India price and current free cap on a fresh account.
- [ ] Confirm the Cloud Functions plan requirement and Firebase Auth limits on Firebase's pricing page.

## Validation week

One week, 5 to 8 interviews and a phone test, ending in a go or no-go on building the MVP.

| Day | What you do |
| --- | --- |
| 1 | Recruit with the screener below; install Paytm Split Bills, NoDue and Settl; set up the test phone |
| 2 to 5 | 1 or 2 interviews a day, 30 minutes each; run the phone test in between |
| 5 | Check ASO keyword volumes for the terms in Go-to-market |
| 6 | Fill the scorecard from your notes |
| 7 | Decide go or no-go |

Go if all of these hold, out of 8 people:

- 5 or more split shared costs with 3 or more people at least monthly.
- 4 or more have a group where people use different UPI apps, or someone refuses to install apps.
- 3 or more named a real pain with their current way: a Splitwise cap, ads, chasing people, or disputes.
- 4 or more agree to move their next real group into a beta, not just say they like it.
- The copy-and-open handoff completes in 30 seconds or less on Google Pay, PhonePe and Paytm.

No-go if most are happy with Paytm or PhonePe splitting, most groups use a single UPI app, or nobody commits to the beta.

## Interview guide

Ask about what people did last time, not what they might do; pitch nothing until the last five minutes.

**Who to recruit (8 people, all 18 or older):**

- 4 flat organisers: the person who pays shared flat bills and collects money back.
- 2 or 3 trip planners: organised a group trip of 4 or more in the last 6 months.
- 1 or 2 hostel or PG residents who split food and travel weekly.
- Mix their UPI apps, and prefer friends of friends over close friends, who tend to be polite. Office colleagues, flat and PG groups, and college juniors are good places to ask.

**Screener (keep people who answer yes to 1 and 2):**

1. In the last 3 months, did you split a shared cost with 3 or more people?
2. Were you the one who paid first or kept track?
3. Which UPI apps do you and that group use?
4. How do you track who owes what today: an app, a sheet, WhatsApp, memory?
5. Are you 18 or older?

**Questions (30 minutes):**

1. Tell me about the last time you split costs with a group. Who was in it and what was it for?
2. Walk me through how you recorded who paid for what.
3. How did people pay you back? Which apps did they use?
4. How long did it take until everyone had paid? Did anyone not pay?
5. When someone pays you, how do they get your UPI ID or QR?
6. Has anyone paid the wrong amount or the wrong person? What happened?
7. Have you ever argued about a shared expense? What caused it?
8. Which apps have you tried for this? Why did you keep or stop using each?
9. If you used Splitwise: have you hit its daily limit or ads? What did you do?
10. Have you tried splitting inside Paytm, PhonePe or Google Pay? What worked and what did not?
11. Who in your group would refuse to install a new app?
12. Have you paid for any app like this? What would make paying feel fair?
13. Last 5 minutes: show the settle-up flow diagram and ask what is confusing.
14. Commitment ask: would you move your group's next real expenses into a beta in January?

**Scorecard, one row per person:**

| Signal | Confirms the idea | Kills the idea |
| --- | --- | --- |
| How often they split | Monthly or more, 3 or more people | A trip once a year |
| Current tool | Splitwise, a sheet or WhatsApp, with complaints | Happy with Paytm or PhonePe split |
| UPI apps in the group | Two or more different apps | Everyone on one app |
| Non-installers | At least one person refuses apps | Everyone installs anything |
| Pain named unprompted | Cap, ads, chasing, disputes | "It's fine" |
| Beta commitment | Says yes and names the group | "Maybe, send me the link" |

## UPI handoff phone test

The test answers one question: which UPI apps let our app hand off a payment to a person, and how fast is the fallback.

**Setup:**

- One Android phone (Android 11 or later) with as many UPI apps as you can install: Google Pay, PhonePe, Paytm, BHIM, Amazon Pay, CRED, Navi, and one bank app.
- One iPhone with Google Pay, PhonePe and Paytm, if you have one.
- A payee UPI ID that is your own second account or a friend who has agreed. Pay ₹1 per test, and never share a UPI PIN.
- A throwaway Flutter screen with three buttons: open a prefilled link, open each app plainly by its package, and show a QR of the same payment details.

The prefilled link to test is `upi://pay?pa=<payee UPI ID>&pn=<name>&am=1.00&cu=INR&tn=Test`.

**For each app, run these checks:**

- [ ] Prefilled link through the Android app chooser: does it open, is it prefilled, does it complete? Write down any error text word for word.
- [ ] Prefilled link opened straight at that app's package: same three answers.
- [ ] Plain launch with no link: does it open to the home screen?
- [ ] Paste flow: copy the UPI ID, open the app, pay to UPI ID, paste, enter ₹1, pay. Time it in seconds.
- [ ] QR from gallery: save the QR image, open the app's scanner, pick from gallery. Is the amount prefilled, and does it complete?
- [ ] Return: after paying, does our app get a result back, or does the user have to switch back by hand?
- [ ] Reference number: where does the app show the 12-digit UTR, and can it be copied?
- [ ] On iPhone: repeat the prefilled link and the plain launch using each app's URL scheme.
- [ ] Also tap Settle in NoDue and Settl and note what they actually do.

**Results table to fill in:**

| App | Prefilled link | Error text | Plain open | Paste flow (s) | QR from gallery | UTR shown |
| --- | --- | --- | --- | --- | --- | --- |
| Google Pay |  |  |  |  |  |  |
| PhonePe |  |  |  |  |  |  |
| Paytm |  |  |  |  |  |  |
| BHIM |  |  |  |  |  |  |
| Amazon Pay |  |  |  |  |  |  |
| CRED |  |  |  |  |  |  |
| Navi |  |  |  |  |  |  |
| Bank app |  |  |  |  |  |  |

What the results decide: apps that accept the prefilled link get one-tap handoff; the rest get copy-and-open or QR. If the paste flow takes more than 30 seconds in the top three apps, the settle-up promise is too weak to build on.

## Sources

Pages opened for this doc, read in Dec 2026. Vendor blogs are marked as such.

- [Paytm Split Bills launch post](https://paytm.com/blog/bill-payments/paytm-split-bills/) (vendor, Jul 2026)
- [PhonePe Split Expenses design post](https://www.phonepe.com/blog/design/phonepes-split-expenses-streamlining-group-transactions-with-ease/) (vendor, Dec 2023)
- [PhonePe help: what is Split Expense](https://cms.phonepe.com/en/myhelp/money-transfers/spilt-expense/what-split-expense-phonepe)
- [Google Pay India help: bill split](https://support.google.com/pay/india/answer/11420982?hl=EN)
- [Splitwise on the App Store (US)](https://apps.apple.com/us/app/splitwise/id458023433)
- [Splitwise on Trustpilot](https://au.trustpilot.com/review/splitwise.com)
- [NoDue on the App Store](https://apps.apple.com/app/id6763359521)
- [Settl on the App Store (India)](https://apps.apple.com/in/app/id6761974656)
- [tricount: Splitwise alternatives in India](https://tricount.com/blog/top-splitwise-alternatives-in-india-2025-which-app-should-you-switch-to) (vendor, Sep 2025)
- [TaxGuru: NPCI addendum to OC 76, P2P intent disallowed](https://taxguru.in/?p=909563) (Mar 2024)
- [Business Today: P2P collect ends 1 Oct 2025](https://www.businesstoday.in/personal-finance/banking/story/npci-to-tighten-upi-rules-peer-to-peer-collect-feature-to-end-in-october-489244-2025-08-13)
- [Sattle pull request on Google Pay and PhonePe refusing P2P links](https://github.com/gandhiyaash/sattle/pull/80) (Oct 2026)
- [Sattle repository](https://github.com/gandhiyaash/sattle)
- [Google Pay India: in-app payments](https://developers.google.com/pay/india/api/android/in-app-payments)
- [dev.to: why UPI intent fails in Flutter](https://dev.to/karan_kumarmaurya_519cd8/why-upi-intent-fails-in-flutter-and-how-to-fix-it-1id1) (Jul 2025)
- [Google Play payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)
- [PIB backgrounder on DPDP Rules 2025](https://pib.gov.in/PressReleasePage.aspx?PRID=2190655) (Nov 2025)
- [Cloud Firestore quotas](https://firebase.google.com/docs/firestore/quotas)
- [Supabase pricing](https://supabase.com/pricing)

Not reached: Reddit (blocked from here), Play Store install counts, keyword volumes.
