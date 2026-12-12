# 0001: Stack and hosting

- **Status:** accepted (Pranit, Dec 11, 2026: "Stay on Firebase", "invite page can be hosted on vercel", "Use the Vercel function")
- **Date written down:** 2026-12-12

## Decision

| Part | Choice | Why |
|---|---|---|
| App | Flutter + Riverpod, one codebase for Android and iOS | Pranit ships Flutter already |
| Data and offline | Cloud Firestore with offline persistence, region asia-south1 | Offline entry and sync come built in |
| Sign-in | Firebase Auth: Google, Apple, anonymous guest | Free for these methods; no SMS cost |
| Push | Firebase Cloud Messaging, sent from one Vercel function | Cloud Functions need the paid Blaze plan |
| Web join page, admin, push function | Vercel Hobby, region bom1 | Free; already used for his other sites |
| Exchange rates | Frankfurter public API, called from the phone | Free, no key |
| Money | Never touches the app: UPI QR or copy UPI ID, payee confirms | NPCI blocks P2P pay links since Apr 2024 |

Alternatives looked at: Supabase (SQL, but free projects pause after a week idle and offline
sync is ours to build; see PRD "Free-tier stack"). Migration away from Firebase is planned for
in [MIGRATION.md](../../MIGRATION.md).

## Free-tier limits that matter

| Service | Free allowance | Source, date read |
|---|---|---|
| Firestore (Spark) | 50,000 document reads, 20,000 writes and 20,000 deletes a day; 1 GiB stored; 10 GiB outbound a month | [Firestore pricing](https://cloud.google.com/firestore/pricing), read 2026-12-12 (page copy dated 2026-10-27) |
| Firestore after the free quota (Blaze) | $0.03 per 100,000 reads, $0.09 per 100,000 writes, $0.01 per 100,000 deletes (default rates; Mumbai rates not shown on the page) | same page |
| Vercel Hobby | 1,000,000 function invocations, 4 active CPU-hours, 100 GB fast data transfer, 1,000,000 CDN requests, 50,000 Web Analytics events a month | [Vercel Hobby plan](https://vercel.com/docs/plans/hobby), read 2026-12-12 (page updated 2026-11-12) |
| Vercel Hobby over the limit | The feature stops until 30 days pass (Web Analytics: 7 days) | same page |

Vercel Hobby is for non-commercial use. SplitYaar is free and open source with no ads, which
fits; if it ever earns money, move the Vercel project to Pro ($20 a month per seat, same page).

## Cost at 1,000 and 10,000 daily users (estimate)

My assumption, not measured: each daily user causes about 50 Firestore reads (opening 2 to 3
groups with members, recent expenses and activity; the offline cache saves repeat reads) and
5 writes a day, and the push function runs about 3 times per daily user.

| Daily active users | Reads a day | Writes a day | Firestore cost a month | Vercel |
|---|---|---|---|---|
| 1,000 | ~50,000 | ~5,000 | $0 on Spark, but at the read limit: the app stops reading for the rest of the day if it goes over | ~90,000 calls a month, free |
| 10,000 | ~500,000 | ~50,000 | Needs Blaze: about $4 for reads + $0.80 for writes, so roughly $5 a month | ~900,000 calls a month, close to the 1M free limit |

So the free plan holds to roughly 1,000 daily users. Before that, Pranit should move Firebase to
Blaze with a budget alert (his step: it needs a card) and keep an eye on the reads per user in
the Firebase console. The first real numbers replace these guesses.
