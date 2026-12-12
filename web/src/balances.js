// Same balance maths as the app (app/lib/core/balances.dart), so the web
// page and the phones always show the same numbers. Amounts are paise.

// Same check as countsInBalances in the app: an expense counts only if what
// was paid and what is owed each add up to its total. The rules can't add up
// a map, so this stops a tampered expense from moving anyone's balance.
export function countsInBalances(e) {
  if (!e || e.deleted || !Number.isInteger(e.amountPaise) || e.amountPaise <= 0) return false;
  const adds = (parts) => {
    const v = Object.values(parts || {});
    return v.length > 0 && v.every((p) => Number.isInteger(p) && p >= 0)
      && v.reduce((a, b) => a + b, 0) === e.amountPaise;
  };
  return adds(e.paidBy) && adds(e.owedBy);
}

const countedPayment = (s) => s.status === 'confirmed' && Number.isInteger(s.amountPaise) && s.amountPaise > 0;

export function netBalances(memberIds, expenses, settlements) {
  const net = Object.fromEntries(memberIds.map((id) => [id, 0]));
  for (const e of expenses) {
    if (!countsInBalances(e)) continue;
    for (const [id, p] of Object.entries(e.paidBy || {})) net[id] = (net[id] || 0) + p;
    for (const [id, p] of Object.entries(e.owedBy || {})) net[id] = (net[id] || 0) - p;
  }
  for (const s of settlements) {
    if (!countedPayment(s)) continue;
    net[s.fromMember] = (net[s.fromMember] || 0) + s.amountPaise;
    net[s.toMember] = (net[s.toMember] || 0) - s.amountPaise;
  }
  return net;
}

export function simplifyDebts(net) {
  const creditors = [];
  const debtors = [];
  for (const [id, v] of Object.entries(net)) {
    if (v > 0) creditors.push([id, v]);
    if (v < 0) debtors.push([id, -v]);
  }
  const by = (a, b) => b[1] - a[1] || (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0);
  const out = [];
  while (creditors.length && debtors.length) {
    creditors.sort(by);
    debtors.sort(by);
    const c = creditors[0];
    const d = debtors[0];
    const amount = Math.min(c[1], d[1]);
    out.push({ from: d[0], to: c[0], amount });
    c[1] -= amount;
    d[1] -= amount;
    if (c[1] === 0) creditors.shift();
    if (d[1] === 0) debtors.shift();
  }
  return out;
}

export function proportional(amount, weights) {
  const entries = Object.entries(weights);
  const sum = entries.reduce((a, [, w]) => a + w, 0);
  if (sum === 0) return {};
  const out = {};
  const rem = {};
  let given = 0;
  for (const [k, w] of entries) {
    out[k] = Math.floor((amount * w) / sum);
    rem[k] = (amount * w) % sum;
    given += out[k];
  }
  let left = amount - given;
  for (const k of Object.keys(rem).sort((a, b) => rem[b] - rem[a])) {
    if (left === 0) break;
    out[k] += 1;
    left -= 1;
  }
  return out;
}

export function pairwiseDebts(expenses, settlements) {
  const owes = {};
  const add = (a, b, p) => {
    if (a === b || p === 0) return;
    owes[a] ??= {};
    owes[a][b] = (owes[a][b] || 0) + p;
  };
  for (const e of expenses) {
    if (!countsInBalances(e)) continue;
    for (const [who, share] of Object.entries(e.owedBy || {})) {
      for (const [payer, p] of Object.entries(proportional(share, e.paidBy || {}))) {
        add(who, payer, p);
      }
    }
  }
  for (const s of settlements) {
    if (countedPayment(s)) add(s.toMember, s.fromMember, s.amountPaise);
  }
  const people = [...new Set([...Object.keys(owes), ...Object.values(owes).flatMap(Object.keys)])].sort();
  const out = [];
  for (let i = 0; i < people.length; i++) {
    for (let j = i + 1; j < people.length; j++) {
      const a = people[i];
      const b = people[j];
      const diff = (owes[a]?.[b] || 0) - (owes[b]?.[a] || 0);
      if (diff > 0) out.push({ from: a, to: b, amount: diff });
      if (diff < 0) out.push({ from: b, to: a, amount: -diff });
    }
  }
  return out.sort((x, y) => y.amount - x.amount);
}

export function groupTransfers(group, memberIds, expenses, settlements) {
  return group.simplifyDebts === false
    ? pairwiseDebts(expenses, settlements)
    : simplifyDebts(netBalances(memberIds, expenses, settlements));
}

function indian(digits) {
  if (digits.length <= 3) return digits;
  const last3 = digits.slice(-3);
  let head = digits.slice(0, -3);
  const parts = [];
  while (head.length > 2) {
    parts.unshift(head.slice(-2));
    head = head.slice(0, -2);
  }
  if (head) parts.unshift(head);
  return `${parts.join(',')},${last3}`;
}

export function formatPaise(paise) {
  const neg = paise < 0;
  const abs = Math.abs(paise);
  const rest = abs % 100;
  const dec = rest === 0 ? '' : `.${String(rest).padStart(2, '0')}`;
  return `${neg ? '-' : ''}₹${indian(String(Math.floor(abs / 100)))}${dec}`;
}

export function plainAmount(paise) {
  const rest = paise % 100;
  const r = Math.floor(paise / 100);
  return rest === 0 ? String(r) : `${r}.${String(rest).padStart(2, '0')}`;
}

export const looksLikeUpiId = (s) => /^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9.\-]{1,63}$/.test(s.trim());

export function inviteCodeFromPath(path) {
  const m = /\/j\/([a-z0-9]{6,20})\/?$/i.exec(path || '');
  return m ? m[1].toLowerCase() : null;
}

/** The text inside a UPI QR code. Same format as the app's upiQrPayload. */
export function upiQrPayload({ upiId, name, amountPaise, note = 'SplitYaar' }) {
  const am = `${Math.floor(amountPaise / 100)}.${String(amountPaise % 100).padStart(2, '0')}`;
  const q = { pa: upiId.trim(), pn: name.trim(), am, cu: 'INR', tn: note };
  return 'upi://pay?' + Object.entries(q)
    .map(([k, v]) => `${k}=${encodeURIComponent(v).replace(/%40/g, '@')}`).join('&');
}
