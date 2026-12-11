// SplitYaar admin panel: https://splityaar.pranitpatil.com/admin
// Sign in with Google; the server (api/admin.js) lets in only the uids in
// ADMIN_UIDS. This page shows what the server returns and nothing more.
// Text goes in with textContent only, never as HTML.
import { initializeApp } from 'firebase/app';
import { getAuth, GoogleAuthProvider, signInWithPopup, onAuthStateChanged, signOut } from 'firebase/auth';

const cfg = window.SPLITYAAR_FIREBASE;
const $ = (id) => document.getElementById(id);
const el = (tag, attrs = {}, ...kids) => {
  const n = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k === 'class') n.className = v;
    else if (k.startsWith('on')) n.addEventListener(k.slice(2), v);
    else n.setAttribute(k, v);
  }
  for (const k of kids) if (k != null) n.append(k instanceof Node ? k : document.createTextNode(String(k)));
  return n;
};
const show = (...nodes) => $('main').replaceChildren(...nodes);
const when = (ms) => (ms ? new Date(ms).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }) : '—');
const num = (n) => (n ?? 0).toLocaleString('en-IN');

let auth;

async function call(body) {
  const token = await auth.currentUser.getIdToken();
  const r = await fetch('/api/admin', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify(body),
  });
  const data = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(data.error || `request failed (${r.status})`);
  return data;
}

function stat(label, value, note) {
  return el('div', { class: 'card stat' }, el('p', { class: 'label' }, label), el('p', { class: 'big' }, value), note ? el('p', { class: 'muted small' }, note) : null);
}

function errorBox(e) {
  return el('div', { class: 'card' }, el('p', { class: 'red' }, e.message));
}

async function overview(box) {
  box.replaceChildren(el('p', { class: 'muted' }, 'Counting…'));
  try {
    const o = await call({ action: 'overview' });
    const u = o.users; const c = o.counts;
    const links = el('p', { class: 'small' });
    if (o.projectId) {
      const p = encodeURIComponent(o.projectId);
      links.append(
        el('a', { href: `https://console.firebase.google.com/project/${p}/firestore/databases/-default-/usage`, target: '_blank', rel: 'noopener' }, 'Firestore quota'),
        ' · ',
        el('a', { href: `https://console.firebase.google.com/project/${p}/authentication/users`, target: '_blank', rel: 'noopener' }, 'Auth users'),
        ' · ',
      );
    }
    links.append(el('a', { href: 'https://vercel.com/dashboard', target: '_blank', rel: 'noopener' }, 'Vercel analytics'));
    box.replaceChildren(
      el('div', { class: 'grid' },
        stat('Users', num(u.total), `${num(u.guests)} guests · ${num(u.new7d)} new this week`),
        stat('Active today', num(u.active1d), `${num(u.active7d)} this week · ${num(u.active30d)} this month`),
        stat('Groups', num(c.groups)),
        stat('Expenses', num(c.expenses), `${num(c.expenses7d)} this week`),
        stat('Settle-ups', num(c.settlements), `${num(c.confirmed)} confirmed`),
        stat('Reminders sent', num(c.reminders)),
        stat('Phones with push', num(c.devices)),
        stat('Sign-ins turned off', num(u.disabled)),
      ),
      el('p', { class: 'muted small' }, `Counted ${when(o.at)}. Each refresh costs about 1 Firestore read per 1,000 documents counted.`),
      links,
    );
  } catch (e) { box.replaceChildren(errorBox(e)); }
}

function download(name, data) {
  const url = URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' }));
  const a = el('a', { href: url, download: name });
  document.body.append(a); a.click(); a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 5000);
}

function userCard(r, out, rerun) {
  const u = r.user;
  const actions = el('div', { class: 'actions' });
  const status = el('p', { class: 'small' });
  const busy = async (fn) => {
    for (const b of actions.querySelectorAll('button')) b.disabled = true;
    try { await fn(); } catch (e) { status.textContent = e.message; status.className = 'small red'; }
    for (const b of actions.querySelectorAll('button')) b.disabled = false;
  };
  actions.append(
    el('button', { class: 'btn ghost', onclick: () => busy(async () => {
      const { data } = await call({ action: 'exportUser', uid: u.uid });
      download(`splityaar-user-${u.uid}.json`, data);
      status.textContent = 'Data downloaded.'; status.className = 'small green';
    }) }, 'Download their data'),
    el('button', { class: 'btn ghost', onclick: () => busy(async () => {
      const off = !u.disabled;
      if (!confirm(off ? 'Turn off sign-in for this account? You can turn it back on.' : 'Turn sign-in back on for this account?')) return;
      await call({ action: 'setDisabled', uid: u.uid, disabled: off });
      rerun();
    }) }, u.disabled ? 'Turn sign-in back on' : 'Turn off sign-in'),
    el('button', { class: 'btn danger', onclick: () => busy(async () => {
      const typed = prompt(`This deletes the account and renames them to "Deleted user" in ${r.groups.length} group(s). It can't be undone.\n\nType the uid to confirm:\n${u.uid}`);
      if (typed === null) return;
      if (typed.trim() !== u.uid) { status.textContent = 'The uid did not match, so nothing was deleted.'; status.className = 'small red'; return; }
      const done = await call({ action: 'deleteUser', uid: u.uid, confirm: typed.trim() });
      out.replaceChildren(el('div', { class: 'card' }, el('p', { class: 'green' }, `Deleted. They were taken out of ${done.groups} group(s).`)));
    }) }, 'Delete account'),
  );
  return el('div', { class: 'card' },
    el('h3', {}, u.name || u.email || (u.guest ? 'Guest' : 'No name')),
    el('dl', {},
      el('dt', {}, 'uid'), el('dd', { class: 'mono-val' }, u.uid),
      el('dt', {}, 'Email'), el('dd', {}, u.email || '—'),
      el('dt', {}, 'Sign-in'), el('dd', {}, u.guest ? 'guest' : u.providers.join(', ')),
      el('dt', {}, 'Joined'), el('dd', {}, when(u.createdAt)),
      el('dt', {}, 'Last active'), el('dd', {}, when(Math.max(u.lastActive || 0, u.lastSignIn || 0))),
      el('dt', {}, 'Status'), el('dd', { class: u.disabled ? 'red' : '' }, u.disabled ? 'sign-in turned off' : 'active'),
    ),
    el('p', { class: 'label' }, `Groups (${r.groups.length})`),
    el('ul', {}, ...r.groups.map((g) => el('li', {}, `${g.name} · ${g.type} · ${g.members} members · `, el('span', { class: 'mono-val' }, g.id)))),
    actions, status,
  );
}

function groupCard(g) {
  return el('div', { class: 'card' },
    el('h3', {}, g.name),
    el('dl', {},
      el('dt', {}, 'id'), el('dd', { class: 'mono-val' }, g.id),
      el('dt', {}, 'Type'), el('dd', {}, g.type || '—'),
      el('dt', {}, 'Created'), el('dd', {}, when(g.createdAt)),
      el('dt', {}, 'Expenses'), el('dd', {}, num(g.expenses)),
      el('dt', {}, 'Settle-ups'), el('dd', {}, num(g.settlements)),
    ),
    el('p', { class: 'label' }, `Members (${g.members.length})`),
    el('ul', {}, ...g.members.map((m) => el('li', {}, m.name, m.left ? ' · left' : m.joined ? ' · joined' : ' · not joined yet', m.hasUpi ? ' · has UPI ID' : '', m.uid ? el('span', { class: 'mono-val' }, ` · ${m.uid}`) : null))),
    el('p', { class: 'label' }, 'Recent activity'),
    el('ul', {}, ...g.activity.map((a) => el('li', {}, `${when(a.at)} · ${a.byName} · ${a.kind.replaceAll('_', ' ')}`))),
  );
}

function search(label, hint, action) {
  const out = el('div');
  const input = el('input', { placeholder: hint, autocomplete: 'off', spellcheck: 'false' });
  const run = async () => {
    const query = input.value.trim();
    if (!query) return;
    out.replaceChildren(el('p', { class: 'muted' }, 'Looking…'));
    try {
      const r = await call({ action, query });
      out.replaceChildren(action === 'findUser' ? userCard(r, out, run) : groupCard(r.group));
    } catch (e) { out.replaceChildren(errorBox(e)); }
  };
  input.addEventListener('keydown', (e) => { if (e.key === 'Enter') run(); });
  return el('section', {}, el('h2', {}, label), el('div', { class: 'searchrow' }, input, el('button', { class: 'btn', onclick: run }, 'Find')), out);
}

function signedInView(user) {
  const box = el('div');
  show(
    el('p', { class: 'muted small' }, `Signed in as ${user.email || user.uid} · `, el('a', { href: '#', onclick: (e) => { e.preventDefault(); signOut(auth); } }, 'sign out')),
    el('section', {}, el('h2', {}, 'Overview ', el('button', { class: 'btn ghost small', onclick: () => overview(box) }, 'Refresh')), box),
    search('Find a user', 'uid or email', 'findUser'),
    search('Find a group', 'group id or invite code', 'findGroup'),
  );
  overview(box);
}

function signedOutView(note) {
  show(el('div', { class: 'card' },
    el('p', {}, 'Only the SplitYaar admin account can use this page.'),
    note ? el('p', { class: 'red small' }, note) : null,
    el('button', { class: 'btn', onclick: async () => {
      try { await signInWithPopup(auth, new GoogleAuthProvider()); } catch (e) { signedOutView(e.code === 'auth/popup-closed-by-user' ? null : e.message); }
    } }, 'Sign in with Google'),
  ));
}

function main() {
  if (!cfg || String(cfg.apiKey).startsWith('REPLACE')) {
    return show(el('div', { class: 'card' }, el('p', {}, 'Firebase is not set up for this site yet. Fill in public/config.js (see README).')));
  }
  auth = getAuth(initializeApp(cfg));
  onAuthStateChanged(auth, async (user) => {
    if (!user || user.isAnonymous) return signedOutView();
    try {
      await call({ action: 'overview' });
    } catch (e) {
      // Not an admin, or the server isn't set up: sign out and say why.
      await signOut(auth);
      return signedOutView(e.message);
    }
    signedInView(user);
  });
}

main();
