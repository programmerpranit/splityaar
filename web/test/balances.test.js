import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  netBalances, countsInBalances, simplifyDebts, pairwiseDebts, formatPaise, plainAmount,
  inviteCodeFromPath, looksLikeUpiId, upiQrPayload,
} from '../src/balances.js';

const exp = (paidBy, owedBy, deleted = false) => ({
  paidBy, owedBy, deleted, amountPaise: Object.values(paidBy).reduce((a, b) => a + b, 0),
});

test('net balances skip deleted and unconfirmed', () => {
  const net = netBalances(['a', 'b', 'c'], [
    exp({ a: 30000 }, { a: 10000, b: 10000, c: 10000 }),
    exp({ b: 99900 }, { a: 99900 }, true),
  ], [
    { fromMember: 'b', toMember: 'a', amountPaise: 10000, status: 'confirmed' },
    { fromMember: 'c', toMember: 'a', amountPaise: 10000, status: 'claimed' },
  ]);
  assert.deepEqual(net, { a: 10000, b: 0, c: -10000 });
});

test('chain simplifies to one payment, same as the app', () => {
  const net = netBalances(['a', 'b', 'c'], [
    exp({ a: 10000 }, { b: 10000 }),
    exp({ b: 10000 }, { c: 10000 }),
  ], []);
  assert.deepEqual(simplifyDebts(net), [{ from: 'c', to: 'a', amount: 10000 }]);
});

test('pairwise with two payers', () => {
  const t = pairwiseDebts([exp({ a: 6000, b: 3000 }, { a: 3000, b: 3000, c: 3000 })], []);
  assert.deepEqual(new Set(t.map((x) => `${x.from}>${x.to}:${x.amount}`)),
    new Set(['c>a:2000', 'c>b:1000', 'b>a:1000']));
});

test('formatting matches the app', () => {
  assert.equal(formatPaise(4115000), '₹41,150');
  assert.equal(formatPaise(1234567800), '₹1,23,45,678');
  assert.equal(formatPaise(218050), '₹2,180.50');
  assert.equal(plainAmount(218005), '2180.05');
});

test('invite path and UPI ID checks', () => {
  assert.equal(inviteCodeFromPath('/j/abc234xyz9'), 'abc234xyz9');
  assert.equal(inviteCodeFromPath('/j/abc234xyz9/'), 'abc234xyz9');
  assert.equal(inviteCodeFromPath('/about'), null);
  assert.ok(looksLikeUpiId('pranit@okaxis'));
  assert.ok(!looksLikeUpiId('not an id'));
});

test('UPI QR text matches the app', () => {
  assert.equal(upiQrPayload({ upiId: ' rahul@okaxis ', name: 'Rahul S', amountPaise: 218050 }),
    'upi://pay?pa=rahul@okaxis&pn=Rahul%20S&am=2180.50&cu=INR&tn=SplitYaar');
});

test('expenses that do not add up are ignored', () => {
  const ok = exp({ a: 300 }, { a: 100, b: 100, c: 100 });
  const short = exp({ a: 300 }, { b: 100 });
  const negative = exp({ a: 300 }, { b: 400, c: -100 });
  const text = { ...ok, amountPaise: '300' };
  assert.equal(countsInBalances(ok), true);
  assert.equal(countsInBalances(short), false);
  assert.equal(countsInBalances(negative), false);
  assert.equal(countsInBalances(text), false);
  const net = netBalances(['a', 'b', 'c'], [ok, short, negative, text],
    [{ fromMember: 'b', toMember: 'a', amountPaise: -500, status: 'confirmed' }]);
  assert.deepEqual(net, { a: 200, b: -100, c: -100 });
  assert.deepEqual(pairwiseDebts([short, negative], []), []);
});
