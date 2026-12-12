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
| Q2 | 9 Device QA | Signed AAB / IPA | mac | doing | IPA needs B8 | AAB 1 (1.0.0) built, signed with the upload key and published to Play internal testing 2026-12-12. Upload, debug and Play App Signing SHA-1/256 are all in Firebase; Play signing and upload SHA-256 are in web/public/.well-known/assetlinks.json. Left: IPA after B8 | app/build/app/outputs/bundle/release/app-release.aab |
| T1 | 7 Store docs | Store listing, privacy policy, data safety answers, release checklist | cloud | review | Pranit's read; support email (T3); "open source" lines depend on W3 | Pranit reads docs/store/*; Hindi/Marathi copy needs a native read | docs/store/, web/public/privacy.html, web/public/delete-account.html |
| T2 | 6 Assets | Store screenshots (EN/HI/MR, plan in docs/store/listing.md) | mac | doing | HI/MR wait for a native read | 2026-12-12: 3 English phone shots (1080x2400) from the emulator with demo data, uploaded to the Play default listing. Left: shots 4-6 of the plan, Hindi and Marathi sets | assets/screenshots/android-en/ |
| W1 | 10 Domain & web | Website + join page on Vercel | cloud | done | | | splityaar-jade.vercel.app (web/) |
| W2 | 10 Domain & web | CNAME splityaar.pranitpatil.com at Namecheap **GATE** | pranit | done | | | splityaar.pranitpatil.com/admin loads (Pranit screenshot 2026-12-12) |
| W3 | 10 Domain & web | Make repo public (README calls it open source) **GATE** | pranit | todo | GitHub refused the switch from Claude | Pranit said 2026-12-12 he will make it public; listing keeps the open-source lines until then | |
| L1 | 11 Publish | Play internal / closed test, TestFlight | pranit | doing | TestFlight needs B8 and an IPA | 2026-12-12: Play app created; release 1 (1.0.0) on Internal testing; Android tester list "SplitYaar testers" added (opt-in link in Play Console > Internal testing > Testers). Pranit says his developer account predates the closed-test rule, so production can go next (L2). iOS tester waits for TestFlight | Play Console app 4972414561496561280 |
| L2 | 11 Publish | Production review **GATE** | pranit | review | Send for review is Pranit's click | 2026-12-12: production release 2 (1.0.0) ready: AAB 1.0.0+2 uploaded by Pranit, en-IN release notes, India only. Quick checks passed: Play says the 10 changes can now be sent for review. Next: Pranit clicks Send for review in Publishing overview (managed publishing is off, so it goes live once approved) | Play Console > Publishing overview |
| M1 | 12 Post-launch | Reviews, ASO, crash fixes | cloud | todo | | | |
| D2 | 5 Design | Screens as PNG in docs/design/screens/ | cloud | todo | No browser to render the canvas in the cloud | Export from the canvas, or screenshot on Mac with `open docs/design/canvas/Main.dc.html` | |
| A2 | 6 Assets | App icon (SVG + store sizes, written into Android and iOS icon sets) and Play feature graphic | cloud | review | Pranit's look | Pranit checks assets/icon/icon-512.png and assets/feature-graphic/feature-graphic.png | assets/ |
| T3 | 7 Store docs | Support email for stores, privacy policy and delete-account page **GATE** | pranit | done | | Pranit chose dev.pranitpatil@gmail.com 2026-12-12; filled in docs/store/*, privacy and delete-account pages | docs/store/, web/public/privacy.html, web/public/delete-account.html |
| B6 | 8 Build | Bundle fonts and stop google_fonts fetching at runtime (privacy, offline first run) | cloud | done | | Mac checks it in Q3 | app/assets/fonts (Schibsted Grotesk, Mukta, IBM Plex Mono, OFL), google_fonts removed; privacy policy updated |
| B7 | 8 Build | Move Firebase to Blaze with a budget alert before ~1k daily users **GATE** | pranit | todo | Needs a card | When Firestore reads near 50k/day (docs/decisions/0001-stack.md) | |
| Q3 | 9 Device QA | Analyze and test the privacy-policy link added to Profile (2026-12-12, not compiled in the cloud) | mac | done | | 2026-12-12 on Flutter 3.50.3: `flutter analyze` 0 errors (2 infos: GlobalCupertinoLocalizations deprecated in lib/main.dart, moves to package:cupertino_ui); `flutter test` 22 passed; Profile > Privacy policy opens splityaar.pranitpatil.com/privacy in the browser (page loads once W2 CNAME exists) | app/lib/screens/profile_screen.dart |
| B8 | 8 Build | Finish Sign in with Apple and iOS setup | pranit | doing | APNs key upload to FCM is a console file upload of a private key (Claude does not enter keys in web forms) | 2026-12-12: App ID com.pranitpatil.splityaar (Push, Sign in with Apple, Associated Domains); team WWC9B7QNNY and entitlements in Xcode; AASA team id; ASC app record 6846479580; Apple key XB979J9QPY (APNs sandbox+production, Sign in with Apple) at ~/.appstoreconnect/private_keys/; Firebase Apple provider code flow set via the Identity Toolkit API (client id = bundle id, team, key). Left (Pranit): Firebase console > Project settings > Cloud Messaging > iOS app > APNs Authentication Key > Upload the .p8 (Key ID XB979J9QPY, Team ID WWC9B7QNNY); back up the .p8 to the private Drive folder | app/ios/ |
| F1 | 11 Publish | fastlane: Play service account access to SplitYaar | pranit | done | | 2026-12-12: Pranit added SplitYaar to the shared play-publisher service account; `fastlane android validate` passes (internal versionCodes: 1). Uploads: `cd app/android && fastlane android upload [track:…]` | app/android/fastlane |
| F2 | 11 Publish | fastlane: TestFlight via the shared ASC API key | mac | doing | | 2026-12-12: first `fastlane ios beta` run started | app/ios/fastlane |
| K1 | 11 Publish | Back up the Android upload keystore ~/keys/splityaar-upload.jks and app/android/key.properties (password inside) to a password manager or other safe place | pranit | todo | | Without them, updates need a Google upload-key reset | |
| N3 | 3 Name | Official trademark search for "SplitYaar" on IP India (only QuickCompany was checked) | pranit | todo | | Search class 9 and 36 on the IP India public search | |

Add rows as work appears; never delete a row, mark it `done` or `dropped` with a reason.
