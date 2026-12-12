// The free calculators on the website (/trip-expense-calculator and
// /rent-split-calculator). Everything runs in the browser; nothing is sent.
import { formatPaise } from './balances.js';
import { tripSettle, rentSplit } from './calculators.js';

function el(tag, attrs = {}, ...kids) {
  const n = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) {
    if (k.startsWith('on')) n.addEventListener(k.slice(2), v);
    else if (k === 'class') n.className = v;
    else if (v === true) n.setAttribute(k, '');
    else if (v !== false && v != null) n.setAttribute(k, v);
  }
  for (const c of kids.flat()) if (c != null) n.append(c.nodeType ? c : String(c));
  return n;
}

const field = (label, input) => el('label', { class: 'field' }, el('span', { class: 'label' }, label), input);

function shareLink(text) {
  return el('a', {
    class: 'btn ghost', href: `https://wa.me/?text=${encodeURIComponent(text)}`,
    target: '_blank', rel: 'noopener',
  }, 'Share on WhatsApp');
}

function tripTool(root) {
  const rows = el('div', { class: 'list' });
  const out = el('div', { 'aria-live': 'polite' });
  const addRow = (name = '', paid = '') => {
    const n = el('input', { value: name, placeholder: 'Name', autocomplete: 'off', oninput: update });
    const p = el('input', { value: paid, placeholder: 'Paid ₹', inputmode: 'decimal', oninput: update });
    const x = el('button', { class: 'link', type: 'button', 'aria-label': 'Remove person', onclick: () => { row.remove(); update(); } }, '×');
    const row = el('div', { class: 'toolrow' }, n, p, x);
    rows.append(row);
  };
  function update() {
    const people = [...rows.children].map((r) => {
      const [n, p] = r.querySelectorAll('input');
      return { name: n.value, paid: p.value };
    });
    const r = tripSettle(people);
    if (!r.people.length) {
      out.replaceChildren(el('p', { class: 'muted' }, 'Add at least two people and what each one paid.'));
      return;
    }
    const each = r.people[0].share;
    const lines = r.transfers.map((t) => `${t.from} pays ${t.to} ${formatPaise(t.amount)}`);
    out.replaceChildren(
      el('div', { class: 'card balance' },
        el('p', { class: 'label' }, 'Total spent'),
        el('p', { class: 'big' }, formatPaise(r.total)),
        el('p', { class: 'muted' }, `About ${formatPaise(each)} each, ${r.people.length} people`)),
      el('h3', {}, r.transfers.length ? `${r.transfers.length} payment${r.transfers.length > 1 ? 's' : ''} settle it` : 'Everyone is square'),
      el('div', { class: 'list' }, ...lines.map((l) => el('div', { class: 'row' }, l))),
      r.transfers.length ? shareLink(`Trip settle-up (worked out on SplitYaar)\nTotal ${formatPaise(r.total)}\n${lines.join('\n')}\nhttps://splityaar.pranitpatil.com/trip-expense-calculator`) : null,
    );
  }
  addRow('Aditi', '9000'); addRow('Rohan', '3000'); addRow('Sneha', '');
  root.replaceChildren(rows,
    el('button', { class: 'btn small ghost', type: 'button', onclick: () => { addRow(); update(); } }, '+ Add person'),
    out);
  update();
}

function rentTool(root) {
  const total = el('input', { value: '30000', inputmode: 'decimal', oninput: update });
  const acPct = el('input', { value: '15', inputmode: 'numeric', oninput: update });
  const bathPct = el('input', { value: '10', inputmode: 'numeric', oninput: update });
  const rows = el('div', { class: 'list' });
  const out = el('div', { 'aria-live': 'polite' });
  const addRow = (name = '', size = '', ac = false, bath = false) => {
    const row = el('div', { class: 'toolrow rent' },
      el('input', { value: name, placeholder: 'Room or person', autocomplete: 'off', oninput: update }),
      el('input', { value: size, placeholder: 'Sq ft', inputmode: 'decimal', oninput: update }),
      el('label', { class: 'check' }, el('input', { type: 'checkbox', checked: ac, onchange: update }), 'AC'),
      el('label', { class: 'check' }, el('input', { type: 'checkbox', checked: bath, onchange: update }), 'Bath'),
      el('button', { class: 'link', type: 'button', 'aria-label': 'Remove room', onclick: () => { row.remove(); update(); } }, '×'));
    rows.append(row);
  };
  function update() {
    const rooms = [...rows.children].map((r) => {
      const [n, s, a, b] = r.querySelectorAll('input');
      return { name: n.value, size: s.value, ac: a.checked, bath: b.checked };
    });
    const r = rentSplit(total.value, rooms, { acPct: Number(acPct.value) || 0, bathPct: Number(bathPct.value) || 0 });
    if (!r.rooms.length) {
      out.replaceChildren(el('p', { class: 'muted' }, 'Enter the rent and the size of at least one room.'));
      return;
    }
    const lines = r.rooms.map((x) => `${x.name}: ${formatPaise(x.share)}`);
    out.replaceChildren(
      el('h3', {}, 'Each room pays'),
      el('div', { class: 'list' }, ...lines.map((l) => el('div', { class: 'row' }, l))),
      shareLink(`Rent split (worked out on SplitYaar)\nTotal ${formatPaise(r.total)}\n${lines.join('\n')}\nhttps://splityaar.pranitpatil.com/rent-split-calculator`),
    );
  }
  addRow('Master bedroom', '160', true, true); addRow('Second bedroom', '120', true); addRow('Small room', '90');
  root.replaceChildren(
    field('Monthly rent (₹)', total),
    el('div', { class: 'toolrow two' }, field('AC adds (%)', acPct), field('Attached bath adds (%)', bathPct)),
    el('p', { class: 'label' }, 'Rooms'),
    rows,
    el('button', { class: 'btn small ghost', type: 'button', onclick: () => { addRow(); update(); } }, '+ Add room'),
    out);
  update();
}

const trip = document.getElementById('trip-tool');
if (trip) tripTool(trip);
const rent = document.getElementById('rent-tool');
if (rent) rentTool(rent);
