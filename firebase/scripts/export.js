// Dumps all SplitYaar data from Firestore to one JSON file, for a backup or
// a move to another backend (see MIGRATION.md).
//
//   GOOGLE_APPLICATION_CREDENTIALS=path/to/service-account.json \
//     node scripts/export.js > splityaar-export.json
//
// The key is a Firebase service account (Project settings > Service
// accounts). Keep it and the export out of git: both are in .gitignore.
// Sign-in accounts are not in Firestore; export them with
//   npx firebase auth:export auth-users.json --format=json
import { initializeApp, applicationDefault } from 'firebase-admin/app';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const app = initializeApp({ credential: applicationDefault() });
const db = getFirestore(app);

// Firestore timestamps become epoch milliseconds, like the rest of the data.
const plain = (v) => {
  if (v instanceof Timestamp) return v.toMillis();
  if (Array.isArray(v)) return v.map(plain);
  if (v && typeof v === 'object') return Object.fromEntries(Object.entries(v).map(([k, x]) => [k, plain(x)]));
  return v;
};
const rows = (snap) => snap.docs.map((d) => ({ id: d.id, ...plain(d.data()) }));

const out = { format: 'splityaar-export', version: 1, exportedAt: Date.now(), groups: [], invites: [], devices: [] };

for (const g of (await db.collection('groups').get()).docs) {
  const sub = async (name) => rows(await g.ref.collection(name).get());
  out.groups.push({
    id: g.id,
    ...plain(g.data()),
    members: await sub('members'),
    expenses: await sub('expenses'),
    settlements: await sub('settlements'),
    activity: await sub('activity'),
  });
}
out.invites = rows(await db.collection('invites').get());
// users/{uid} has no fields of its own, only the devices under it.
for (const u of await db.collection('users').listDocuments()) {
  for (const d of rows(await u.collection('devices').get())) {
    out.devices.push({ uid: u.id, token: d.id, ...d, id: undefined });
  }
}

process.stdout.write(JSON.stringify(out, null, 2));
process.stderr.write(`Exported ${out.groups.length} groups, ${out.invites.length} invites, ${out.devices.length} devices.\n`);
