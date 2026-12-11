import { test } from 'node:test';
import assert from 'node:assert/strict';
import { runAdmin, adminUids, DELETED_NAME } from '../server/admin-core.js';

function fakeStore() {
  const calls = [];
  const users = { u1: { uid: 'u1', email: 'a@x.in' }, admin: { uid: 'admin' } };
  return {
    calls,
    overview: async () => ({ users: 2 }),
    findUser: async (q) => users[q] || Object.values(users).find((u) => u.email === q) || null,
    groupsOf: async (uid) => (uid === 'u1' ? [{ id: 'g1' }, { id: 'g2' }] : []),
    findGroup: async (q) => (q === 'g1' ? { id: 'g1' } : null),
    exportUser: async () => ({ groups: [] }),
    setDisabled: async (...a) => calls.push(['setDisabled', ...a]),
    forgetInGroup: async (...a) => calls.push(['forget', ...a]),
    removeAllDevices: async (...a) => calls.push(['devices', ...a]),
    deleteAuthUser: async (...a) => calls.push(['auth', ...a]),
    logAdmin: async (e) => calls.push(['log', e.action, e.target]),
  };
}
const admins = adminUids({ ADMIN_UIDS: ' admin , ' });
const run = (uid, body, store = fakeStore()) => runAdmin({ uid, body, admins, store, now: 1 });

test('only listed uids get in, and an empty list means closed', async () => {
  await assert.rejects(run('u1', { action: 'overview' }), { status: 403 });
  await assert.rejects(run(null, { action: 'overview' }), { status: 403 });
  await assert.rejects(runAdmin({ uid: 'admin', body: { action: 'overview' }, admins: new Set(), store: fakeStore() }), { status: 503 });
  assert.deepEqual(await run('admin', { action: 'overview' }), { users: 2 });
  await assert.rejects(run('admin', { action: 'dropEverything' }), { status: 400 });
});

test('lookups find users by uid or email, and groups', async () => {
  const r = await run('admin', { action: 'findUser', query: 'a@x.in' });
  assert.equal(r.user.uid, 'u1');
  assert.equal(r.groups.length, 2);
  await assert.rejects(run('admin', { action: 'findUser', query: 'nobody' }), { status: 404 });
  await assert.rejects(run('admin', { action: 'findUser', query: 'x'.repeat(201) }), { status: 400 });
  assert.equal((await run('admin', { action: 'findGroup', query: 'g1' })).group.id, 'g1');
});

test('deleting needs the uid typed again, and never deletes an admin', async () => {
  await assert.rejects(run('admin', { action: 'deleteUser', uid: 'u1', confirm: 'u2' }), { status: 400 });
  await assert.rejects(run('admin', { action: 'deleteUser', uid: 'admin', confirm: 'admin' }), { status: 400 });
  const store = fakeStore();
  const r = await run('admin', { action: 'deleteUser', uid: 'u1', confirm: 'u1' }, store);
  assert.deepEqual(r, { ok: true, groups: 2 });
  assert.deepEqual(store.calls.map((c) => c[0]), ['forget', 'forget', 'devices', 'auth', 'log']);
  assert.equal(store.calls[0][3], DELETED_NAME);
});

test('turning sign-in off is logged and not allowed on yourself', async () => {
  await assert.rejects(run('admin', { action: 'setDisabled', uid: 'admin', disabled: true }), { status: 400 });
  const store = fakeStore();
  await run('admin', { action: 'setDisabled', uid: 'u1', disabled: true }, store);
  assert.deepEqual(store.calls, [['setDisabled', 'u1', true], ['log', 'setDisabled', 'u1']]);
});
