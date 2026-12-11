// SplitYaar join page: https://splityaar.pranitpatil.com/j/<code>
// Lets a friend join a group from the browser with no sign-up, see what
// they owe, and settle up over UPI. Anonymous Firebase auth keeps this
// browser tied to its member row.
import { initializeApp } from 'firebase/app';
import { getAuth, signInAnonymously, onAuthStateChanged } from 'firebase/auth';
import {
  getFirestore, doc, getDoc, collection, onSnapshot, updateDoc, writeBatch,
  arrayUnion, query, orderBy, where,
} from 'firebase/firestore';
import {
  netBalances, groupTransfers, formatPaise, plainAmount, looksLikeUpiId,
  inviteCodeFromPath, upiQrPayload,
} from './balances.js';
import QRCode from 'qrcode';

const cfg = window.SPLITYAAR_FIREBASE;
const ANDROID_URL = window.SPLITYAAR_ANDROID_URL || '';
const IOS_URL = window.SPLITYAAR_IOS_URL || '';

const $ = (id) => document.getElementById(id);
const el = (tag, attrs = {}, ...kids) => {
  const n = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') n.className = v;
    else if (k.startsWith('on')) n.addEventListener(k.slice(2), v);
    else n.setAttribute(k, v);
  }
  for (const k of kids) n.append(k instanceof Node ? k : document.createTextNode(String(k)));
  return n;
};
const show = (...nodes) => $('main').replaceChildren(...nodes);
const toast = (text) => {
  const t = $('toast');
  t.textContent = text;
  t.hidden = false;
  clearTimeout(toast.timer);
  toast.timer = setTimeout(() => { t.hidden = true; }, 2200);
};
const copy = async (text) => {
  try { await navigator.clipboard.writeText(text); toast('Copied'); } catch { toast(text); }
};
const now = () => Date.now();
// Same as the app: ids are UUIDs made here, not by the database (MIGRATION.md).
const newId = () => crypto.randomUUID();
// Vercel Web Analytics custom events. Only the event name and a fixed word
// go out: no names, amounts, codes or UPI IDs.
const track = (name, data) => { try { window.va?.('event', { name, data }); } catch { /* analytics is optional */ } };

function message(title, body) {
  show(el('div', { class: 'card' }, el('h2', {}, title), el('p', {}, body)), appLinks());
}

function appLinks() {
  const wrap = el('div', { class: 'applinks' }, el('p', { class: 'muted' }, 'Get SplitYaar to add expenses and get reminders.'));
  if (ANDROID_URL) wrap.append(el('a', { class: 'btn ghost', href: ANDROID_URL }, 'Get it on Android'));
  if (IOS_URL) wrap.append(el('a', { class: 'btn ghost', href: IOS_URL }, 'Get it on iPhone'));
  return wrap;
}

async function main() {
  const code = inviteCodeFromPath(location.pathname);
  if (!code) return message('This link looks broken', 'Ask your friend to send the invite link again.');
  if (!cfg || !cfg.apiKey || cfg.apiKey.startsWith('REPLACE')) {
    return message('Not set up yet', 'This page needs its Firebase settings in config.js.');
  }
  const app = initializeApp(cfg);
  const auth = getAuth(app);
  const db = getFirestore(app);

  const user = await new Promise((resolve) => {
    const stop = onAuthStateChanged(auth, (u) => { if (u) { stop(); resolve(u); } });
    signInAnonymously(auth).catch(() => message('Can’t connect', 'Check your internet and reload.'));
  });
  const uid = user.uid;

  const invSnap = await getDoc(doc(db, 'invites', code)).catch(() => null);
  if (!invSnap || !invSnap.exists()) {
    return message('This link doesn’t work any more', 'Ask for a new invite link in your group chat.');
  }
  const invite = invSnap.data();
  const gid = invite.groupId;
  $('kicker').textContent = `${invite.invitedBy || 'A friend'} invited you to`;
  $('title').textContent = invite.groupName || 'a group';

  // Join (adds this browser's uid to the group). Harmless if already in.
  const gref = doc(db, 'groups', gid);
  let group;
  try {
    group = (await getDoc(gref)).data();
  } catch {
    group = null;
  }
  if (!group) {
    try {
      await updateDoc(gref, { memberUids: arrayUnion(uid), lastJoinCode: code });
      group = (await getDoc(gref)).data();
    } catch {
      return message('Couldn’t join', 'The link may have been replaced. Ask for a new one.');
    }
  }

  let members = [];
  let expenses = [];
  let settlements = [];
  let ready = 0;
  // Live updates redraw the group view only, never a half-finished
  // settle-up or confirm screen.
  let view = 'group';
  const render = () => { if (ready >= 3 && view === 'group') renderGroup(); };
  const sub = (ref, set) => onSnapshot(ref, (s) => {
    set(s.docs.map((d) => ({ id: d.id, ...d.data() })));
    ready += set.first ? 0 : 1;
    set.first = true;
    render();
  });
  const setMembers = (x) => { members = x.sort((a, b) => (a.joinedAt || 0) - (b.joinedAt || 0)); };
  const setExpenses = (x) => { expenses = x; };
  const setSettlements = (x) => { settlements = x; };
  onSnapshot(gref, (s) => { if (s.exists()) { group = s.data(); render(); } });
  sub(collection(db, 'groups', gid, 'members'), setMembers);
  sub(query(collection(db, 'groups', gid, 'expenses'), orderBy('date', 'desc')), setExpenses);
  sub(collection(db, 'groups', gid, 'settlements'), setSettlements);
  // In-app nudges ("Asha asked you to settle"); not needed to draw the page.
  let reminders = [];
  onSnapshot(query(collection(db, 'groups', gid, 'activity'), where('kind', '==', 'reminder')),
    (s) => { reminders = s.docs.map((d) => ({ id: d.id, ...d.data() })); render(); },
    () => {});

  const nameOf = (id) => members.find((m) => m.id === id)?.name || '?';
  const me = () => members.find((m) => m.uid === uid && !m.left);

  function log(batch, kind, byName, text, ref = null) {
    batch.set(doc(collection(db, 'groups', gid, 'activity'), newId()), {
      kind, byUid: uid, byName, at: now(), text, ref,
    });
  }

  function upiField(prefill = '') {
    return el('input', {
      id: 'upi', type: 'text', inputmode: 'email', autocomplete: 'off',
      placeholder: 'Your UPI ID (optional), like name@okbank', value: prefill,
    });
  }

  function readUpi() {
    const v = ($('upi')?.value || '').trim();
    if (v && !looksLikeUpiId(v)) { toast('That doesn’t look like a UPI ID (like name@bank).'); return undefined; }
    return v || null;
  }

  function renderPicker() {
    const ghosts = members.filter((m) => !m.uid && !m.left);
    const list = el('div', { class: 'list' });
    for (const m of ghosts) {
      list.append(el('button', {
        class: 'row pick',
        onclick: async () => {
          const upi = readUpi();
          if (upi === undefined) return;
          const b = writeBatch(db);
          b.update(doc(db, 'groups', gid, 'members', m.id), upi ? { uid, upiId: upi } : { uid });
          log(b, 'member_joined', m.name, 'joined the group');
          await b.commit().then(() => track('joined', { as: 'listed' }), () => toast('Something went wrong. Try again.'));
        },
      }, el('span', { class: 'avatar' }, m.name.trim()[0]?.toUpperCase() || '?'), el('b', {}, m.name)));
    }
    const nameInput = el('input', { id: 'newname', type: 'text', placeholder: 'Your name', autocomplete: 'given-name' });
    const join = el('button', {
      class: 'btn',
      onclick: async () => {
        const name = nameInput.value.trim();
        if (!name) { nameInput.focus(); return; }
        const upi = readUpi();
        if (upi === undefined) return;
        const b = writeBatch(db);
        b.set(doc(collection(db, 'groups', gid, 'members'), newId()), {
          name: name.slice(0, 40), uid, upiId: upi, joinedAt: now(), left: false,
        });
        log(b, 'member_joined', name, 'joined the group');
        await b.commit().then(() => track('joined', { as: 'new' }), () => toast('Something went wrong. Try again.'));
      },
    }, 'Join');
    show(
      el('h2', {}, ghosts.length ? 'Which one is you?' : 'What should we call you?'),
      list,
      el('div', { class: 'card' },
        el('p', { class: 'label' }, ghosts.length ? 'I’m not on the list' : 'Your name'),
        nameInput, upiField(), join),
      el('p', { class: 'muted small' }, 'No sign-up. This browser remembers you for this group.'),
    );
  }

  function renderGroup() {
    view = 'group';
    const mine = me();
    if (!mine) return renderPicker();
    const ids = members.map((m) => m.id);
    const net = netBalances(ids, expenses, settlements)[mine.id] || 0;
    const transfers = groupTransfers(group || {}, ids, expenses, settlements);
    const pending = (from, to) => settlements.find((s) => s.status === 'claimed' && s.fromMember === from && s.toMember === to);

    const card = el('div', { class: 'card balance' },
      el('p', { class: 'label' }, net > 0 ? 'YOU GET BACK' : net < 0 ? 'YOU OWE' : 'ALL SETTLED'),
      el('p', { class: `big ${net < 0 ? 'red' : ''}` }, formatPaise(Math.abs(net))));

    const nudge = reminders.filter((r) => r.ref === mine.id).sort((a, b) => b.at - a.at)[0];
    const paidSince = nudge && settlements.some((x) => x.claimedBy === uid && x.createdAt > nudge.at);
    const banner = net < 0 && nudge && !paidSince && now() - nudge.at < 7 * 86400000
      ? el('div', { class: 'card nudge' }, `${nudge.byName} asked you to settle ${formatPaise(nudge.amountPaise || -net)}.`)
      : '';

    const lines = el('div', { class: 'list' });
    const myLines = transfers.filter((t) => t.from === mine.id || t.to === mine.id);
    if (!myLines.length) lines.append(el('p', { class: 'muted' }, 'Nothing for you to pay or collect right now.'));
    for (const t of myLines) {
      const iPay = t.from === mine.id;
      const p = pending(t.from, t.to);
      const row = el('div', { class: 'row' },
        el('div', {}, el('b', {}, iPay ? `You pay ${nameOf(t.to)}` : `${nameOf(t.from)} pays you`),
          el('div', { class: iPay ? 'red' : 'green' }, formatPaise(t.amount))));
      if (iPay && p) row.append(el('span', { class: 'muted small' }, `Waiting for ${nameOf(t.to)} to confirm`));
      else if (iPay) row.append(el('button', { class: 'btn small', onclick: () => renderSettle(t) }, 'Settle up'));
      else if (p) row.append(el('button', { class: 'btn small', onclick: () => renderConfirm(p) }, 'Check payment'));
      lines.append(row);
    }

    const exp = el('div', { class: 'list' });
    for (const e of expenses.filter((x) => !x.deleted).slice(0, 30)) {
      const d = new Date(e.date);
      exp.append(el('div', { class: 'row' },
        el('div', {}, el('b', {}, e.title),
          el('div', { class: 'muted small' }, `${d.toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })} · paid by ${Object.keys(e.paidBy || {}).map(nameOf).join(', ')}`)),
        el('b', {}, formatPaise(e.amountPaise))));
    }
    if (!exp.childNodes.length) exp.append(el('p', { class: 'muted' }, 'No expenses yet.'));

    show(card, banner, el('h3', {}, 'Who pays whom'), lines, el('h3', {}, 'Expenses'), exp, appLinks());
  }

  function renderSettle(t) {
    view = 'settle';
    const mine = me();
    const payee = members.find((m) => m.id === t.to);
    const upi = (payee?.upiId || '').trim();
    const claim = async (method) => {
      const b = writeBatch(db);
      const ref = doc(collection(db, 'groups', gid, 'settlements'), newId());
      b.set(ref, {
        fromMember: mine.id, toMember: t.to, amountPaise: t.amount, method,
        status: 'claimed', claimedBy: uid, createdAt: now(), resolvedBy: null, resolvedAt: null,
      });
      log(b, 'payment_claimed', mine.name, `says they paid ${payee.name} (${method === 'cash' ? 'cash' : 'UPI'})`, ref.id);
      try {
        await b.commit();
        track('payment_claimed', { method });
        show(el('div', { class: 'card' }, el('div', { class: 'stamp' }, 'PAID?'),
          el('h2', {}, method === 'cash' ? 'Marked as paid in cash' : 'Marked as paid by UPI'),
          el('p', {}, `The balance clears when ${payee.name} confirms they got it.`)),
        el('button', { class: 'btn', onclick: renderGroup }, 'Done'));
      } catch {
        toast('Something went wrong. Try again.');
      }
    };
    const back = el('button', { class: 'link', onclick: renderGroup }, '← Back');
    const head = el('div', { class: 'card balance' }, el('p', { class: 'label' }, `YOU PAY ${payee.name.toUpperCase()}`),
      el('p', { class: 'big' }, formatPaise(t.amount)));
    if (!upi) {
      return show(back, head, el('div', { class: 'card' },
        el('h3', {}, `${payee.name} hasn’t added a UPI ID`),
        el('p', {}, 'Ask them for it in your group chat, or pay in cash and mark it here.')),
      el('button', { class: 'btn ghost', onclick: () => claim('cash') }, 'Paid in cash instead'));
    }
    const qrText = upiQrPayload({ upiId: upi, name: payee.name, amountPaise: t.amount });
    const qrImg = el('img', { class: 'qr', width: '240', height: '240', alt: `UPI QR code for paying ${payee.name}` });
    QRCode.toDataURL(qrText, { margin: 2, width: 480, color: { dark: '#10231A', light: '#FFFFFF' } })
      .then((url) => { qrImg.src = url; })
      .catch(() => qrImg.remove());
    const save = el('a', { class: 'link', download: 'splityaar-upi-qr.png' }, 'Save QR image');
    qrImg.addEventListener('load', () => save.setAttribute('href', qrImg.src));
    show(back, head,
      el('div', { class: 'card qrcard' }, el('p', { class: 'label' }, 'SCAN TO PAY'), qrImg,
        el('p', { class: 'muted small' }, 'Scan with any UPI app on your phone. On this phone? Save the image and pick it from your gallery in GPay, PhonePe or Paytm.'),
        save),
      el('h3', {}, 'Or copy and paste'),
      el('div', { class: 'card row' }, el('div', {}, el('p', { class: 'label' }, `${payee.name.toUpperCase()}'S UPI ID`), el('b', {}, upi)),
        el('button', { class: 'btn small ghost', onclick: () => copy(upi) }, 'Copy')),
      el('div', { class: 'card row' }, el('div', {}, el('p', { class: 'label' }, 'AMOUNT'), el('b', {}, plainAmount(t.amount))),
        el('button', { class: 'btn small ghost', onclick: () => copy(plainAmount(t.amount)) }, 'Copy')),
      el('p', { class: 'muted small' }, 'Open your UPI app and paste. UPI apps don’t let other apps send money to a person, so you pay in your own app. We never touch the money.'),
      el('button', { class: 'btn', onclick: () => claim('upi') }, `I’ve paid ${formatPaise(t.amount)}`),
      el('button', { class: 'btn ghost', onclick: () => claim('cash') }, 'Paid in cash instead'));
  }

  function renderConfirm(s) {
    view = 'confirm';
    const mine = me();
    const resolve = async (status) => {
      const b = writeBatch(db);
      b.update(doc(db, 'groups', gid, 'settlements', s.id), { status, resolvedBy: uid, resolvedAt: now() });
      log(b, status === 'confirmed' ? 'payment_confirmed' : 'payment_disputed', mine.name,
        status === 'confirmed' ? 'confirmed a payment' : 'said a payment didn’t arrive', s.id);
      try { await b.commit(); track(status === 'confirmed' ? 'payment_confirmed' : 'payment_disputed'); renderGroup(); } catch { toast('Something went wrong. Try again.'); }
    };
    show(el('button', { class: 'link', onclick: renderGroup }, '← Back'),
      el('div', { class: 'card balance' }, el('p', { class: 'label' }, `${nameOf(s.fromMember).toUpperCase()} → YOU`),
        el('p', { class: 'big' }, formatPaise(s.amountPaise)),
        el('p', { class: 'muted' }, s.method === 'cash' ? 'In cash' : 'By UPI')),
      el('button', { class: 'btn', onclick: () => resolve('confirmed') }, `Yes, I got ${formatPaise(s.amountPaise)}`),
      el('button', { class: 'btn ghost', onclick: () => resolve('disputed') }, 'I haven’t got it'));
  }
}

main().catch((e) => {
  console.error(e);
  message('Something went wrong', 'Reload the page to try again.');
});
