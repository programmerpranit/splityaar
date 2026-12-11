// Decides who gets a push notification and what it says. Kept apart from
// Firebase so it can be tested with plain objects (test/notify.test.js).
//
// The caller only names a group and a member or expense. Everything in the
// message (names, amounts) is read from Firestore here, so a caller can't
// send arbitrary text to someone else's phone.
import { groupTransfers, formatPaise } from '../src/balances.js';

export const REMINDER_GAP_MS = 20 * 60 * 60 * 1000; // one push per person per ~day
export const EXPENSE_MAX_AGE_MS = 60 * 60 * 1000; // only fresh expenses notify
export const CALLER_WINDOW_MS = 60 * 60 * 1000;
export const CALLER_MAX_PER_WINDOW = 60;

const TEXT = {
  en: {
    reminder: '{name} asked you to settle {amt}.',
    expense: '{name} added {title}: {amt}. Your share is {share}.',
  },
  hi: {
    reminder: '{name} ने आपसे {amt} चुकाने को कहा है।',
    expense: '{name} ने {title} जोड़ा: {amt}। आपका हिस्सा {share} है।',
  },
  mr: {
    reminder: '{name} ने तुम्हाला {amt} चुकवायला सांगितले आहे.',
    expense: '{name} ने {title} जोडले: {amt}. तुमचा वाटा {share} आहे.',
  },
};

export function fill(lang, key, args) {
  let s = (TEXT[lang] || TEXT.en)[key] || TEXT.en[key];
  for (const [k, v] of Object.entries(args)) s = s.replaceAll(`{${k}}`, String(v));
  return s;
}

export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const clip = (s, n) => {
  const t = String(s || '').trim();
  return t.length > n ? `${t.slice(0, n - 1)}…` : t;
};

/**
 * @param {object} req  { uid, body: { groupId, type, toMember?, expenseId? } }
 * @param {object} store  data access, see api/notify.js for the Firestore one:
 *   getGroup(gid), getMembers(gid), getExpenses(gid), getSettlements(gid),
 *   getExpense(gid, eid), getDevices(uids) -> [{ uid, token, lang }],
 *   takeSlot(key, gapMs, now) -> bool, countCall(uid, windowMs, max, now) -> bool
 * @returns {Promise<{ messages: Array<{ token, uid, title, body, data }> }>}
 */
export async function planNotification({ uid, body }, store, now = Date.now()) {
  const { groupId, type } = body || {};
  if (typeof groupId !== 'string' || !groupId || groupId.includes('/')) {
    throw new HttpError(400, 'groupId is required');
  }
  if (type !== 'reminder' && type !== 'expense') throw new HttpError(400, 'unknown type');

  const group = await store.getGroup(groupId);
  if (!group || !(group.memberUids || []).includes(uid)) {
    throw new HttpError(403, 'not a member of this group');
  }
  if (!(await store.countCall(uid, CALLER_WINDOW_MS, CALLER_MAX_PER_WINDOW, now))) {
    throw new HttpError(429, 'too many notifications, try later');
  }
  const members = await store.getMembers(groupId);
  const byId = new Map(members.map((m) => [m.id, m]));
  const inGroup = (m) => m && !m.left && m.uid && group.memberUids.includes(m.uid);
  const sender = members.find((m) => m.uid === uid && !m.left);
  if (!sender) throw new HttpError(403, 'not a member of this group');
  const title = clip(group.name, 60);

  if (type === 'reminder') {
    const target = byId.get(body.toMember);
    if (!inGroup(target) || target.uid === uid) throw new HttpError(400, 'cannot remind this person');
    const [expenses, settlements] = await Promise.all([
      store.getExpenses(groupId), store.getSettlements(groupId),
    ]);
    const owed = groupTransfers(group, members.map((m) => m.id), expenses, settlements)
      .find((t) => t.from === target.id && t.to === sender.id);
    if (!owed) throw new HttpError(409, 'they don’t owe you anything here');
    if (!(await store.takeSlot(`r_${groupId}_${uid}_${target.uid}`, REMINDER_GAP_MS, now))) {
      throw new HttpError(429, 'already reminded recently');
    }
    const devices = await store.getDevices([target.uid]);
    return {
      messages: devices.map((d) => ({
        token: d.token,
        uid: d.uid,
        title,
        body: fill(d.lang, 'reminder', { name: clip(sender.name, 40), amt: formatPaise(owed.amount) }),
        data: { type: 'reminder', groupId },
      })),
    };
  }

  // A new expense: tell everyone who shares it, once.
  if (typeof body.expenseId !== 'string' || !body.expenseId || body.expenseId.includes('/')) {
    throw new HttpError(400, 'expenseId is required');
  }
  const e = await store.getExpense(groupId, body.expenseId);
  if (!e || e.deleted || e.createdBy !== uid) throw new HttpError(400, 'not your expense');
  if (!(now - (e.createdAt || 0) < EXPENSE_MAX_AGE_MS)) throw new HttpError(409, 'too old to notify');
  if (!(await store.takeSlot(`e_${groupId}_${body.expenseId}`, Infinity, now))) {
    return { messages: [] }; // already sent
  }
  const shares = e.owedBy || {};
  const uidToMember = new Map();
  for (const mid of Object.keys(shares)) {
    const m = byId.get(mid);
    if (inGroup(m) && m.uid !== uid && shares[mid] > 0) uidToMember.set(m.uid, m);
  }
  const devices = await store.getDevices([...uidToMember.keys()]);
  return {
    messages: devices.map((d) => ({
      token: d.token,
      uid: d.uid,
      title,
      body: fill(d.lang, 'expense', {
        name: clip(sender.name, 40),
        title: clip(e.title, 40),
        amt: formatPaise(e.amountPaise),
        share: formatPaise(shares[uidToMember.get(d.uid).id]),
      }),
      data: { type: 'expense', groupId, expenseId: body.expenseId },
    })),
  };
}
