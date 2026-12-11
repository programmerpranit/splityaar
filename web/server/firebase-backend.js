// The Firebase side of the SplitYaar API. Everything that knows about
// Firebase lives here; api/notify.js and server/notify-core.js only see the
// three things below. A custom backend replaces this file with its own
// verifyUser, store and send (see MIGRATION.md).
//
// Needs one Vercel environment variable, FIREBASE_SERVICE_ACCOUNT: the JSON
// key of a Firebase service account (see README). It is never in the repo.
import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { HttpError } from './notify-core.js';

function app() {
  if (getApps().length) return getApps()[0];
  const raw = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!raw) throw new HttpError(503, 'push is not set up on this server');
  return initializeApp({ credential: cert(JSON.parse(raw)) });
}

const DEAD_TOKEN = new Set([
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
  'messaging/invalid-argument',
]);

/** The data notify-core reads, from Firestore. */
export function firestoreStore(db) {
  const list = async (path) => (await db.collection(path).get()).docs.map((d) => ({ id: d.id, ...d.data() }));
  return {
    async getGroup(gid) {
      const s = await db.doc(`groups/${gid}`).get();
      return s.exists ? s.data() : null;
    },
    getMembers: (gid) => list(`groups/${gid}/members`),
    getExpenses: (gid) => list(`groups/${gid}/expenses`),
    getSettlements: (gid) => list(`groups/${gid}/settlements`),
    async getExpense(gid, eid) {
      const s = await db.doc(`groups/${gid}/expenses/${eid}`).get();
      return s.exists ? s.data() : null;
    },
    async getDevices(uids) {
      const out = [];
      for (const uid of uids) {
        const snap = await db.collection(`users/${uid}/devices`).get();
        for (const d of snap.docs) out.push({ uid, token: d.id, lang: d.get('lang') || 'en' });
      }
      return out;
    },
    removeDevice: (uid, token) => db.doc(`users/${uid}/devices/${token}`).delete(),
    // Rate-limit docs live in pushLimits/, which the app can't read or write.
    takeSlot(key, gapMs, now) {
      const ref = db.doc(`pushLimits/${key}`);
      return db.runTransaction(async (tx) => {
        const s = await tx.get(ref);
        if (s.exists && now - s.get('at') < gapMs) return false;
        tx.set(ref, { at: now });
        return true;
      });
    },
    countCall(uid, windowMs, max, now) {
      const ref = db.doc(`pushLimits/caller_${uid}`);
      return db.runTransaction(async (tx) => {
        const s = await tx.get(ref);
        const start = s.exists ? s.get('start') : 0;
        if (now - start >= windowMs) {
          tx.set(ref, { start: now, count: 1 });
          return true;
        }
        if (s.get('count') >= max) return false;
        tx.update(ref, { count: FieldValue.increment(1) });
        return true;
      });
    },
  };
}

/** Firebase Auth, Firestore and FCM behind the three calls the API needs. */
export function firebaseBackend() {
  const a = app();
  const store = firestoreStore(getFirestore(a));
  return {
    store,
    /** The signed-in user's id, or null if the token isn't valid. */
    async verifyUser(token) {
      try {
        return (await getAuth(a).verifyIdToken(token)).uid;
      } catch {
        return null;
      }
    },
    /** Sends pushes and forgets phones that uninstalled the app. */
    async send(messages) {
      const result = await getMessaging(a).sendEach(messages.map((x) => ({
        token: x.token,
        notification: { title: x.title, body: x.body },
        data: x.data,
        android: { priority: 'high' },
        apns: { payload: { aps: { sound: 'default' } } },
      })));
      await Promise.all(result.responses.map((r, i) => (
        !r.success && DEAD_TOKEN.has(r.error?.code)
          ? store.removeDevice(messages[i].uid, messages[i].token).catch(() => {})
          : null)));
      return result.successCount;
    },
  };
}
