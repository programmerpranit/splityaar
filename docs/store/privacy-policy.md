# SplitYaar privacy policy

Draft, written from what the code in this repo does on 2026-12-12. Source for the web copy at
`web/public/privacy.html` (served at https://splityaar.pranitpatil.com/privacy). This is a plain-language draft, not legal
advice. Rebuild the web copy with `python3 web/scripts/build-privacy.py` after editing.

Last updated: 12 December 2026

## Who we are

SplitYaar is a free, open-source app for splitting shared expenses and settling them over UPI.
It is made by Pranit Patil, an individual developer in India (https://pranitpatil.com).
Contact: dev.pranitpatil@gmail.com.

## What SplitYaar does not do

- It never sends, receives or holds money. You pay in your own UPI app.
- It never reads your SMS, contacts, bank accounts or UPI PIN.
- It shows no ads and sells no data. It uses no advertising or tracking SDKs.

## What we store, and why

| Data | Where it comes from | Why |
|---|---|---|
| Your name | You, or your Google/Apple account | Shown to people in your groups |
| Email address | Google or Apple sign-in (not asked for guests) | To keep your account; stored by Firebase Authentication, never shown to other members |
| UPI ID (optional) | You | Shown to group members so they can pay you, and put into your UPI QR code |
| Groups, members, expenses, notes, settlements | You and your group members | The app's main job: working out who owes whom |
| Device push token, app language, platform (Android/iOS) | Your phone | To send reminders and "you got paid" alerts in your language |
| Account id | Created by Firebase | To link your data to you |
| Reports you send (reason, optional details, the group, expense or member reported) | You | So we can review content that breaks the rules and remove it or the person responsible; only we can read reports |
| People you block | You | Kept only on your phone, to hide their names and content from you |

Guests ("Continue as guest") get an anonymous account with no email.

## Who can see your data

- **Members of your groups** see your name, your UPI ID if you added one, and the group's
  expenses. Anyone who opens a group's invite link can see the group's member names and
  balances before joining. Share invite links only with people you trust.
- **Service providers** that run SplitYaar for us, under their own terms:
  - Google Firebase (Authentication, Cloud Firestore, Cloud Messaging) stores account and group
    data and delivers push notifications.
  - Vercel hosts the website and the small server that sends push notifications. It also runs
    Vercel Web Analytics and Speed Insights on the website, which count page views without cookies.
  - Frankfurter (api.frankfurter.dev), a free exchange-rate service, gets the two currency codes and
    your IP address when you add an expense in another currency.
  - When you send a reminder by WhatsApp or SMS, your phone opens that app with a message you can
    edit. SplitYaar sends nothing itself.
- **No one else.** We don't sell or share personal data for advertising.

## Where it's stored

Firebase stores data in Mumbai, India (region asia-south1). Firebase and Vercel may process data in other countries under
their own terms.

## How long we keep it

Until you delete it. When you delete your account, your account, email, UPI ID and push tokens are
removed, and you leave all your groups. Expenses you were part of stay in each group's history under
"Deleted user", so the other members' balances stay correct. Backups kept by our providers expire
on their own schedule.

## Your choices and rights

- **Download your data:** Profile → Download my data gives you a JSON copy.
- **Delete your account:** Profile → Delete my account. If you no longer have the app, see
  https://splityaar.pranitpatil.com/delete-account.
- **Correct your data:** edit your name and UPI ID in Profile; edit or delete expenses in a group.
- **Push notifications:** turn them off any time in your phone's settings.
- Under India's Digital Personal Data Protection Act, 2023 you can ask us about, correct or erase
  your data, and raise a grievance. Write to dev.pranitpatil@gmail.com; we aim to reply within 30 days.

## Children

SplitYaar is not meant for anyone under 18 and we don't knowingly collect their data. If you think a
child has an account, write to us and we'll delete it.

## Security

Data travels over HTTPS. Firestore security rules let only a group's members read or change that
group. No system is perfectly secure, so keep your phone locked.

## Changes

If this policy changes, we'll update the date above and say what changed in the app's release notes.
