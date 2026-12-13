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
State below was filled in on 2026-12-12 from the repo and the splityaar channel, and updated the same day by the app-builder thread.

| ID | Stage | Item | Owner | Status | Blocker | Next action | Output |
|---|---|---|---|---|---|---|---|
| R1 | 1 Idea | Market and competitor research (Splitwise limits, UPI rules) | cloud | done | | | docs/research/idea.md, docs/prd/PRD.md |
| A1 | 2 Audience | Audience research and validation kit | cloud | done | | | docs/research/audience.md (validation kit is in docs/prd/PRD.md; skipped by Pranit's choice) |
| N1 | 3 Name | Name: chukta -> Yaartab -> SplitYaar | pranit | done | | | CONTEXT.md |
| N2 | 3 Name | Name & SEO plan | cloud | done | | | https://claude.ai/artifact/Le8EKFw5mMmXetiwCgLcHk -> docs/research/naming.md |
| P1 | 4 PRD | PRD | cloud | done | | Re-export to docs/prd/PRD.md whenever the doc changes | https://claude.ai/artifact/8hCbB3CWzxjQRXWnyifqAr -> docs/prd/PRD.md |
| D1 | 5 Design | Design, 19 screens | cloud | done | | Re-export to docs/design/canvas/ whenever the canvas changes | https://claude.ai/artifact/FmsXezxvrLuMhcuwKdFLNv -> docs/design/ |
| B1 | 8 Build | MVP: Flutter app, Firestore rules, web join page, push via Vercel function, admin | cloud | done | | | app/, firebase/, web/ |
| B2 | 8 Build | Firebase project, `flutterfire configure`, deploy rules, enable Google/Apple/Anonymous sign-in **GATE** | mac | done | | | Firebase live: admin shows 6 users, 4 groups, 10 expenses (Pranit screenshot 2026-12-12) |
| B3 | 8 Build | Vercel env vars FIREBASE_SERVICE_ACCOUNT, ADMIN_UIDS **GATE** | pranit | done | | | Admin sign-in and counts work, so both env vars are set (Pranit screenshot 2026-12-12) |
| B4 | 8 Build | Firebase App Check before launch | cloud | todo | Needs B2 | Add App Check, test on Mac | app/ |
| B5 | 8 Build | Later: card payments, Splitwise import, receipt photos (needs Blaze), scan, insights, widget | cloud | todo | After launch | | |
| Q1 | 9 Device QA | Run on a real Android phone and iPhone | mac | done | | Android signed off by Pranit 2026-12-12 (emulator API 36.1, guest sign-in against splityaar-app). iPhone run moves to after B8 (Xcode team and Apple setup) | |
| Q2 | 9 Device QA | Signed AAB / IPA | mac | done | | AAB 1.0.0+2 on Play production draft (+1 on internal); IPA 1.0.0 (1) uploaded to TestFlight 2026-12-12 via fastlane | fastlane android upload / fastlane ios beta |
| T1 | 7 Store docs | Store listing, privacy policy, data safety answers, release checklist | cloud | review | Pranit's read; support email (T3); "open source" lines depend on W3 | Pranit reads docs/store/*; Hindi/Marathi copy needs a native read | docs/store/, web/public/privacy.html, web/public/delete-account.html |
| T2 | 6 Assets | Store screenshots, English only | mac | done | | 2026-12-12: 3 English phone shots (1080x2400) from the emulator, on the Play listing. Hindi and Marathi store listings and screenshots dropped (Pranit, 2026-12-12) | assets/screenshots/android-en/ |
| W1 | 10 Domain & web | Website + join page on Vercel | cloud | done | | | splityaar-jade.vercel.app (web/) |
| W2 | 10 Domain & web | CNAME splityaar.pranitpatil.com at Namecheap **GATE** | pranit | done | | | splityaar.pranitpatil.com/admin loads (Pranit screenshot 2026-12-12) |
| W3 | 10 Web | Make repo public (README calls it open source) **GATE** | pranit | done | | 2026-12-12: Pranit made programmerpranit/splityaar public; App Store description keeps the open-source section | |
| L1 | 11 Publish | Play internal / closed test, TestFlight | mac | done | | 2026-12-12: Play internal testing with the Android tester list. TestFlight: internal group "Internal" (all builds) with the iOS tester (email invite); 1.0.0 (1) reaches them once Apple finishes processing | Play Console app 4972414561496561280; ASC app 6846479580 |
| L2 | 11 Publish | Production review **GATE** | pranit | review | Waiting on Google review (typically up to 7 days) | 2026-12-12: Claude sent 10 changes for review on Pranit's instruction (production 2 (1.0.0), India, listing, app content). Managed publishing is off, so it goes live when approved | Play Console > Publishing overview |
| AS1 | 11 Publish | App Store release 1.0.0 (iPhone only, India) **GATE** | pranit | blocked | Apple 2.1 Information Needed: screen recording from a real iPhone | 2026-12-13: Apple asked for a device recording plus answers (purpose, access, services, regions, regulation, IAP). Claude added report and block (guideline 1.2), deployed rules, built 1.0.0 (3), put the answers in the review notes, build 3 processed and attached to 1.0.0 (state PREPARE_FOR_SUBMISSION). Pranit: install 1.0.0 (3) from TestFlight, record the flow (launch, Sign in with Apple, create group, add expense, settle up, activity, report, block, delete account), reply in ASC with the video and the answers, then resubmit | ASC app 6846479580 > App Review |
| AS2 | 12 Operate | Review content reports within 24 hours | pranit | todo | | Firebase console > Firestore > reports (status open); steps in docs/store/release-checklist.md, After launch | |
| M1 | 12 Post-launch | Reviews, ASO, crash fixes | cloud | todo | | | |
| D2 | 5 Design | Screens as PNG in docs/design/screens/ | cloud | todo | No browser to render the canvas in the cloud | Export from the canvas, or screenshot on Mac with `open docs/design/canvas/Main.dc.html` | |
| A2 | 6 Assets | App icon (SVG + store sizes, written into Android and iOS icon sets) and Play feature graphic | cloud | review | Pranit's look | Pranit checks assets/icon/icon-512.png and assets/feature-graphic/feature-graphic.png | assets/ |
| T3 | 7 Store docs | Support email for stores, privacy policy and delete-account page **GATE** | pranit | done | | Pranit chose dev.pranitpatil@gmail.com 2026-12-12; filled in docs/store/*, privacy and delete-account pages | docs/store/, web/public/privacy.html, web/public/delete-account.html |
| B6 | 8 Build | Bundle fonts and stop google_fonts fetching at runtime (privacy, offline first run) | cloud | done | | Mac checks it in Q3 | app/assets/fonts (Schibsted Grotesk, Mukta, IBM Plex Mono, OFL), google_fonts removed; privacy policy updated |
| B7 | 8 Build | Move Firebase to Blaze with a budget alert before ~1k daily users **GATE** | pranit | todo | Needs a card | When Firestore reads near 50k/day (docs/decisions/0001-stack.md) | |
| Q3 | 9 Device QA | Analyze and test the privacy-policy link added to Profile (2026-12-12, not compiled in the cloud) | mac | done | | 2026-12-12 on Flutter 3.50.3: `flutter analyze` 0 errors (2 infos: GlobalCupertinoLocalizations deprecated in lib/main.dart, moves to package:cupertino_ui); `flutter test` 22 passed; Profile > Privacy policy opens splityaar.pranitpatil.com/privacy in the browser (page loads once W2 CNAME exists) | app/lib/screens/profile_screen.dart |
| B8 | 8 Build | Finish Sign in with Apple and iOS setup | mac | done | | 2026-12-12: App ID (Push, SIWA, Associated Domains), team WWC9B7QNNY + entitlements, AASA, ASC app 6846479580, Apple key XB979J9QPY; Firebase Apple provider (API) and APNs key (Pranit, console). Left: back up the .p8 (K1) | app/ios/ |
| F1 | 11 Publish | fastlane: Play service account access to SplitYaar | pranit | done | | 2026-12-12: Pranit added SplitYaar to the shared play-publisher service account; `fastlane android validate` passes (internal versionCodes: 1). Uploads: `cd app/android && fastlane android upload [track:…]` | app/android/fastlane |
| F2 | 11 Publish | fastlane: TestFlight via the shared ASC API key | mac | done | | 2026-12-12: `fastlane ios beta` built, signed (Apple Distribution via API key) and uploaded 1.0.0 (1) to App Store Connect | app/ios/fastlane |
| K1 | 11 Publish | Back up signing keys to Drive folder "SplitYaar - signing keys" | pranit | done | | 2026-12-12: splityaar-upload.jks, key.properties, AuthKey_XB979J9QPY.p8 uploaded. Shared with marathi-calendar and already in its Drive folder: iOS distribution cert Q378JWFJDA (.cer/.p12, used by fastlane for SplitYaar too), ASC API key 252MC2FFZB, play-service-account.json | https://drive.google.com/drive/folders/1a--GDbEGXghxIuffhpTd9Z_FA8BHL-H6 |
| N3 | 3 Name | Official trademark search for "SplitYaar" on IP India (only QuickCompany was checked) | pranit | todo | | Search class 9 and 36 on the IP India public search | |
| S1 | 10 Domain & web | Web SEO: meta and link previews, structured data, FAQ, sitemap, robots, trip and rent calculators, Splitwise alternative page | cloud | done | | | web/public/, docs/store/seo.md |
| S2 | 10 Domain & web | GitHub About: description, website, topics **GATE** | pranit | todo | GitHub refused settings changes from Claude's session | Paste the text in docs/store/seo.md into the repo's About box | |
| S3 | 10 Domain & web | Google Search Console: verify pranitpatil.com Domain property (TXT at Namecheap), submit sitemap **GATE** | pranit | todo | DNS is Pranit's | Follow docs/store/seo.md "Left for Pranit" | |
| S4 | 10 Domain & web | Link SplitYaar from pranitpatil.com (projects, footer, a Notes write-up) | cloud | todo | Needs Pranit's yes (his public portfolio) | Ask, then add in the portfolio repo | |
| S5 | 10 Domain & web | More SEO pages: electricity bill split, PG/hostel, trip pages, Hindi/Marathi versions | cloud | todo | | Build when Search Console shows impressions | web/public/ |

Add rows as work appears; never delete a row, mark it `done` or `dropped` with a reason.
