# SplitYaar: Group Bills by UPI

**Split with anyone. Settle with any UPI app.**

SplitYaar is a free, open-source **bill splitter and group expense tracker** for India, and a **Splitwise alternative** with no daily limits. Split rent with flatmates and PG roommates, share trip expenses for Goa or Manali, divide the electricity bill, and see **who owes who** at a glance. Then **settle by UPI** in your own app (GPay, PhonePe, Paytm, BHIM), and the person who got the money confirms it.

No daily limits. No paywall. No ads in groups. Works in English, हिन्दी and मराठी.

Website: [splityaar.pranitpatil.com](https://splityaar.pranitpatil.com) · Free tools: [trip expense calculator](https://splityaar.pranitpatil.com/trip-expense-calculator), [rent split calculator](https://splityaar.pranitpatil.com/rent-split-calculator) · Android and iOS app built with Flutter and Firebase.

## What's in the MVP

- Groups for a flat, a trip or anything else, with a colour from the rupee notes
- Invite link (`https://splityaar.pranitpatil.com/j/<code>`) that friends can open in the app or straight in the browser, no sign-up
- Add people who haven't joined yet; they claim their spot when they join ("Which one is you?")
- Expenses split equally, by exact amounts, by shares or by percent, with one or several payers
- Trip expenses in another currency, with the rate filled from [Frankfurter](https://frankfurter.dev) and editable
- Monthly repeating expenses (rent, Wi-Fi)
- Simplified "who pays whom", or plain pairwise debts if a group prefers
- Settle up: scan the payee's UPI QR (amount filled in), or copy the UPI ID and amount and open your UPI app, then tap "I've paid"; the balance moves only when the payee confirms
- Remind someone who owes you: a push notification and a nudge they see in the group (app and invite page), or a WhatsApp or SMS message with your UPI ID
- Push notifications when someone adds an expense you share, or reminds you to settle
- Edit and delete with undo, and an activity log of who changed what
- Works offline; changes sync when you're back online
- English, Hindi and Marathi
- Export a group's expenses as CSV
- Download my data (JSON) and delete my account, from Profile

Bill photos come after launch (Firebase Storage needs the paid plan).

### Why no "Pay" button that sends money?

Since April 2024 NPCI doesn't let apps open UPI apps with a person-to-person payment already filled in, and "collect" requests ended in October 2025. So SplitYaar shows a standard UPI QR code (scanning a QR still works, the same way you pay at a shop), or copies the UPI ID and amount and opens your UPI app, and then asks the other person to confirm. SplitYaar never touches money.

### Deleting an account

Profile has "Delete my account". It takes the person out of every group, renames their member row and activity entries to "Deleted user", clears their UPI ID, and deletes the Firebase account and its push tokens. Expenses they were part of stay, so everyone else's balances still add up. For Apple accounts it also revokes Sign in with Apple, as Apple asks, using Firebase's own `revokeTokenWithAuthorizationCode` (set up in step 4 below).

## How it's built

| Part | Tech | Folder |
| --- | --- | --- |
| Android and iOS app | Flutter 3.50+, Riverpod | `app/` |
| Data and sign-in | Firebase Firestore (offline persistence) and Firebase Auth: Google, Apple, guest, behind plain interfaces | `app/lib/data/` (interfaces), `app/lib/backend/firebase/` (Firebase) |
| Security | Firestore rules, tested against the emulator | `firebase/` |
| Invite and join page | Static page + small JS bundle on Vercel | `web/` |
| Push notifications | One Vercel function, Firebase Admin SDK, FCM HTTP v1 | `web/api/notify.js`, `web/server/` |

It runs on Firebase's free **Spark** plan and Vercel's free Hobby plan. There are no Cloud Functions. Push goes through `POST /api/notify` on Vercel: the app sends its Firebase ID token and names a group and a member or expense; the function checks the sign-in, that both people are in the group, that money is really owed, and its rate limits (one reminder per person per day, one push per new expense, 60 calls an hour per person), then writes the text itself. So balances are worked out on the phone (`app/lib/core/balances.dart`) and on the join page (`web/src/balances.js`, the same algorithm). Every amount is stored as whole paise, so totals never drift.

Firestore layout:

```
groups/{groupId}                 name, type, colorKey, memberUids[], inviteCode, simplifyDebts
  members/{memberId}             name, uid (null until they join), upiId, left
  expenses/{expenseId}           title, amountPaise, paidBy{member: paise}, owedBy{member: paise}, ...
  settlements/{settlementId}     fromMember, toMember, amountPaise, method, status (claimed/confirmed/disputed/cancelled)
  activity/{activityId}          who did what, append-only
invites/{code}                   groupId, groupName, invitedBy (lookup by code only)
users/{uid}/devices/{fcmToken}   lang, platform (only the owner can read or write)
pushLimits/{key}                 rate limits, written only by the Vercel function
```

Nothing outside `app/lib/backend/firebase/`, `web/server/firebase-backend.js` and `web/src/join.js` knows about Firebase, and new ids are UUIDs made on the device. [MIGRATION.md](MIGRATION.md) says how to move to your own backend later, with an export script and a Postgres schema.

## Set it up

You need your own Firebase project and (for the invite page) a Vercel project. None of the keys live in this repo.

### 1. Firebase

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com) (the free Spark plan is enough).
2. **Firestore**: create a database (production mode, region `asia-south1` for India).
3. **Authentication > Sign-in method**: turn on **Google**, **Apple** and **Anonymous** (anonymous is used for guests and the web join page).
4. Deploy the rules:
   ```sh
   cd firebase
   npm install
   npx firebase login
   npx firebase use --add          # pick your project
   npx firebase deploy --only firestore:rules,firestore:indexes
   ```
5. Run the rules tests any time with `npm test` (needs Java 11+).

### 2. The app

```sh
cd app
dart pub global activate flutterfire_cli
flutterfire configure --project=<your-project-id> --platforms=android,ios
flutter pub get
flutter run
```

`flutterfire configure` replaces `lib/firebase_options.dart` and adds `google-services.json` / `GoogleService-Info.plist` (both git-ignored).

**Google sign-in on Android** needs your SHA-1 and SHA-256 fingerprints in Firebase (Project settings > Your apps > Android). Get debug ones with `cd android && ./gradlew signingReport`, and add your release and Play App Signing keys before release.

**iOS**: in Xcode, set your team, add the `Runner/Runner.entitlements` file to the Runner target (Signing & Capabilities), and turn on **Sign in with Apple** and **Associated Domains**. For Google sign-in on iOS, add the `REVERSED_CLIENT_ID` from `GoogleService-Info.plist` as a URL scheme.

### 3. Invite page on Vercel

1. Import this repo in Vercel and set the **Root Directory** to `web`. The build settings come from `web/vercel.json`.
2. Fill `web/public/config.js` with your Firebase **web app** config (Firebase console > Project settings > Add app > Web). These values are public by design.
3. Add the domain `splityaar.pranitpatil.com` to the Vercel project and add the CNAME record it shows at your DNS provider.
4. In Firebase **Authentication > Settings > Authorized domains**, add `splityaar.pranitpatil.com`.
5. So invite links open the app instead of the browser, fill in:
   - `web/public/.well-known/assetlinks.json`: your release SHA-256 fingerprint
   - `web/public/.well-known/apple-app-site-association`: your Apple Team ID

Local preview: `cd web && npm install && npm run dev`, then serve `public/` with any static server.

### 4. Push notifications and Apple sign-in cleanup (free)

1. **Service account for the function.** Firebase console > Project settings > Service accounts > Generate new private key. In Vercel > your project > Settings > Environment Variables, add `FIREBASE_SERVICE_ACCOUNT` and paste the whole JSON file as its value, then redeploy. Never commit this file; `.gitignore` blocks the usual names. Without it the app still works, and `/api/notify` answers 503.
2. **iOS push.** In the Apple Developer site, create an APNs key (Keys > +, tick Apple Push Notifications service). Upload it in Firebase console > Project settings > Cloud Messaging > Apple app configuration. In Xcode, Runner > Signing & Capabilities should show Push Notifications and Background Modes > Remote notifications (already in `Runner.entitlements` and `Info.plist`).
3. **Android push.** Nothing more: `google-services.json` from `flutterfire configure` is enough. Android 13+ asks the person the first time they open a group.
4. **Revoking Sign in with Apple on account deletion.** Firebase console > Authentication > Sign-in method > Apple > OAuth code flow configuration: add your Services ID, Apple Team ID, Key ID and the private key of a key with Sign in with Apple enabled. Firebase keeps the key; the app never sees it.
5. Deploy the rules again (`firebase deploy --only firestore:rules`), since they now cover push devices.

### 5. Admin panel and usage dashboards

The admin panel lives at `/admin` on the same Vercel site. It shows users, daily actives, groups, expenses, settle-ups and reminders, lets you look up a user (by uid or email) or a group (by id or invite code), download a user's data, turn their sign-in off and on, and delete an account the same way "Delete my account" does in the app.

1. In Firebase console > Authentication > Sign-in method, turn on Google, and under Settings > Authorized domains add your Vercel domain.
2. Sign in to `/admin` once with your Google account. It will say you are not an admin. Copy your uid from Firebase console > Authentication > Users.
3. In Vercel > Settings > Environment Variables, add `ADMIN_UIDS` with that uid (comma-separate more than one) and redeploy. `FIREBASE_SERVICE_ACCOUNT` from step 4 is needed too. Mark both as Sensitive.
4. Deploy the indexes the overview counts use: `firebase deploy --only firestore:indexes`.

The server checks `ADMIN_UIDS` on every call; the page itself holds no secrets. Every change made from the panel is written to an `adminLog` collection that the apps cannot read.

For usage, open the Vercel project and turn on **Analytics** and **Speed Insights** (both free on the Hobby plan). The pages already load their scripts. The join page sends the events `joined`, `payment_claimed`, `payment_confirmed` and `payment_disputed`, with no names, amounts or UPI IDs. If your Vercel plan does not include custom events, page views and visitors still show. **Observability** in the project shows the API functions' calls and errors. The app's own usage (installs, screens) is in Firebase console > Analytics once it is turned on there.

### Security notes

- Firestore rules check every write's shape and size, but cannot add up a map, so both clients skip any expense whose shares do not add up to its total.
- Any member can name a friend who has not joined yet and set that friend's UPI ID, and anyone with the invite link can take the place of a member who has not joined. Share invite links only with the group, and use "Make a new invite link" in group settings if one leaks.
- Anonymous sign-in is open, so turn on Firebase App Check before a public launch to keep bots from using up the free quota.

### Using your own domain

Change `inviteBaseUrl` in `app/lib/data/providers.dart`, `apiBaseUrl` in `app/lib/data/push.dart`, the host in `app/android/app/src/main/AndroidManifest.xml` and `app/ios/Runner/Runner.entitlements`.

## Tests

```sh
cd app && flutter test         # money maths and balances
cd web && npm test             # same balances in JS, and the push function's checks
cd firebase && npm test        # security rules on the emulator, and the export to Postgres
```

CI runs all three on every push (`.github/workflows/ci.yml`).

## Translations

All text is in `app/lib/l10n/strings.dart`, one map per language. The Hindi and Marathi lines are a first pass and need a native speaker's read before launch. Adding a language means adding a map and its code to `S.supported`.

## Contributing

Issues and pull requests are welcome. Please keep amounts in paise, keep the app working offline, and add a test for any change to the balance maths or the rules.

## Licence

MIT. See [LICENSE](LICENSE).
