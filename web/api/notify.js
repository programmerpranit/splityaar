// POST /api/notify — push notifications for SplitYaar, on Vercel's free plan.
//
// Body: { groupId, type: "reminder", toMember }  or  { groupId, type: "expense", expenseId }
// Header: Authorization: Bearer <ID token of the signed-in user>
//
// This file doesn't know about Firebase. The backend (server/firebase-backend.js)
// checks the token, reads the group and sends the pushes. FCM through the
// Admin SDK is free and works on the Spark plan, so this costs nothing.
import { planNotification, HttpError } from '../server/notify-core.js';
import { firebaseBackend } from '../server/firebase-backend.js';

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'POST only' });
  }
  try {
    const backend = firebaseBackend();
    const m = /^Bearer (.+)$/.exec(req.headers.authorization || '');
    const uid = m ? await backend.verifyUser(m[1]) : null;
    if (!uid) throw new HttpError(401, 'sign in first');
    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : req.body || {};
    const { messages } = await planNotification({ uid, body }, backend.store);
    const sent = messages.length ? await backend.send(messages) : 0;
    return res.status(200).json({ sent });
  } catch (e) {
    const status = e instanceof HttpError ? e.status : 500;
    if (status === 500) console.error(e);
    return res.status(status).json({ error: status === 500 ? 'something went wrong' : e.message });
  }
}
