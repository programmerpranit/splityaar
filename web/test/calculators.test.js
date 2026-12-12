import { test } from 'node:test';
import assert from 'node:assert/strict';
import { tripSettle, rentSplit, toPaise } from '../src/calculators.js';

test('toPaise reads rupees typed with commas and symbols', () => {
  assert.equal(toPaise('₹1,250.50'), 125050);
  assert.equal(toPaise(''), 0);
  assert.equal(toPaise('-5'), 0);
});

test('trip: shares add up and fewest payments settle it', () => {
  const r = tripSettle([{ name: 'Aditi', paid: '9000' }, { name: 'Rohan', paid: '3000' }, { name: 'Sneha', paid: '0' }]);
  assert.equal(r.total, 1200000);
  assert.equal(r.people.reduce((a, p) => a + p.share, 0), r.total);
  assert.equal(r.transfers.length, 2);
  const paidBack = {};
  for (const t of r.transfers) paidBack[t.to] = (paidBack[t.to] || 0) + t.amount;
  assert.equal(paidBack.Aditi, 500000);
});

test('trip: odd paise go to someone, never lost', () => {
  const r = tripSettle([{ name: 'A', paid: '100' }, { name: 'B', paid: '' }, { name: 'C', paid: '' }]);
  assert.equal(r.people.reduce((a, p) => a + p.share, 0), 10000);
});

test('trip: needs two people and some spending', () => {
  assert.deepEqual(tripSettle([{ name: 'Solo', paid: '500' }]).transfers, []);
});

test('rent: bigger room with AC and bath pays more, total exact', () => {
  const r = rentSplit('30000', [
    { name: 'Master', size: 150, ac: true, bath: true },
    { name: 'Second', size: 120 },
    { name: 'Third', size: 100 },
  ]);
  assert.equal(r.rooms.reduce((a, x) => a + x.share, 0), 3000000);
  assert.ok(r.rooms[0].share > r.rooms[1].share && r.rooms[1].share > r.rooms[2].share);
});

test('rent: equal rooms split equally', () => {
  const r = rentSplit('20000', [{ size: 100 }, { size: 100 }]);
  assert.deepEqual(r.rooms.map((x) => x.share), [1000000, 1000000]);
});

test('rent: whole-rupee rent gives whole-rupee shares', () => {
  const r = rentSplit('30000', [{ size: 160, ac: true, bath: true }, { size: 120, ac: true }, { size: 90 }]);
  assert.ok(r.rooms.every((x) => x.share % 100 === 0));
  assert.equal(r.rooms.reduce((a, x) => a + x.share, 0), 3000000);
});
