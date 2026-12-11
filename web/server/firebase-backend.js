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

/** What the admin panel reads and changes, from Firebase. */
export function firebaseAdminStore() {
  const a = app();
  const db = getFirestore(a);
  const auth = getAuth(a);
  const count = async (q) => (await q.count().get()).data().count;
  const userView = (u) => ({
    uid: u.uid,
    email: u.email || null,
    name: u.displayName || null,
    guest: u.providerData.length === 0,
    providers: u.providerData.map((p) => p.providerId),
    disabled: u.disabled,
    createdAt: Date.parse(u.metadata.creationTime) || null,
    lastSignIn: Date.parse(u.metadata.lastSignInTime) || null,
    lastActive: Date.parse(u.metadata.lastRefreshTime) || null,
  });

  return {
    async overview(now) {
      const day = 86400000;
      const users = { total: 0, guests: 0, new7d: 0, active1d: 0, active7d: 0, active30d: 0, disabled: 0 };
      let pageToken;
      do {
        const page = await auth.listUsers(1000, pageToken);
        for (const u of page.users.map(userView)) {
          users.total++;
          if (u.guest) users.guests++;
          if (u.disabled) users.disabled++;
          if (u.createdAt && now - u.createdAt < 7 * day) users.new7d++;
          const seen = Math.max(u.lastActive || 0, u.lastSignIn || 0);
          if (now - seen < day) users.active1d++;
          if (now - seen < 7 * day) users.active7d++;
          if (now - seen < 30 * day) users.active30d++;
        }
        pageToken = page.pageToken;
      } while (pageToken);
      const since = now - 7 * day;
      const [groups, expenses, settlements, confirmed, reminders, devices, expenses7d] = await Promise.all([
        count(db.collection('groups')),
        count(db.collectionGroup('expenses')),
        count(db.collectionGroup('settlements')),
        count(db.collectionGroup('settlements').where('status', '==', 'confirmed')),
        count(db.collectionGroup('activity').where('kind', '==', 'reminder')),
        count(db.collectionGroup('devices')),
        count(db.collectionGroup('expenses').where('createdAt', '>=', since)),
      ]);
      return {
        users,
        counts: { groups, expenses, expenses7d, settlements, confirmed, reminders, devices },
        projectId: JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT).project_id || null,
        at: now,
      };
    },

    async findUser(q) {
      try {
        return userView(q.includes('@') ? await auth.getUserByEmail(q) : await auth.getUser(q));
      } catch (e) {
        if (e.code === 'auth/user-not-found' || e.code === 'auth/invalid-uid' || e.code === 'auth/invalid-email') return null;
        throw e;
      }
    },

    async groupsOf(uid) {
      const snap = await db.collection('groups').where('memberUids', 'array-contains', uid).get();
      return snap.docs.map((d) => ({ id: d.id, name: d.get('name'), type: d.get('type'), members: (d.get('memberUids') || []).length }));
    },

    async findGroup(q) {
      let snap = /^[A-Za-z0-9_-]{1,100}$/.test(q) ? await db.doc(`groups/${q}`).get() : null;
      if (!snap?.exists) {
        const inv = /^[A-Za-z0-9_-]{10,40}$/.test(q) ? await db.doc(`invites/${q}`).get() : null;
        if (!inv?.exists) return null;
        snap = await db.doc(`groups/${inv.get('groupId')}`).get();
        if (!snap.exists) return null;
      }
      const ref = snap.ref;
      const [members, expenses, settlements, activity] = await Promise.all([
        ref.collection('members').get(),
        count(ref.collection('expenses')),
        count(ref.collection('settlements')),
        ref.collection('activity').orderBy('at', 'desc').limit(20).get(),
      ]);
      const g = snap.data();
      return {
        id: snap.id,
        name: g.name,
        type: g.type,
        createdBy: g.createdBy,
        createdAt: g.createdAt || null,
        currency: g.currency || 'INR',
        members: members.docs.map((m) => ({
          id: m.id, name: m.get('name'), uid: m.get('uid') || null,
          joined: !!m.get('uid'), left: !!m.get('left'), hasUpi: !!m.get('upiId'),
        })),
        expenses,
        settlements,
        // Recent activity says who did what; amounts and notes stay out.
        activity: activity.docs.map((x) => ({ kind: x.get('kind'), byName: x.get('byName'), at: x.get('at') })),
      };
    },

    async exportUser(uid) {
      const out = { account: await this.findUser(uid), groups: [] };
      const list = async (ref) => (await ref.get()).docs.map((d) => ({ id: d.id, ...d.data() }));
      for (const g of await this.groupsOf(uid)) {
        const ref = db.doc(`groups/${g.id}`);
        out.groups.push({
          group: { id: g.id, ...(await ref.get()).data() },
          members: await list(ref.collection('members')),
          expenses: await list(ref.collection('expenses')),
          settlements: await list(ref.collection('settlements')),
          activity: await list(ref.collection('activity')),
        });
      }
      return out;
    },

    setDisabled: (uid, disabled) => auth.updateUser(uid, { disabled }),

    // Same steps as forgetMe in the app's Firestore repository.
    async forgetInGroup(gid, uid, deletedName, now) {
      const ref = db.doc(`groups/${gid}`);
      const [mine, acts] = await Promise.all([
        ref.collection('members').where('uid', '==', uid).get(),
        ref.collection('activity').where('byUid', '==', uid).get(),
      ]);
      const writes = [
        ...mine.docs.map((m) => (b) => b.update(m.ref, { name: deletedName, upiId: null, left: true })),
        ...acts.docs.map((x) => (b) => b.update(x.ref, { byName: deletedName })),
      ];
      for (let i = 0; i < writes.length; i += 400) {
        const b = db.batch();
        writes.slice(i, i + 400).forEach((w) => w(b));
        await b.commit();
      }
      const b = db.batch();
      b.set(ref.collection('activity').doc(crypto.randomUUID()), {
        kind: 'member_left', byUid: uid, byName: deletedName, at: now, text: 'deleted their account', ref: null,
      });
      b.update(ref, { memberUids: FieldValue.arrayRemove(uid) });
      await b.commit();
    },

    async removeAllDevices(uid) {
      const snap = await db.collection(`users/${uid}/devices`).get();
      await Promise.all(snap.docs.map((d) => d.ref.delete()));
    },

    deleteAuthUser: (uid) => auth.deleteUser(uid),

    // adminLog/ has no client rule, so only the server can read or write it.
    logAdmin: (entry) => db.collection('adminLog').add(entry),
  };
}

/** The uid behind a token, refusing tokens from accounts signed out or turned off since. */
export async function verifyAdminToken(token) {
  try {
    return (await getAuth(app()).verifyIdToken(token, true)).uid;
  } catch {
    return null;
  }
}
