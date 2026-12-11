import { test } from 'node:test';
import assert from 'node:assert/strict';
import { planNotification, fill } from '../server/notify-core.js';

const NOW = 1_800_000_000_000;

function fakeStore(over = {}) {
  const slots = new Map();
  return {
    group: { name: 'Flat 4B', memberUids: ['asha', 'bala', 'chet'], simplifyDebts: true },
    members: [
      { id: 'mA', name: 'Asha', uid: 'asha' },
      { id: 'mB', name: 'Bala', uid: 'bala' },
      { id: 'mC', name: 'Chet', uid: 'chet' },
      { id: 'mG', name: 'Ghost', uid: null },
    ],
    expenses: [{ id: 'e1', title: 'Rent', amountPaise: 300000, paidBy: { mA: 300000 },
      owedBy: { mA: 100000, mB: 100000, mC: 100000 }, createdBy: 'asha', createdAt: NOW - 1000 }],
    settlements: [],
    devices: { bala: [{ token: 't-bala', lang: 'hi' }], chet: [{ token: 't-chet', lang: 'en' }] },
    calls: 0,
    async getGroup() { return this.group; },
    async getMembers() { return this.members; },
    async getExpenses() { return this.expenses; },
    async getSettlements() { return this.settlements; },
    async getExpense(g, id) { return this.expenses.find((e) => e.id === id) || null; },
    async getDevices(uids) { return uids.flatMap((u) => (this.devices[u] || []).map((d) => ({ uid: u, ...d }))); },
    async takeSlot(key, gap, now) {
      if (slots.has(key) && now - slots.get(key) < gap) return false;
      slots.set(key, now);
      return true;
    },
    async countCall() { this.calls += 1; return this.calls <= 3; },
    ...over,
  };
}

test('a reminder goes to the person who owes, in their language, with the real amount', async () => {
  const store = fakeStore();
  const { messages } = await planNotification({ uid: 'asha', body: { groupId: 'g1', type: 'reminder', toMember: 'mB' } }, store, NOW);
  assert.equal(messages.length, 1);
  assert.equal(messages[0].token, 't-bala');
  assert.equal(messages[0].title, 'Flat 4B');
  assert.equal(messages[0].body, 'Asha ने आपसे ₹1,000 चुकाने को कहा है।');
  // Second reminder the same day is refused.
  await assert.rejects(planNotification({ uid: 'asha', body: { groupId: 'g1', type: 'reminder', toMember: 'mB' } }, store, NOW + 1000), { status: 429 });
});

test('reminders only where money is owed to you, and only to members who joined', async () => {
  const store = fakeStore();
  await assert.rejects(planNotification({ uid: 'bala', body: { groupId: 'g1', type: 'reminder', toMember: 'mC' } }, store, NOW), { status: 409 });
  await assert.rejects(planNotification({ uid: 'asha', body: { groupId: 'g1', type: 'reminder', toMember: 'mG' } }, store, NOW), { status: 400 });
  await assert.rejects(planNotification({ uid: 'eve', body: { groupId: 'g1', type: 'reminder', toMember: 'mB' } }, store, NOW), { status: 403 });
});

test('a new expense tells everyone who shares it, once, and not the person who added it', async () => {
  const store = fakeStore();
  const body = { groupId: 'g1', type: 'expense', expenseId: 'e1' };
  const { messages } = await planNotification({ uid: 'asha', body }, store, NOW);
  assert.deepEqual(messages.map((m) => m.token).sort(), ['t-bala', 't-chet']);
  assert.equal(messages.find((m) => m.uid === 'chet').body, 'Asha added Rent: ₹3,000. Your share is ₹1,000.');
  assert.equal((await planNotification({ uid: 'asha', body }, store, NOW)).messages.length, 0);
  await assert.rejects(planNotification({ uid: 'bala', body }, fakeStore(), NOW), { status: 400 });
  await assert.rejects(planNotification({ uid: 'asha', body }, fakeStore(), NOW + 2 * 3600_000), { status: 409 });
});

test('callers are rate limited and bad input is refused', async () => {
  const store = fakeStore();
  for (let i = 0; i < 3; i++) await planNotification({ uid: 'asha', body: { groupId: 'g1', type: 'expense', expenseId: 'e1' } }, store, NOW);
  await assert.rejects(planNotification({ uid: 'asha', body: { groupId: 'g1', type: 'expense', expenseId: 'e1' } }, store, NOW), { status: 429 });
  await assert.rejects(planNotification({ uid: 'asha', body: { groupId: 'a/b', type: 'reminder' } }, fakeStore(), NOW), { status: 400 });
  await assert.rejects(planNotification({ uid: 'asha', body: { groupId: 'g1', type: 'spam' } }, fakeStore(), NOW), { status: 400 });
  assert.equal(fill('xx', 'reminder', { name: 'A', amt: '₹1' }), 'A asked you to settle ₹1.');
});
