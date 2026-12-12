# TRACKER: SplitYaar

Every piece of work for this app is one row here. Any surface (a Claude channel, a
Claude Code cloud session, Claude Code on the Mac, Claude in Chrome, or Pranit) reads
this file first and updates it in the same commit as the work.

## Owner types
| Owner | Who | Can do | Cannot do |
|---|---|---|---|
| `cloud` | A Claude channel thread or a Claude Code cloud session | Research, docs, design canvases, code, unit tests, git push, Vercel via connector | Run Android/iOS, build AAB/IPA, golden screenshots, change repo visibility, sign in to consoles |
| `mac` | Claude Code on Pranit's MacBook (M4) | `flutter run` on device/emulator, goldens, signed builds, fastlane uploads, Xcode | Anything that needs Pranit's decision or payment |
| `chrome` | Claude in Chrome, with Pranit present | Fill console forms (Play Console, App Store Connect, Vercel, Namecheap) after his yes | Accept terms, pay, submit for review, sign |
| `pranit` | Pranit himself | Accounts, payments, terms, signing keys, store submissions, DNS, repo visibility, final approvals | |

## Status values
`todo` · `doing` · `blocked` · `review` (waiting on Pranit's look or yes) · `done`

A row marked **GATE** needs Pranit's explicit yes before the owner acts.

## Items
State below was filled in on 2026-12-12 from the repo and the splityaar channel.

| ID | Stage | Item | Owner | Status | Blocker | Next action | Output |
|---|---|---|---|---|---|---|---|
| R1 | 1 Idea | Market and competitor research (Splitwise limits, UPI rules) | cloud | done | | Copy into docs/research/ | splityaar channel |
| A1 | 2 Audience | Audience research and validation kit | cloud | done | | Copy into docs/research/ | splityaar channel |
| N1 | 3 Name | Name: chukta -> Yaartab -> SplitYaar | pranit | done | | | CONTEXT.md |
| N2 | 3 Name | Name & SEO plan | cloud | done | | | https://claude.ai/artifact/Le8EKFw5mMmXetiwCgLcHk |
| P1 | 4 PRD | PRD | cloud | review | Still uses an old name | Rename to SplitYaar and copy into docs/prd/PRD.md | https://claude.ai/artifact/8hCbB3CWzxjQRXWnyifqAr |
| D1 | 5 Design | Design, 19 screens | cloud | review | Still says Yaartab | Rename to SplitYaar; export to docs/design/ | https://claude.ai/artifact/FmsXezxvrLuMhcuwKdFLNv |
| B1 | 8 Build | MVP: Flutter app, Firestore rules, web join page, push via Vercel function, admin | cloud | done | | | app/, firebase/, web/ |
| B2 | 8 Build | Firebase project, `flutterfire configure`, deploy rules, enable Google/Apple/Anonymous sign-in **GATE** | pranit | todo | Needs Pranit's Google account (or chrome with him present) | Follow README steps 1-2 | |
| B3 | 8 Build | Vercel env vars FIREBASE_SERVICE_ACCOUNT, ADMIN_UIDS **GATE** | pranit | todo | Secrets are Pranit's | Paste in Vercel project settings | |
| B4 | 8 Build | Firebase App Check before launch | cloud | todo | Needs B2 | Add App Check, test on Mac | app/ |
| B5 | 8 Build | Later: card payments, Splitwise import, receipt photos (needs Blaze), scan, insights, widget | cloud | todo | After launch | | |
| Q1 | 9 Device QA | Run on a real Android phone and iPhone | mac | todo | Needs B2 (Firebase config) | `flutter run` from app/ | |
| Q2 | 9 Device QA | Signed AAB / IPA | mac | todo | Needs Q1 | | |
| T1 | 7 Store docs | Store listing, privacy policy, data safety answers | cloud | todo | | Write docs/store/*; privacy page on the website | docs/store/ |
| T2 | 6 Assets | Store screenshots and feature graphic | mac | todo | Needs Q1 | | assets/ |
| W1 | 10 Domain & web | Website + join page on Vercel | cloud | done | | | splityaar-jade.vercel.app (web/) |
| W2 | 10 Domain & web | CNAME splityaar.pranitpatil.com at Namecheap **GATE** | pranit | todo | DNS is Pranit's | Add CNAME to Vercel | |
| W3 | 10 Domain & web | Make repo public (README calls it open source) **GATE** | pranit | todo | GitHub refused the switch from Claude | Pranit changes visibility in GitHub settings if he wants | |
| L1 | 11 Publish | Play internal / closed test, TestFlight | pranit | todo | Needs Q2 | | |
| L2 | 11 Publish | Production review **GATE** | pranit | todo | | | |
| M1 | 12 Post-launch | Reviews, ASO, crash fixes | cloud | todo | | | |

Add rows as work appears; never delete a row, mark it `done` or `dropped` with a reason.
