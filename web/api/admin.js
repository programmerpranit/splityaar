// POST /api/admin — the SplitYaar admin panel's API (page: /admin).
//
// Only uids listed in the ADMIN_UIDS environment variable get in, checked
// here on every call. Body: { action, ... } — see server/admin-core.js.
import { runAdmin, adminUids } from '../server/admin-core.js';
import { HttpError } from '../server/notify-core.js';
import { firebaseAdminStore, verifyAdminToken } from '../server/firebase-backend.js';

export default async function handler(req, res) {
  res.setHeader('Cache-Control', 'no-store');
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'POST only' });
  }
  try {
    const admins = adminUids();
    if (!admins.size) throw new HttpError(503, 'admin is not set up: add ADMIN_UIDS on Vercel');
    const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
    const uid = m ? await verifyAdminToken(m[1]) : null;
    if (!uid) throw new HttpError(401, 'sign in first');
    if (!admins.has(uid)) throw new HttpError(403, 'this account is not an admin');
    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : req.body || {};
    const result = await runAdmin({ uid, body, admins, store: firebaseAdminStore(), now: Date.now() });
    return res.status(200).json(result);
  } catch (e) {
    const status = e instanceof HttpError ? e.status : 500;
    if (status === 500) console.error(e);
    return res.status(status).json({ error: status === 500 ? 'something went wrong' : e.message });
  }
}
