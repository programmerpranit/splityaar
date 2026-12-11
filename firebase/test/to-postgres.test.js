import { test } from 'node:test';
import assert from 'node:assert/strict';
import { toPostgres, sqlValue } from '../scripts/to-postgres.js';

const dump = {
  format: 'splityaar-export',
  version: 1,
  groups: [{
    id: 'g1', name: "Raj's flat", type: 'flat', colorKey: 'teal', memberUids: ['u1', 'u2'],
    createdBy: 'u1', createdAt: 1, inviteCode: 'abc', simplifyDebts: true,
    members: [{ id: 'm1', name: 'Raj', uid: 'u1', upiId: 'raj@okicici', joinedAt: 1, left: false }],
    expenses: [{ id: 'e1', title: 'Rent', amountPaise: 3000000, date: 2, paidBy: { m1: 3000000 },
      owedBy: { m1: 1500000, m2: 1500000 }, splitMode: 'equal', createdBy: 'u1', createdAt: 2 }],
    settlements: [],
    activity: [{ id: 'a1', kind: 'reminder', byUid: 'u1', byName: 'Raj', at: 3, text: 'x', ref: 'm2', amountPaise: 500 }],
  }],
  invites: [{ id: 'abc', groupId: 'g1', groupName: "Raj's flat", invitedBy: 'Raj' }, { id: 'old', groupId: 'gone' }],
  devices: [{ uid: 'u1', token: 't1', lang: 'mr', platform: 'android' }],
};

test('quotes strings, json and nulls safely', () => {
  assert.equal(sqlValue("it's"), "'it''s'");
  assert.equal(sqlValue(null), 'null');
  assert.equal(sqlValue(true), 'true');
  assert.equal(sqlValue({ a: "b'c" }, 'json'), `'{"a":"b''c"}'::jsonb`);
  assert.throws(() => sqlValue(Number.NaN));
});

test('turns an export into one transaction of inserts', () => {
  const sql = toPostgres(dump);
  assert.match(sql, /^begin;/);
  assert.match(sql, /commit;\n$/);
  assert.match(sql, /insert into groups .* values \('g1', 'Raj''s flat', 'flat'/);
  assert.equal((sql.match(/insert into group_users/g) || []).length, 2);
  assert.match(sql, /insert into expenses .*'\{"m1":3000000\}'::jsonb.*'INR'/);
  assert.match(sql, /insert into activity .* 'm2', 500\)/);
  assert.match(sql, /insert into devices .*'mr', 'android'/);
  // An invite to a group that no longer exists is dropped.
  assert.equal((sql.match(/insert into invites/g) || []).length, 1);
});

test('refuses files that are not an export', () => {
  assert.throws(() => toPostgres({ groups: [] }), /not a SplitYaar export/);
});
