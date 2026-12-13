# CONTEXT: SplitYaar

Read this first. Update it at the end of every chat or session, in the same commit as
your work, so any surface can pick up from here.

## Snapshot (keep current, overwrite in place)
- **Name:** SplitYaar (store title: SplitYaar: Group Bills by UPI) · **Package id:** com.pranitpatil.splityaar
- **One line:** free bill splitter and group expense tracker for India; settle by any UPI app, payee confirms
- **Stage:** 8 Build done; Firebase project splityaar-app set up (B2); Vercel secrets set (B3); CNAME (W2) left; 1.0.0 published to Play internal testing (L1); next: testers, then a closed test
- **Stack:** Flutter + Riverpod · Firebase Firestore/Auth (Spark) · web, push and admin on Vercel Hobby · splityaar.pranitpatil.com
- **Repo:** github.com/programmerpranit/splityaar (private) · default branch `main`
- **Store status:** Play: internal testing, 1 (1.0.0), Android tester list added; app content, data safety, listing draft and store settings filled; content rating done; production 2 (1.0.0), India, in Google review since 2026-12-12 · App Store: 1.0.0 answered Apple's 2.1 questions; build 3 with report and block, waiting on Pranit's device recording
- **Version:** 1.0.0+1

## Decisions (append, newest first; never rewrite history)
| Date | Decision | Why | Decided by |
|---|---|---|---|
| 2026-12-13 | Report (group, expense, member) and block (hide a joined member's name and content on this phone) | Apple 2.1/1.2: apps with user content need reporting and blocking; reports in Firestore reports/, read only in the console | Pranit ("yes please build") |
| 2026-12-12 | App Store: English only, India only, Free; keywords without competitor names; no open-source lines while the repo is private | Match Play; Apple rejects competitor keywords and dead links (2.3.7) | Claude, Pranit asked Claude to run the App Store work |
| 2026-12-12 | iOS app is iPhone only (TARGETED_DEVICE_FAMILY 1) and portrait only | No iPad screenshots or iPad review; same as marathi-calendar; can't drop iPad after first release | Claude, Pranit asked Claude to run the App Store work |
| 2026-12-12 | Store listings and screenshots in English only; no hi-IN or mr-IN listings | Pranit: not interested in Hindi and Marathi | Pranit |
| 2026-12-12 | One Apple key (XB979J9QPY) for APNs and Sign in with Apple; Firebase Apple provider client id = bundle id (iOS only, no web Apple sign-in) | Fewer keys to back up; code flow requires a client id | Claude, Pranit asked Claude to do the iOS setup |
| 2026-12-12 | fastlane for releases: Android lanes internal/production/promote/metadata; production uploads stay drafts; keys live in ~/keys outside the repo | Pranit asked for fastlane; sending for review stays his | Pranit |
| 2026-12-12 | Content rating answered with user interaction = yes (shared group notes), limited to invited friends; no block/report features exist | Honest answer avoids rejection for misrepresentation; result still Everyone / All ages | Claude, Pranit approved the IARC terms |
| 2026-12-12 | Store icon and feature graphic labelled as AI-made in Play; screenshots not | Claude drew both as SVG | Pranit |
| 2026-12-12 | Production ships 1.0.0+2 (includes the InkCard contrast fix), not the internal 1.0.0+1 | Fix the unreadable settle-up card before public launch | Pranit |
| 2026-12-12 | Play forms: Sign-in details = no restricted access (guest mode opens everything); Financial features = none; Advertising ID = no; data safety marks nothing shared, email and device IDs optional | Matches docs/store/data-safety.md and the merged release manifest (no AD_ID permission) | Claude, under Pranit's "do it" |
| 2026-12-12 | Skip the closed test and go straight to production after internal testing | Pranit says his Play developer account predates the 12-testers/14-days rule | Pranit |
| 2026-12-12 | Claude created the Android upload keystore (~/keys/splityaar-upload.jks, alias upload, CN=SplitYaar) with a random password kept only in git-ignored app/android/key.properties | Pranit asked Claude to do it himself (exception to rule 8 for this key); generic CN keeps his name out of the public cert | Pranit |
| 2026-12-12 | Firebase project id `splityaar-app`; Firestore (default) in asia-south1 | Pranit's pick; closest region to users, cannot change later | Pranit |
| 2026-12-12 | Commit firebase_options.dart and web/public/config.js with real values | Firebase client keys are public identifiers; other machines and Vercel need them. Exception to the "no API keys" rule for client config only | Pranit |
| 2026-12-12 | Google sign-in support email is Pranit's Gmail for now (visible on Google's consent screen) | Only address available; swap for the T3 support address later | Pranit |
| 2026-12-12 | Commits on the Mac go unsigned (`git -c commit.gpgsign=false`) until a signing key is set | Signing is on in git config with no key | Pranit |
| 2026-12-12 | Fonts ship inside the app (google_fonts removed); Google Fonts taken out of the privacy policy | Privacy and offline first launch | Pranit ("Yes, bundle the fonts") |
| 2026-12-12 | Icon: yellow stamp ring with a rupee sign on ink green; feature graphic on paper with the stamp | Matches the "rupee note print" design | Claude picked, open for Pranit's review (A2) |
| 2026-12-12 | Privacy policy and delete-account page on the website; privacy link in the app's Profile | Both stores need them | Claude |
| 2026-12-12 | PRD and design canvas renamed to SplitYaar and exported into docs/ | One name everywhere | Claude |
| 2026-12-12 | All work commits straight to main: no PRs, no force-push | "Commit to main" | Pranit |
| 2026-12-12 | Tracker and context files go straight to main, no PR | Pranit's ask | Pranit |
| 2026-12 | Name SplitYaar (after chukta, then Yaartab) | Search and store fit | Pranit |
| 2026-12 | Firebase Spark + Vercel, no Cloud Functions; push via Vercel function | Free tiers | Pranit |
| 2026-12 | No pay button; UPI QR or copy ID, payee confirms | NPCI rules since 2024 | Pranit |

## Open questions (waiting on Pranit)
- [ ] Delete the local service account key file?
- [ ] Finish Sign in with Apple in Xcode and the Apple key (B8)?
- [ ] Add the splityaar.pranitpatil.com CNAME at Namecheap?
- [ ] Make the repo public, as the README says open source? (Store listing says open source too; remove those lines if it stays private.)
- [ ] Which support email goes on the stores, privacy policy and delete-account page? (T3)
- [ ] Do the icon and feature graphic work for you? (A2)
- [ ] Paste the GitHub About text (S2) and verify Search Console (S3)?

## Links
| What | Where | Copy in repo |
|---|---|---|
| PRD | https://claude.ai/artifact/8hCbB3CWzxjQRXWnyifqAr | docs/prd/PRD.md |
| Design canvas | https://claude.ai/artifact/FmsXezxvrLuMhcuwKdFLNv | docs/design/ (canvas files, tokens; PNG screens todo, D2) |
| Name & SEO plan | https://claude.ai/artifact/Le8EKFw5mMmXetiwCgLcHk | docs/research/naming.md |
| App ideas (where the splitter came from) | https://claude.ai/artifact/CTW7bhSaQuRQuyZoycdvPC | docs/research/idea.md |
| Store docs | | docs/store/ |
| Privacy policy / account deletion (live once W2 CNAME exists) | https://splityaar.pranitpatil.com/privacy, /delete-account | web/public/ |
| App-building workflow | https://claude.ai/artifact/77nVLoNdUxq8yLAcNHbw15 | docs/WORKFLOW.md |
| Website (Vercel) | https://splityaar-jade.vercel.app | web/ |
| Firebase console (project splityaar-app) | https://console.firebase.google.com/project/splityaar-app/overview | app/lib/firebase_options.dart, web/public/config.js |
| Play Console / App Store Connect | (Pranit only) | |

## Session log (append, newest first, 3 to 6 lines each)
### 2026-12-13 · Claude Code on the Mac (App Review 2.1)
- Apple asked for a device recording and app details. Built report and block, rules deployed (21/21 rules tests), blocking unit test, privacy policy and checklist updated, iOS 1.0.0 (3) uploaded, review notes now carry the answers.
- Next (Pranit): record on a real iPhone with build 3, reply in ASC, resubmit. Android gets report and block in the next Play release.
### 2026-12-13 · Claude Code on the Mac (App Store listing)
- Did: iPhone-only portrait build 1.0.0 (2) to TestFlight; App Store text, age rating, review info via fastlane `ios metadata` (new lane); App Privacy, price Free, India only in ASC; 3 iOS screenshots from a seeded guest on the iPhone 17 Pro Max simulator (app/tool/store_screenshots.dart); build attached.
- Learned: Device Hub replaces Simulator.app; it can't take shifted or pasted text from computer use, so seed data in code instead of typing.
- Pranit submitted 1.0.0 for review (WAITING_FOR_REVIEW).
### 2026-12-12 ~23:00 IST · splityaar channel (app-builder thread)
- Did (Pranit: "do some SEO for split yaar. add repo description n all to the github"): home page rewritten for search (FAQ, structured data, link previews), new /trip-expense-calculator, /rent-split-calculator, /splitwise-alternative, robots.txt, sitemap.xml, og.png; README links the tools. Notes in docs/store/seo.md.
- Left open: GitHub refused About/topics changes, text for Pranit in docs/store/seo.md (S2); Search Console (S3); repo still private, so "open source" claims and topics wait on W3.
### 2026-12-12 · Claude Code on the Mac (iOS setup, TestFlight)
- Did: registered App ID via ASC API (Push, Sign in with Apple, Associated Domains); Xcode team WWC9B7QNNY + entitlements; AASA team id; Podfile 15.0; ASC app record 6846479580; Apple key XB979J9QPY (APNs + SIWA); Firebase Apple provider code flow via Identity Toolkit API; `fastlane ios beta` uploaded 1.0.0 (1); Internal TestFlight group with the iOS tester.
- Fixed: d729771 had captured fastlane's temporary manual signing; restored in 98a5afd. Lesson: don't `git add -A` while a fastlane iOS lane runs.
- Left open (Pranit): upload the APNs key in Firebase Cloud Messaging (console-only, Claude won't enter keys in web forms); back up the .p8; send the Play production release for review.
### 2026-12-12 ~17:20 IST · splityaar channel (app-builder thread)
- Seen in Pranit's screenshot: admin is live at splityaar.pranitpatil.com/admin with Firebase working (6 users, 4 groups, 10 expenses), so B2, B3 and W2 are marked done.
- Did: fixed Find a user / Find a group rows in web/public/assets/admin.css (input fills the row, Find button at its own width, stacks under 420px).
### 2026-12-12 · Claude Code on the Mac (production release, fastlane)
- Did: content rating (Everyone), AI label on icon and feature graphic, built AAB 1.0.0+2; Pranit uploaded it; added release notes and India; release preview clean, saved to Publishing overview. Set up fastlane (Android lanes internal/production/promote/metadata/validate; iOS beta).
- Changed: TRACKER L2 review, new F1/F2 (service account, ASC key).
- Left open: Pranit sends for review; F1 to make fastlane uploads work; Gboard re-enable on the emulator.
### 2026-12-12 · Claude Code on the Mac (Play forms and listing)
- Did: added the Android tester list to Internal testing; filled App content (privacy policy, ads, sign-in details, target audience 18+, government, financial features, health, advertising ID, data safety); created the en-IN default store listing (text, icon, feature graphic, 3 emulator screenshots, saved as draft); set store category Finance and published contact email and website. Fixed InkCard tint contrast (023ad64).
- Changed: TRACKER L1, L2 doing, T2 doing; screenshots committed in assets/screenshots/android-en/.
- Left open: content rating questionnaire (agrees to IARC terms), AI-asset label on the listing, production release (rebuild as 1.0.0+2 for the InkCard fix?), send for review. Gboard and the voice IME are disabled on the emulator; re-enable when Pranit is done.
- Next: Pranit's answers on those three, then the production release.
### 2026-12-12 · Claude Code on the Mac (Play app, internal release)
- Did: created the Play app via Chrome (Pranit approved the Developer Program Policies and US export declarations); Pranit dragged the AAB in (Claude's Chrome upload caps at 10 MB); published 1 (1.0.0) to Internal testing; added the Play App Signing SHA-1/256 to Firebase; filled assetlinks.json with the Play signing and upload SHA-256.
- Changed: TRACKER L1 doing, Q2 updated.
- Next: add internal testers; check whether Play asks this personal account for a 12-tester, 14-day closed test before production (L2); store listing, content rating and data safety forms in Play Console.
### 2026-12-12 · Claude Code on the Mac (upload keystore, signed AAB)
- Did: at Pranit's request created the upload keystore and key.properties (password never printed), built the signed AAB (61.5 MB, signer CN=SplitYaar), added upload SHA-1/256 to Firebase and refreshed google-services.json.
- Changed: TRACKER Q2 doing (AAB done, IPA after B8), L1 next action, new K1 (back up the keystore).
- Next: Pranit backs up the keystore (K1), creates the Play app and uploads the AAB to Internal testing (L1); then add the Play App Signing SHA to Firebase.
### 2026-12-12 · Claude Code on the Mac (deprecation, release signing)
- Did: GlobalCupertinoLocalizations now comes from package:cupertino_ui; analyze clean, 22 tests pass. Added release signing from app/android/key.properties to build.gradle.kts (falls back to the debug key); `flutter build appbundle --release` builds.
- Changed: TRACKER Q1 done (Android, Pranit's sign-off; iPhone after B8), Q2 blocked on the upload keystore.
- Keystore (Pranit runs, keeps it out of the repo, backs it up): `keytool -genkeypair -v -keystore ~/keys/splityaar-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`, then app/android/key.properties with storeFile, storePassword, keyAlias=upload, keyPassword.
- Next: Mac builds the signed AAB and adds the upload SHA to Firebase; Pranit creates the Play app and an internal test (L1).
### 2026-12-12 · Claude Code on the Mac (Q3, Q1 Android)
- Did: upgraded the Mac's Flutter to 3.50.3 (Pranit's yes; the SDK's own pubspec.lock change was stashed in ~/development/flutter). Q3: analyze 0 errors, 22 tests pass, privacy link opens. Ran the app on the Android emulator; guest sign-in works against splityaar-app.
- Changed: TRACKER Q3 done, Q1 doing. Committed Flutter-made files: Podfile, xcconfig Pods includes, minSdk = flutter.minSdkVersion, pubspec.lock without google_fonts.
- Left open: Google sign-in on device (Pranit's account), real phone, iPhone (B8), W2 CNAME (the custom domain does not resolve yet, so the privacy link shows a browser error).
### 2026-12-12 · Claude Code on the Mac (B2, B3)
- Did: created Firebase project splityaar-app, Firestore in asia-south1 (a first deploy auto-made an empty nam5 database; deleted and recreated), deployed rules and indexes, ran flutterfire for Android/iOS/web, added debug SHA-1/256, turned on Google/Apple/Anonymous in the console via Chrome, added authorized domains, filled web/public/config.js, added the iOS reversed client id URL scheme, linked Vercel at the repo root, generated the Admin SDK key.
- Changed: TRACKER B2 done, B3 doing, Q1 unblocked, new B8 (Apple finishing).
- Then: Pranit moved the key to his home folder; FIREBASE_SERVICE_ACCOUNT set in Production, redeployed, /api/notify answers 401 not 503.
- Then: ADMIN_UIDS set to Pranit's uid (checked it exists, Google sign-in), redeployed; B3 done.
- Left open: Apple Xcode setup and key (B8); release SHAs at Q2.
- Next: Mac runs Q3 then Q1 on Android; Pranit checks /admin works for him.
### 2026-12-12 · Claude Code on the Mac (status check)
- Did: status check only. Repo clean and up to date with origin/main.
- Found: Flutter 3.44.2 is installed on the Mac; app/lib/firebase_options.dart is still the placeholder that throws, so B2 is not done yet.
- Changed: no TRACKER rows.
- Next: Mac can run Q3 (`flutter analyze && flutter test`) and D2 now; Q1 waits on B2.
### 2026-12-12 ~14:55 IST · splityaar channel (app-builder thread)
- Did: bundled Schibsted Grotesk, Mukta and IBM Plex Mono in app/assets/fonts with OFL.txt, removed google_fonts, Mukta now the fallback for Devanagari on English screens, stamp text uses IBM Plex Mono. Removed Google Fonts from the privacy policy; added web/scripts/build-privacy.py to rebuild /privacy from the markdown.
- Left open: not compiled here; pubspec.lock still lists google_fonts until `flutter pub get` on the Mac (Q3).
### 2026-12-12 ~14:10 IST · splityaar channel (app-builder thread)
- Did: renamed PRD and design canvas to SplitYaar and exported both, plus idea, audience, naming and stack notes, into docs/. Wrote docs/store/ (listing EN/HI/MR + App Store, privacy policy, data safety, release checklist). Added /privacy and /delete-account pages and a favicon to the website, and a privacy link in Profile. Made the icon (written into Android and iOS icon sets) and the Play feature graphic.
- Changed: TRACKER P1, D1 done; T1, A2 review; new rows D2, T3, B6, B7, Q3, N3.
- Left open: Firebase (B2, B3), CNAME (W2), repo public (W3), support email (T3). The Profile change was not compiled (no Flutter in the cloud), see Q3.
- Next: Pranit's gates; Mac runs Q1/Q3; cloud can do B6 (bundle fonts) now.
### 2026-12-12 13:20 IST · marathi-calendar channel (workflow thread)
- Did: added TRACKER.md, CONTEXT.md, CLAUDE.md and docs/WORKFLOW.md from the repo and the splityaar channel.
- Left open: Firebase setup, Vercel secrets, CNAME, repo visibility; PRD and design still carry old names.
- Next: Pranit does the Firebase steps; then run on a phone from the Mac.
