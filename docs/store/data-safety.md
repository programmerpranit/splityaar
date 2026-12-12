# Data safety (Google Play) and privacy labels (App Store)

Answers drafted from the code on 2026-12-12. Re-check against the app before each release; if a
new SDK or field is added, update this file, the privacy policy and both consoles together.
Pranit enters these in Play Console (App content → Data safety) and App Store Connect
(App Privacy). Entering them is his step.

## Google Play: data safety form

**Does your app collect or share any of the required user data types?** Yes.
**Is all user data encrypted in transit?** Yes (Firebase and Vercel use HTTPS only).
**Do you provide a way for users to request that their data is deleted?** Yes: in the app
(Profile → Delete my account) and on the web at https://splityaar.pranitpatil.com/delete-account.

"Shared" in Play's sense means sent to a third party other than a service provider; Firebase and
Vercel act as service providers, so nothing below is marked shared.

| Play category → type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|
| Personal info → Name | Yes | No | Required | App functionality, Account management |
| Personal info → Email address | Yes | No | Optional (guests skip sign-in) | Account management |
| Personal info → User IDs | Yes | No | Required | App functionality, Account management |
| Financial info → Other financial info (UPI ID, expense amounts and settlements) | Yes | No | UPI ID optional; expenses required to use the app | App functionality |
| App activity → Other user-generated content (group names, expense notes) | Yes | No | Required | App functionality |
| Device or other IDs → Device or other IDs (FCM push token) | Yes | No | Optional (only if notifications allowed) | App functionality (push) |

Not collected: location, contacts, photos or files (bill photos are not built yet; add Photos
when they ship), SMS, calls, health, web history, purchase history, crash logs and diagnostics
(no Crashlytics yet; add if it ships), advertising ID.

Data processed ephemerally only, not collected: the currency pair sent to Frankfurter for an
exchange rate.

## App Store: App Privacy ("nutrition label")

Tracking: **No.** SplitYaar does not track users across other companies' apps or websites.

Data Linked to You:

| Apple type | Purpose |
|---|---|
| Contact Info → Name | App Functionality |
| Contact Info → Email Address | App Functionality (account) |
| Identifiers → User ID | App Functionality |
| Identifiers → Device ID (push token) | App Functionality |
| Financial Info → Other Financial Info (UPI ID, expenses) | App Functionality |
| User Content → Other User Content (group names, notes) | App Functionality |

Data Not Linked to You: none collected by the app. (Website analytics run only on the website.)

## Other console answers

- **Ads:** No ads.
- **Target audience:** 18+. Not designed for children. No teacher-approved programme.
- **Financial features (Play):** the app does not move money, lend, or offer crypto or banking.
  If Play asks, pick the option closest to "budgeting / expense tracking" or "none of these"; it
  only links to UPI apps. Check the exact wording when filling the form (TRACKER L2).
- **Government apps / news / health:** No.
- **Account deletion:** in-app and web URL above.
- **Login credentials for review:** not needed; "Continue as guest" opens every feature.
