// Runs against the Firestore emulator: npm test (in this folder).
import { test, before, after, beforeEach } from 'node:test';
import { readFileSync } from 'node:fs';
import {
  initializeTestEnvironment, assertFails, assertSucceeds,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, writeBatch, collection, query,
  where, getDocs, arrayUnion, arrayRemove,
} from 'firebase/firestore';

let env;
const now = () => Date.now();
const db = (uid) => env.authenticatedContext(uid).firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-splityaar',
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
  });
});
after(() => env.cleanup());
beforeEach(() => env.clearFirestore());

// Same batch the app writes when Asha creates a group with Bala not joined yet.
async function createGroup(fs = db('asha')) {
  const b = writeBatch(fs);
  b.set(doc(fs, 'groups/g1'), {
    name: 'Flat 4B', type: 'flat', colorKey: 'teal', memberUids: ['asha'],
    createdBy: 'asha', createdAt: now(), inviteCode: 'code12345a', simplifyDebts: true,
  });
  b.set(doc(fs, 'invites/code12345a'), {
    groupId: 'g1', groupName: 'Flat 4B', invitedBy: 'Asha', createdBy: 'asha',
  });
  b.set(doc(fs, 'groups/g1/members/mAsha'), { name: 'Asha', uid: 'asha', upiId: 'asha@ok', joinedAt: now(), left: false });
  b.set(doc(fs, 'groups/g1/members/mBala'), { name: 'Bala', uid: null, upiId: null, joinedAt: now() + 1, left: false });
  b.set(doc(collection(fs, 'groups/g1/activity')), { kind: 'group_created', byUid: 'asha', byName: 'Asha', at: now(), text: 'created the group', ref: null });
  return b.commit();
}

const expense = (by, extra = {}) => ({
  title: 'Rent', amountPaise: 3000000, date: now(), paidBy: { mAsha: 3000000 },
  owedBy: { mAsha: 1500000, mBala: 1500000 }, splitMode: 'equal', splitInput: {},
  currency: 'INR', note: '', repeatMonthly: false, createdBy: by, createdAt: now(),
  deleted: false, ...extra,
});

async function joinAsBala() {
  const fs = db('bala');
  await updateDoc(doc(fs, 'groups/g1'), { memberUids: arrayUnion('bala'), lastJoinCode: 'code12345a' });
  await updateDoc(doc(fs, 'groups/g1/members/mBala'), { uid: 'bala', upiId: 'bala@ok' });
}

test('creating a group in one batch works', async () => {
  await assertSucceeds(createGroup());
});

test('cannot create a group that lists someone else', async () => {
  const fs = db('asha');
  const b = writeBatch(fs);
  b.set(doc(fs, 'groups/g2'), { name: 'X', memberUids: ['asha', 'eve'], createdBy: 'asha', inviteCode: 'c2c2c2c2c2' });
  b.set(doc(fs, 'invites/c2c2c2c2c2'), { groupId: 'g2', createdBy: 'asha' });
  await assertFails(b.commit());
});

test('strangers cannot read a group, its expenses or list invites', async () => {
  await createGroup();
  const eve = db('eve');
  await assertFails(getDoc(doc(eve, 'groups/g1')));
  await assertFails(getDocs(collection(eve, 'groups/g1/expenses')));
  await assertFails(getDocs(collection(eve, 'invites')));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'invites/code12345a')));
});

test('joining with the invite code, then claiming a spot', async () => {
  await createGroup();
  await assertSucceeds(getDoc(doc(db('bala'), 'invites/code12345a')));
  await assertSucceeds(joinAsBala());
  await assertSucceeds(getDoc(doc(db('bala'), 'groups/g1')));
});

test('joining needs a live code for this group', async () => {
  await createGroup();
  const eve = db('eve');
  await assertFails(updateDoc(doc(eve, 'groups/g1'), { memberUids: arrayUnion('eve'), lastJoinCode: 'wrongcode1' }));
  // Can't add a friend along with yourself.
  await assertFails(updateDoc(doc(eve, 'groups/g1'), { memberUids: arrayUnion('eve', 'mallory'), lastJoinCode: 'code12345a' }));
  // Can't rename the group while joining.
  await assertFails(updateDoc(doc(eve, 'groups/g1'), { memberUids: arrayUnion('eve'), lastJoinCode: 'code12345a', name: 'pwned' }));
});

test('a new invite link retires the old one', async () => {
  await createGroup();
  const fs = db('asha');
  const b = writeBatch(fs);
  b.set(doc(fs, 'invites/newcode123'), { groupId: 'g1', groupName: 'Flat 4B', invitedBy: 'Asha', createdBy: 'asha' });
  b.update(doc(fs, 'groups/g1'), { inviteCode: 'newcode123' });
  b.delete(doc(fs, 'invites/code12345a'));
  await assertSucceeds(b.commit());
  await assertFails(updateDoc(doc(db('eve'), 'groups/g1'), { memberUids: arrayUnion('eve'), lastJoinCode: 'code12345a' }));
});

test('members add, edit and soft-delete expenses; nobody hard-deletes', async () => {
  await createGroup();
  await joinAsBala();
  const asha = db('asha');
  const bala = db('bala');
  await assertSucceeds(setDoc(doc(asha, 'groups/g1/expenses/e1'), expense('asha')));
  await assertSucceeds(updateDoc(doc(bala, 'groups/g1/expenses/e1'), { deleted: true, updatedBy: 'bala', updatedAt: now() }));
  await assertFails(updateDoc(doc(bala, 'groups/g1/expenses/e1'), { createdBy: 'bala', updatedBy: 'bala' }));
  await assertFails(deleteDoc(doc(asha, 'groups/g1/expenses/e1')));
  await assertFails(setDoc(doc(bala, 'groups/g1/expenses/e2'), expense('asha')));
  await assertFails(setDoc(doc(db('eve'), 'groups/g1/expenses/e3'), expense('eve')));
});

test('only the payee confirms a payment', async () => {
  await createGroup();
  await joinAsBala();
  const bala = db('bala');
  const asha = db('asha');
  const claim = { fromMember: 'mBala', toMember: 'mAsha', amountPaise: 1500000, method: 'upi', status: 'claimed', claimedBy: 'bala', createdAt: now(), resolvedBy: null, resolvedAt: null };
  await assertSucceeds(setDoc(doc(bala, 'groups/g1/settlements/s1'), claim));
  // Bala can't mark his own payment as confirmed.
  await assertFails(updateDoc(doc(bala, 'groups/g1/settlements/s1'), { status: 'confirmed', resolvedBy: 'bala', resolvedAt: now() }));
  // Asha can't claim a payment "from Bala" to herself.
  await assertFails(setDoc(doc(asha, 'groups/g1/settlements/s2'), { ...claim, claimedBy: 'asha' }));
  // Created already confirmed: refused.
  await assertFails(setDoc(doc(bala, 'groups/g1/settlements/s3'), { ...claim, status: 'confirmed' }));
  await assertSucceeds(updateDoc(doc(asha, 'groups/g1/settlements/s1'), { status: 'confirmed', resolvedBy: 'asha', resolvedAt: now() }));
  // Once resolved, it stays resolved.
  await assertFails(updateDoc(doc(bala, 'groups/g1/settlements/s1'), { status: 'cancelled', resolvedBy: 'bala', resolvedAt: now() }));
});

test('the payer can take back a claim', async () => {
  await createGroup();
  await joinAsBala();
  const bala = db('bala');
  await setDoc(doc(bala, 'groups/g1/settlements/s1'), { fromMember: 'mBala', toMember: 'mAsha', amountPaise: 100, method: 'cash', status: 'claimed', claimedBy: 'bala', createdAt: now(), resolvedBy: null, resolvedAt: null });
  await assertSucceeds(updateDoc(doc(bala, 'groups/g1/settlements/s1'), { status: 'cancelled', resolvedBy: 'bala', resolvedAt: now() }));
});

test('people can only edit their own member row, and leave only themselves', async () => {
  await createGroup();
  await joinAsBala();
  const bala = db('bala');
  await assertSucceeds(updateDoc(doc(bala, 'groups/g1/members/mBala'), { upiId: 'new@ok' }));
  await assertFails(updateDoc(doc(bala, 'groups/g1/members/mAsha'), { upiId: 'bala@ok' }));
  await assertFails(updateDoc(doc(bala, 'groups/g1'), { memberUids: arrayRemove('asha') }));
  await assertSucceeds(updateDoc(doc(bala, 'groups/g1/members/mBala'), { left: true }));
  await assertSucceeds(updateDoc(doc(bala, 'groups/g1'), { memberUids: arrayRemove('bala') }));
  await assertFails(getDoc(doc(bala, 'groups/g1')));
});

test('home screen query only returns your groups', async () => {
  await createGroup();
  await assertSucceeds(getDocs(query(collection(db('asha'), 'groups'), where('memberUids', 'array-contains', 'asha'))));
  await assertFails(getDocs(collection(db('asha'), 'groups')));
});

test('activity is append-only and signed by the writer', async () => {
  await createGroup();
  const asha = db('asha');
  await assertFails(setDoc(doc(asha, 'groups/g1/activity/a1'), { kind: 'x', byUid: 'bala', byName: 'Bala', at: now(), text: 'fake' }));
  await assertSucceeds(setDoc(doc(asha, 'groups/g1/activity/a2'), { kind: 'group_edited', byUid: 'asha', byName: 'Asha', at: now(), text: 'ok' }));
  await assertFails(setDoc(doc(asha, 'groups/g1/activity/a3'), { kind: 'made_up', byUid: 'asha', byName: 'Asha', at: now(), text: 'ok' }));
  await assertFails(setDoc(doc(asha, 'groups/g1/activity/a4'), { kind: 'group_edited', byUid: 'asha', byName: 'Asha', at: now(), text: 'x'.repeat(301) }));
  await assertFails(updateDoc(doc(asha, 'groups/g1/activity/a2'), { text: 'edited' }));
});

test('a member can nudge someone who owes them', async () => {
  await createGroup();
  await joinAsBala();
  await assertSucceeds(setDoc(doc(db('asha'), 'groups/g1/activity/r1'), {
    kind: 'reminder', byUid: 'asha', byName: 'Asha', at: now(),
    text: 'asked Bala to settle ₹500', ref: 'mBala', amountPaise: 50000,
  }));
  await assertSucceeds(getDoc(doc(db('bala'), 'groups/g1/activity/r1')));
});

test('deleting an account: rename your own row and entries, then leave', async () => {
  await createGroup();
  await joinAsBala();
  const bala = db('bala');
  await setDoc(doc(bala, 'groups/g1/activity/b1'), { kind: 'member_joined', byUid: 'bala', byName: 'Bala', at: now(), text: 'joined' });
  // Bala can't rename Asha's entries, or change more than the name on Bala's own.
  const ashas = await getDocs(query(collection(bala, 'groups/g1/activity'), where('byUid', '==', 'asha')));
  await assertFails(updateDoc(ashas.docs[0].ref, { byName: 'Deleted user' }));
  await assertFails(updateDoc(doc(bala, 'groups/g1/activity/b1'), { byName: 'Deleted user', text: 'x' }));
  // What the app does when Bala deletes his account.
  const b = writeBatch(bala);
  b.update(doc(bala, 'groups/g1/members/mBala'), { name: 'Deleted user', upiId: null, left: true });
  b.update(doc(bala, 'groups/g1/activity/b1'), { byName: 'Deleted user' });
  await assertSucceeds(b.commit());
  await assertSucceeds(updateDoc(doc(bala, 'groups/g1'), { memberUids: arrayRemove('bala') }));
  await assertFails(getDoc(doc(bala, 'groups/g1')));
});

test('push devices: only you can register or read your own phones', async () => {
  const asha = db('asha');
  await assertSucceeds(setDoc(doc(asha, 'users/asha/devices/tok1'), { lang: 'en', platform: 'android', updatedAt: now() }));
  await assertFails(setDoc(doc(asha, 'users/bala/devices/tok2'), { lang: 'en', platform: 'android', updatedAt: now() }));
  await assertFails(getDoc(doc(db('bala'), 'users/asha/devices/tok1')));
  await assertFails(setDoc(doc(asha, 'users/asha/devices/tok3'), { lang: 'en', extra: 1 }));
  await assertFails(getDoc(doc(asha, 'pushLimits/caller_asha')));
  await assertSucceeds(deleteDoc(doc(asha, 'users/asha/devices/tok1')));
});

test('UPI IDs must look like UPI IDs', async () => {
  await createGroup();
  const asha = db('asha');
  await assertFails(updateDoc(doc(asha, 'groups/g1/members/mAsha'), { upiId: 'https://evil.example/pay' }));
  await assertFails(updateDoc(doc(asha, 'groups/g1/members/mBala'), { upiId: 'not a upi id' }));
  await assertSucceeds(updateDoc(doc(asha, 'groups/g1/members/mAsha'), { upiId: 'asha.k@okhdfcbank' }));
  await assertSucceeds(updateDoc(doc(asha, 'groups/g1/members/mAsha'), { upiId: null }));
});

test('expenses and payments stay in shape', async () => {
  await createGroup();
  const asha = db('asha');
  await assertFails(setDoc(doc(asha, 'groups/g1/expenses/e1'), expense('asha', { title: 'x'.repeat(81) })));
  await assertFails(setDoc(doc(asha, 'groups/g1/expenses/e2'), expense('asha', { splitMode: 'magic' })));
  await assertFails(setDoc(doc(asha, 'groups/g1/expenses/e3'), expense('asha', { owedBy: {} })));
  await assertFails(setDoc(doc(asha, 'groups/g1/expenses/e4'), expense('asha', { note: 'x'.repeat(501) })));
  await assertSucceeds(setDoc(doc(asha, 'groups/g1/expenses/e5'), expense('asha')));
  await assertFails(updateDoc(doc(asha, 'groups/g1/expenses/e5'), { amountPaise: 1e12, updatedBy: 'asha' }));
  await assertFails(setDoc(doc(asha, 'groups/g1/settlements/s1'), {
    fromMember: 'mAsha', toMember: 'mBala', amountPaise: 100, method: 'crypto',
    status: 'claimed', claimedBy: 'asha', createdAt: now(), resolvedBy: null, resolvedAt: null,
  }));
});

test('members can report; nobody reads reports from the app', async () => {
  await createGroup();
  const report = (by, extra = {}) => ({
    byUid: by, groupId: 'g1', expenseId: 'e1', reason: 'offensive', note: 'rude title',
    at: now(), status: 'open', ...extra,
  });
  const asha = db('asha');
  await assertSucceeds(setDoc(doc(asha, 'reports/r1'), report('asha')));
  await assertFails(getDoc(doc(asha, 'reports/r1')));
  await assertFails(updateDoc(doc(asha, 'reports/r1'), { status: 'closed' }));
  await assertFails(setDoc(doc(db('eve'), 'reports/r2'), report('eve')));
  await assertFails(setDoc(doc(asha, 'reports/r3'), report('bala')));
  await assertFails(setDoc(doc(asha, 'reports/r4'), report('asha', { reason: 'meh' })));
  await assertFails(setDoc(doc(asha, 'reports/r5'), report('asha', { note: 'x'.repeat(501) })));
});
