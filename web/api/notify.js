// POST /api/notify — push notifications for SplitYaar, on Vercel's free plan.
//
// Body: { groupId, type: "reminder", toMember }  or  { groupId, type: "expense", expenseId }
// Header: Authorization: Bearer <Firebase ID token of the signed-in user>
//
// Needs one Vercel environment variable, FIREBASE_SERVICE_ACCOUNT: the JSON
// key of a Firebase service account (see README). It is never in the repo.
// Firebase Cloud Messaging (HTTP v1, through the Admin SDK) is free, and
// the Admin SDK works on the Spark plan, so this costs nothing.
import { initializeApp, cert, getApps } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { planNotification, HttpError } from '../server/notify-core.js';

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

function firestoreStore(db) {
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

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'POST only' });
  }
  try {
    const a = app();
    const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
    if (!m) throw new HttpError(401, 'sign in first');
    let decoded;
    try {
      decoded = await getAuth(a).verifyIdToken(m[1]);
    } catch {
      throw new HttpError(401, 'sign in first');
    }
    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : req.body || {};
    const db = getFirestore(a);
    const { messages } = await planNotification({ uid: decoded.uid, body }, firestoreStore(db));
    if (!messages.length) return res.status(200).json({ sent: 0 });

    const result = await getMessaging(a).sendEach(messages.map((x) => ({
      token: x.token,
      notification: { title: x.title, body: x.body },
      data: x.data,
      android: { priority: 'high' },
      apns: { payload: { aps: { sound: 'default' } } },
    })));
    // Forget phones that uninstalled the app or reset their token.
    await Promise.all(result.responses.map((r, i) => (
      !r.success && DEAD_TOKEN.has(r.error?.code)
        ? db.doc(`users/${messages[i].uid}/devices/${messages[i].token}`).delete().catch(() => {})
        : null)));
    return res.status(200).json({ sent: result.successCount });
  } catch (e) {
    const status = e instanceof HttpError ? e.status : 500;
    if (status === 500) console.error(e);
    return res.status(status).json({ error: status === 500 ? 'something went wrong' : e.message });
  }
}
