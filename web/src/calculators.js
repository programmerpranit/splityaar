// Maths for the free calculators on the website. Amounts are paise, so the
// shares always add back to the total, same as the app.
import { proportional, simplifyDebts } from './balances.js';

export const toPaise = (rupees) => {
  const n = Number(String(rupees ?? '').replace(/[,₹\s]/g, ''));
  return Number.isFinite(n) && n > 0 ? Math.round(n * 100) : 0;
};

// Everyone shares the total equally. Returns each person's share and net,
// and the fewest payments that settle the trip.
export function tripSettle(people) {
  const list = people
    .map((p, i) => ({ id: String(i), name: (p.name || '').trim() || `Person ${i + 1}`, paid: toPaise(p.paid) }))
    .filter((p, i) => p.paid > 0 || (people[i].name || '').trim());
  const total = list.reduce((a, p) => a + p.paid, 0);
  if (list.length < 2 || total === 0) return { total, people: [], transfers: [] };
  const shares = proportional(total, Object.fromEntries(list.map((p) => [p.id, 1])));
  const net = Object.fromEntries(list.map((p) => [p.id, p.paid - shares[p.id]]));
  const byId = Object.fromEntries(list.map((p) => [p.id, p.name]));
  return {
    total,
    people: list.map((p) => ({ name: p.name, paid: p.paid, share: shares[p.id], net: net[p.id] })),
    transfers: simplifyDebts(net).map((t) => ({ from: byId[t.from], to: byId[t.to], amount: t.amount })),
  };
}

// Rent split by room size, with extras for an AC and an attached bathroom.
// Extras are percentages added to a room's weight; the flat agrees on them.
export function rentSplit(totalRupees, rooms, { acPct = 15, bathPct = 10 } = {}) {
  const total = toPaise(totalRupees);
  const list = rooms
    .map((r, i) => ({ ...r, id: String(i), name: (r.name || '').trim() || `Room ${i + 1}`, size: Number(r.size) || 0 }))
    .filter((r) => r.size > 0);
  if (!total || list.length === 0) return { total, rooms: [] };
  const weights = {};
  for (const r of list) {
    const extra = (r.ac ? acPct : 0) + (r.bath ? bathPct : 0);
    // Whole numbers keep proportional() exact: size x (100 + extra %).
    weights[r.id] = Math.round(r.size * (100 + extra));
  }
  // Whole-rupee rent splits into whole rupees; odd paise only if the rent has them.
  const unit = total % 100 === 0 ? 100 : 1;
  const parts = proportional(total / unit, weights);
  const shares = Object.fromEntries(Object.entries(parts).map(([k, v]) => [k, v * unit]));
  return { total, rooms: list.map((r) => ({ name: r.name, share: shares[r.id] })) };
}
