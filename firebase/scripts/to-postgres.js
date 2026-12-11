// Turns an export from scripts/export.js into Postgres SQL: the schema in
// MIGRATION.md plus INSERTs. Pure, no Firebase needed.
//
//   node scripts/to-postgres.js splityaar-export.json > splityaar.sql
//   psql "$DATABASE_URL" -f splityaar.sql
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export const SCHEMA = `
create table if not exists groups (
  id text primary key,
  name text not null,
  type text not null default 'other',
  color_key text not null default 'teal',
  created_by text not null,
  created_at bigint not null,
  invite_code text,
  simplify_debts boolean not null default true
);
create table if not exists group_users (
  group_id text not null references groups(id) on delete cascade,
  uid text not null,
  primary key (group_id, uid)
);
create table if not exists members (
  group_id text not null references groups(id) on delete cascade,
  id text not null,
  name text not null,
  uid text,
  upi_id text,
  joined_at bigint,
  "left" boolean not null default false,
  primary key (group_id, id)
);
create table if not exists expenses (
  group_id text not null references groups(id) on delete cascade,
  id text not null,
  title text not null,
  amount_paise bigint not null,
  date bigint not null,
  paid_by jsonb not null,
  owed_by jsonb not null,
  split_mode text not null,
  split_input jsonb not null default '{}',
  currency text not null default 'INR',
  original_amount bigint,
  rate double precision,
  note text not null default '',
  repeat_monthly boolean not null default false,
  recurring_of text,
  created_by text not null,
  created_at bigint not null,
  updated_by text,
  updated_at bigint,
  deleted boolean not null default false,
  primary key (group_id, id)
);
create table if not exists settlements (
  group_id text not null references groups(id) on delete cascade,
  id text not null,
  from_member text not null,
  to_member text not null,
  amount_paise bigint not null,
  method text not null,
  status text not null,
  claimed_by text not null,
  created_at bigint not null,
  resolved_by text,
  resolved_at bigint,
  primary key (group_id, id)
);
create table if not exists activity (
  group_id text not null references groups(id) on delete cascade,
  id text not null,
  kind text not null,
  by_uid text not null,
  by_name text not null,
  at bigint not null,
  text text not null,
  ref text,
  amount_paise bigint,
  primary key (group_id, id)
);
create table if not exists invites (
  code text primary key,
  group_id text not null references groups(id) on delete cascade,
  group_name text not null,
  invited_by text,
  created_by text
);
create table if not exists devices (
  uid text not null,
  token text not null,
  lang text not null default 'en',
  platform text,
  updated_at bigint,
  primary key (uid, token)
);
`.trim();

// [column, field in the export, kind]
const TABLES = {
  groups: [['id', 'id'], ['name', 'name'], ['type', 'type'], ['color_key', 'colorKey'],
    ['created_by', 'createdBy'], ['created_at', 'createdAt'], ['invite_code', 'inviteCode'],
    ['simplify_debts', 'simplifyDebts']],
  members: [['group_id', 'groupId'], ['id', 'id'], ['name', 'name'], ['uid', 'uid'],
    ['upi_id', 'upiId'], ['joined_at', 'joinedAt'], ['"left"', 'left']],
  expenses: [['group_id', 'groupId'], ['id', 'id'], ['title', 'title'], ['amount_paise', 'amountPaise'],
    ['date', 'date'], ['paid_by', 'paidBy', 'json'], ['owed_by', 'owedBy', 'json'],
    ['split_mode', 'splitMode'], ['split_input', 'splitInput', 'json'], ['currency', 'currency'],
    ['original_amount', 'originalAmount'], ['rate', 'rate'], ['note', 'note'],
    ['repeat_monthly', 'repeatMonthly'], ['recurring_of', 'recurringOf'], ['created_by', 'createdBy'],
    ['created_at', 'createdAt'], ['updated_by', 'updatedBy'], ['updated_at', 'updatedAt'],
    ['deleted', 'deleted']],
  settlements: [['group_id', 'groupId'], ['id', 'id'], ['from_member', 'fromMember'],
    ['to_member', 'toMember'], ['amount_paise', 'amountPaise'], ['method', 'method'],
    ['status', 'status'], ['claimed_by', 'claimedBy'], ['created_at', 'createdAt'],
    ['resolved_by', 'resolvedBy'], ['resolved_at', 'resolvedAt']],
  activity: [['group_id', 'groupId'], ['id', 'id'], ['kind', 'kind'], ['by_uid', 'byUid'],
    ['by_name', 'byName'], ['at', 'at'], ['text', 'text'], ['ref', 'ref'],
    ['amount_paise', 'amountPaise']],
  invites: [['code', 'id'], ['group_id', 'groupId'], ['group_name', 'groupName'],
    ['invited_by', 'invitedBy'], ['created_by', 'createdBy']],
  devices: [['uid', 'uid'], ['token', 'token'], ['lang', 'lang'], ['platform', 'platform'],
    ['updated_at', 'updatedAt']],
};

const DEFAULTS = {
  groups: { type: 'other', colorKey: 'teal', simplifyDebts: true },
  members: { left: false },
  expenses: { splitInput: {}, currency: 'INR', note: '', repeatMonthly: false, deleted: false },
};

export function sqlValue(v, kind) {
  if (v === undefined || v === null) return 'null';
  if (kind === 'json') return `${sqlValue(JSON.stringify(v))}::jsonb`;
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (typeof v === 'number') {
    if (!Number.isFinite(v)) throw new Error(`not a finite number: ${v}`);
    return String(v);
  }
  // Standard SQL quoting: double every single quote. Strip NUL, which
  // Postgres text can't hold.
  return `'${String(v).replaceAll('\u0000', '').replaceAll("'", "''")}'`;
}

function insert(table, rows) {
  if (!rows.length) return [];
  const cols = TABLES[table];
  const d = DEFAULTS[table] || {};
  return rows.map((r) => {
    const vals = cols.map(([, f, kind]) => sqlValue(r[f] ?? d[f], kind));
    return `insert into ${table} (${cols.map(([c]) => c).join(', ')}) values (${vals.join(', ')}) on conflict do nothing;`;
  });
}

export function toPostgres(dump) {
  if (dump?.format !== 'splityaar-export') throw new Error('not a SplitYaar export');
  const out = ['begin;', SCHEMA, ''];
  const sub = (name) => dump.groups.flatMap((g) => (g[name] || []).map((r) => ({ ...r, groupId: g.id })));
  out.push(...insert('groups', dump.groups));
  out.push(...dump.groups.flatMap((g) => (g.memberUids || []).map((uid) =>
    `insert into group_users (group_id, uid) values (${sqlValue(g.id)}, ${sqlValue(uid)}) on conflict do nothing;`)));
  for (const t of ['members', 'expenses', 'settlements', 'activity']) out.push(...insert(t, sub(t)));
  const known = new Set(dump.groups.map((g) => g.id));
  out.push(...insert('invites', (dump.invites || []).filter((i) => known.has(i.groupId))));
  out.push(...insert('devices', dump.devices || []));
  out.push('commit;', '');
  return out.join('\n');
}

if (import.meta.url === pathToFileURL(process.argv[1] || '').href) {
  const file = process.argv[2];
  if (!file) {
    process.stderr.write('usage: node scripts/to-postgres.js splityaar-export.json > splityaar.sql\n');
    process.exit(1);
  }
  process.stdout.write(toPostgres(JSON.parse(readFileSync(file, 'utf8'))));
}
