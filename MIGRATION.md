# Moving SplitYaar off Firebase

SplitYaar runs on Firebase's free plan today. This file says what a move to
your own backend (for example Postgres behind an API) would take, and what is
already in place so it stays a contained job.

## What is already in place

- **One folder knows about Firebase in the app.** Everything that imports a
  Firebase package lives in `app/lib/backend/firebase/`. Screens, state and
  money maths only see three plain Dart interfaces in `app/lib/data/`. A test
  (`app/test/backend_boundary_test.dart`) fails if a Firebase import shows up
  anywhere else.
- **One line picks the backend.** `main.dart` calls `startFirebaseBackend()`
  (`app/lib/backend/firebase/firebase_backend.dart`). A new backend gets its
  own start function with the same shape: it returns a `Repository` and sets
  `AuthService.instance` and `PushService.instance`.
- **Models are plain Dart.** `app/lib/data/models.dart` has no backend types.
  Times are epoch milliseconds, money is whole paise, and each model has its
  own `fromMap` and `toMap`.
- **Ids are made on the client.** New groups, members, expenses, payments and
  activity get a UUID v4 from `newId()` (`app/lib/core/ids.dart`) or
  `crypto.randomUUID()` on the web page. An id never changes when a record
  syncs or moves. Older records have Firestore's 20-character ids, and
  monthly copies use `<firstId>_YYYYMM`, so id columns are `text`, not `uuid`.
- **The server code reaches Firebase through one adapter.**
  `web/server/notify-core.js` decides who gets a push and is plain JS with
  tests. `web/server/firebase-backend.js` is the only server file that knows
  Firebase: it checks the sign-in token, reads the group and sends through FCM.
- **There is an export.** `firebase/scripts/export.js` dumps everything to
  one JSON file, and `firebase/scripts/to-postgres.js` turns that file into
  the schema below plus inserts, in one transaction.

## The interfaces to reimplement

| Interface | Today | Where | What a new backend writes |
| --- | --- | --- | --- |
| `Repository` | Firestore | `app/lib/data/repository.dart` | 6 live streams, about 20 writes, export and delete-me. See "Offline" below |
| `AuthService` | Firebase Auth | `app/lib/data/auth.dart` | Google, Apple and guest sign-in, an ID token for the API, re-auth and account delete |
| `PushService` | FCM | `app/lib/data/push.dart` | Can stay on FCM. Only device saving goes through `Repository` |
| Server adapter | Admin SDK | `web/server/firebase-backend.js` | `verifyUser(token)`, a `store` with the reads `notify-core` needs, `send(messages)` |
| Join page | Firebase JS SDK | `web/src/join.js` | About 20 reads and writes in one 300-line file, swapped for API calls |

Push can stay on FCM after a move: FCM doesn't need Firestore or Firebase
Auth, and it is free. Only the device list moves into your database.

## The data model

```
groups/{groupId}                 name, type, colorKey, memberUids[], createdBy, createdAt, inviteCode, simplifyDebts
  members/{memberId}             name, uid (null until they join), upiId, joinedAt, left
  expenses/{expenseId}           title, amountPaise, date, paidBy{member: paise}, owedBy{member: paise},
                                 splitMode, splitInput, currency, originalAmount, rate, note,
                                 repeatMonthly, recurringOf, createdBy/At, updatedBy/At, deleted
  settlements/{settlementId}     fromMember, toMember, amountPaise, method, status, claimedBy, createdAt, resolvedBy/At
  activity/{activityId}          kind, byUid, byName, at, text, ref, amountPaise (append-only)
invites/{code}                   groupId, groupName, invitedBy, createdBy
users/{uid}/devices/{fcmToken}   lang, platform, updatedAt
pushLimits/{key}                 rate limits for the push function (not exported)
```

The Postgres version, which `to-postgres.js` creates, keeps the same names in
snake case. `memberUids` becomes a `group_users` table. `paidBy`, `owedBy` and
`splitInput` stay as `jsonb`, because balances are always read per expense.
Every child table keys on `(group_id, id)`. The full schema is the `SCHEMA`
string at the top of `firebase/scripts/to-postgres.js`.

Keep the Firebase user ids as your user ids. Then no record needs rewriting:
`uid`, `createdBy`, `byUid` and `group_users` all still match.

## Security rules that must move to the server

Firestore rules (`firebase/firestore.rules`, about 190 lines, with 15 emulator
tests) are the only thing guarding the data today. An API has to check the
same things:

- Only members can read a group or anything in it.
- Joining needs a real invite code, and adds only yourself.
- You edit only your own member row, or claim a not-yet-joined one.
- Expenses must add up: `paidBy` and `owedBy` each sum to `amountPaise`. Firestore rules cannot add up a map, so the rules only check shapes and sizes, and both clients (`countsInBalances` in the app and on the web) skip an expense that does not add up. A custom backend should refuse such an expense when it is written.
- Only the payee confirms or disputes a payment, and only the payer claims or
  cancels it.
- Activity is append-only, except renaming your own entries on account delete.
- Only the owner reads or writes their devices.

The rules tests in `firebase/test/rules.test.js` describe each case and are
a good checklist for the API's own tests.

## Offline: the biggest part of the job

Firestore gives the app three things for free: a full local copy, writes that
queue while offline and send later, and live updates. The `Repository`
methods that write return straight away (`void` or the new id) on purpose,
so the app never waits on the network. A new backend must keep that promise:

1. A local database on the phone (SQLite, for example with `drift`) that the
   `watch...` streams read from.
2. An outbox: each write goes to the local database and a queue, and the queue
   sends when there is signal. `whenSynced()` completes when the queue is
   empty.
3. Updates from the server: a websocket or server-sent events per group, or
   polling with an `updatedAt` cursor.
4. Conflicts: today the last write wins per field. Keeping that is simplest.

A hosted sync layer (for example PowerSync or ElectricSQL in front of
Postgres) does most of this, and would cut this part to days.

## Moving the data

1. Put out an app update that can talk to the new backend but still uses
   Firebase.
2. Pick a quiet hour. Stop writes, for example by deploying rules that allow
   reads only.
3. Export:
   ```sh
   cd firebase
   GOOGLE_APPLICATION_CREDENTIALS=path/to/service-account.json npm run export > splityaar-export.json
   npx firebase auth:export auth-users.json --format=json
   npm run to-postgres -- splityaar-export.json > splityaar.sql
   psql "$DATABASE_URL" -f splityaar.sql
   ```
   The service-account key, the export and the SQL hold real user data. They
   are in `.gitignore`; delete them once the move is done.
4. Import `auth-users.json` into the new sign-in system, keeping the uids.
5. Switch the app's start function and the join page, and point
   `web/api/notify.js` at the new adapter.

## How big a move is

A rough guess for one developer who knows the code:

| Part | Size |
| --- | --- |
| API with the rules above, on Postgres | 1 to 2 weeks |
| App `Repository` with offline sync | 2 to 3 weeks (days with a hosted sync layer) |
| App `AuthService` | 2 to 3 days |
| Join page and server adapter | 2 to 3 days |
| Data move | a day, with the scripts already here |

So about 4 to 6 weeks, most of it offline sync. No screen, model or money
code has to change.
