// The admin panel's server side, kept apart from Firebase so it can be tested
// with a fake store (test/admin.test.js) and moved to another backend.
//
// Only accounts whose uid is in the ADMIN_UIDS environment variable get in.
// The check is here, on the server, for every call; the page only shows
// what this returns.
import { HttpError } from './notify-core.js';

export const DELETED_NAME = 'Deleted user';

export function adminUids(env = process.env) {
  return new Set(String(env.ADMIN_UIDS || '').split(',').map((s) => s.trim()).filter(Boolean));
}

const text = (v, max = 200) => (typeof v === 'string' && v.trim() && v.length <= max ? v.trim() : null);

/**
 * Runs one admin action. `store` is the backend (server/firebase-backend.js
 * has the Firebase one). Every change is written to the admin log.
 */
export async function runAdmin({ uid, body, admins, store, now = Date.now() }) {
  if (!admins.size) throw new HttpError(503, 'admin is not set up: add ADMIN_UIDS on Vercel');
  if (!uid || !admins.has(uid)) throw new HttpError(403, 'this account is not an admin');
  const action = body?.action;

  switch (action) {
    case 'overview':
      return store.overview(now);

    case 'findUser': {
      const q = text(body.query);
      if (!q) throw new HttpError(400, 'type a uid or an email');
      const user = await store.findUser(q);
      if (!user) throw new HttpError(404, 'no user with that uid or email');
      return { user, groups: await store.groupsOf(user.uid) };
    }

    case 'findGroup': {
      const q = text(body.query, 100);
      if (!q) throw new HttpError(400, 'type a group id or an invite code');
      const group = await store.findGroup(q);
      if (!group) throw new HttpError(404, 'no group with that id or invite code');
      return { group };
    }

    case 'exportUser': {
      const target = text(body.uid, 128);
      if (!target) throw new HttpError(400, 'uid is missing');
      const user = await store.findUser(target);
      if (!user) throw new HttpError(404, 'no user with that uid');
      const data = await store.exportUser(target);
      await store.logAdmin({ by: uid, action, target, at: now });
      return { data };
    }

    case 'setDisabled': {
      const target = text(body.uid, 128);
      if (!target || typeof body.disabled !== 'boolean') throw new HttpError(400, 'uid and disabled are needed');
      if (target === uid) throw new HttpError(400, 'you cannot turn off your own sign-in here');
      await store.setDisabled(target, body.disabled);
      await store.logAdmin({ by: uid, action, target, disabled: body.disabled, at: now });
      return { ok: true };
    }

    case 'deleteUser': {
      const target = text(body.uid, 128);
      if (!target) throw new HttpError(400, 'uid is missing');
      // The page asks you to type the uid again; the server checks it too.
      if (body.confirm !== target) throw new HttpError(400, 'type the uid again to confirm');
      if (target === uid || admins.has(target)) throw new HttpError(400, 'admins cannot be deleted here');
      const user = await store.findUser(target);
      if (!user) throw new HttpError(404, 'no user with that uid');
      // Same as "Delete my account" in the app: their name becomes
      // "Deleted user" in each group, their UPI ID goes, they leave, their
      // phones stop getting pushes, then the sign-in account is deleted.
      const groups = await store.groupsOf(target);
      for (const g of groups) await store.forgetInGroup(g.id, target, DELETED_NAME, now);
      await store.removeAllDevices(target);
      await store.deleteAuthUser(target);
      await store.logAdmin({ by: uid, action, target, groups: groups.length, at: now });
      return { ok: true, groups: groups.length };
    }

    default:
      throw new HttpError(400, 'unknown action');
  }
}
