# Release checklist: SplitYaar 1.0.0

Owner key: cloud (Claude in a cloud session) · mac (Claude Code on Pranit's Mac) · chrome
(Claude in Chrome with Pranit present, he approves every save) · pranit (only Pranit).
Each line maps to a TRACKER row where one exists. Tick here and update TRACKER in the same commit.

## Before the first build

- [x] **pranit** Create the Firebase project, add Android and iOS apps, run
      `cd app && flutterfire configure`, deploy rules with `firebase deploy --only firestore:rules`,
      fill `web/public/config.js` (B2, done 2026-12-12 on the Mac: project splityaar-app). Pick region asia-south1 and put it in the privacy policy.
- [x] **pranit** Vercel env vars `FIREBASE_SERVICE_ACCOUNT` and `ADMIN_UIDS` (B3, done 2026-12-12).
- [ ] **pranit** Apple: Sign in with Apple key in Firebase so account deletion can revoke it (README).
- [ ] **cloud** App Check (B4), after B2.
- [x] **cloud** Bundle the fonts so the app doesn't fetch Google Fonts at runtime (B6, done 2026-12-12; Mac checks it in Q3).

## Web and links

- [x] **pranit** CNAME `splityaar` → `cname.vercel-dns.com` at Namecheap (W2). Unblocks
      https://splityaar.pranitpatil.com, /privacy and /delete-account for both stores.
- [x] **pranit** Choose the support email and replace `[SUPPORT EMAIL]` (T3: dev.pranitpatil@gmail.com).
- [ ] **pranit** Make the repo public, or remove "open source" and the GitHub link from the
      listing and site (W3).
- [ ] **pranit** Optional: official trademark search for "SplitYaar" on IP India (N3).

## Device QA and builds (mac)

- [x] `cd app && flutter pub get && flutter analyze && flutter test` (2026-12-12, Flutter 3.50.3)
- [ ] `flutter run` on an Android phone and an iPhone; go through docs/design screens (Q1).
- [ ] Settle up end to end with two real UPI apps; check the QR amount and payee confirm.
- [ ] Push: add an expense on one phone, see the notification on the other.
- [ ] Offline: airplane mode, add an expense, reconnect, check sync.
- [ ] Release signing set up locally (keystore stays off GitHub), then
      `flutter build appbundle --release` and `flutter build ipa --release` (Q2).
- [ ] Screenshots from docs/store/listing.md plan, EN/HI/MR (T2).

## Store consoles (pranit, or chrome with Pranit present)

- [ ] Play: create app "SplitYaar: Group Bills by UPI", default language English (India).
- [ ] Play: store listing from docs/store/listing.md, icon `assets/icon/icon-512.png`,
      feature graphic `assets/feature-graphic/feature-graphic.png`, screenshots.
- [ ] Play: App content: privacy URL, data safety (docs/store/data-safety.md), ads = no,
      target audience 18+, content rating questionnaire, account deletion URL, financial features.
- [ ] Play: testing. New personal developer accounts have had to run a closed test with at least
      12 testers for 14 days before production (Google's rule since Nov 2023, per Play Console
      help; check the current wording in the console, it may not apply to an older account).
- [ ] Play: upload AAB to internal → closed → production, after Pranit's review.
- [ ] App Store Connect: new app, bundle id com.pranitpatil.splityaar, name and subtitle from
      listing.md, App Privacy from data-safety.md, review notes, screenshots, upload IPA, submit.

## After launch

- [ ] **pranit** Turn on Vercel Analytics and Speed Insights in the dashboard if not already on.
- [ ] **pranit** Before about 1,000 daily users: move Firebase to Blaze with a budget alert (B7;
      see docs/decisions/0001-stack.md).
- [ ] **cloud** A month in: read Play's search terms report and adjust title and keywords; search
      volumes were never measured before launch.

## fastlane (set up 2026-12-12)

Config lives in `app/android/fastlane` and `app/ios/fastlane`. Install with `brew install fastlane`.

One-time, Pranit (TRACKER F1):
1. Google Cloud console, project splityaar-app: create a service account (no roles), add a JSON key, save it as `~/keys/splityaar-play-service-account.json` (never in the repo).
2. Play Console > Users and permissions > Invite new users: the service account's email, app SplitYaar, permissions "Release apps to testing tracks", "Release to production…", "Manage store presence".
3. `cd app/android && fastlane android validate` should pass.

Android lanes (run in `app/android`): `internal`, `production` (uploads a draft; Send for review stays in Play Console), `promote` (internal to production draft), `metadata` (store text from `fastlane/metadata/android/en-IN`).
Release notes: `fastlane/metadata/android/en-IN/changelogs/<versionCode>.txt`. Bump `version:` in `app/pubspec.yaml` before each upload.

iOS (`app/ios`, after B8): `fastlane ios beta` builds and uploads to TestFlight. Needs `ASC_KEY_ID`, `ASC_ISSUER_ID` and the .p8 at `~/keys/AuthKey_<id>.p8`, plus `FASTLANE_TEAM_ID`.

The store text in `fastlane/metadata` mirrors `docs/store/listing.md`; change both together.
