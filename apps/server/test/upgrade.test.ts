/** Upgrading a server's database and going back: the copy kept before a change of its layout. */
import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, readdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { test } from 'node:test';
import type { TestContext } from 'node:test';
import { createApp } from '../src/app.ts';
import { COPY_DAYS, MIGRATIONS, copyPath, fileOf, keptCopies, openDb, removeCopies } from '../src/db.ts';

const LAYOUT = MIGRATIONS.length;
const DAY = 86_400_000;
const PW = 'correct horse battery';

/** A folder of the test's own, gone after it. */
function folder(t: TestContext): string {
  const dir = mkdtempSync(join(tmpdir(), 'fh-copies-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  return dir;
}

/** A database at [layout] as the release that made it left it, with a reader in it. */
function oldDb(path: string, layout: number, reader = 'reader'): void {
  const old = new DatabaseSync(path);
  for (let v = 0; v < layout; v++) old.exec(MIGRATIONS[v]!);
  old.exec(`PRAGMA user_version = ${layout}`);
  old.prepare('INSERT INTO users (username, pw_hash, created_at) VALUES (?, ?, ?)').run(reader, 'x', '2025-01-01T00:00:00.000Z');
  old.close();
}

/** The layout of the database in [path], and the readers in it. */
function held(path: string): { layout: number; readers: string[] } {
  const db = new DatabaseSync(path);
  try {
    const layout = (db.prepare('PRAGMA user_version').get() as { user_version: number }).user_version;
    return { layout, readers: (db.prepare('SELECT username FROM users ORDER BY username').all() as { username: string }[]).map((r) => r.username) };
  } finally {
    db.close();
  }
}

const copiesIn = (dir: string) => readdirSync(dir).filter((name) => name.includes('.layout-')).sort();

test('before a database is brought up to this release\'s layout, a copy of it as it was is kept next to it', (t) => {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  oldDb(path, LAYOUT - 1);
  const told: string[] = [];
  const at = new Date('2026-12-12T18:30:00.456Z');
  const db = openDb(path, { now: () => at, told: (line) => told.push(line) });
  const copy = join(dir, `fic-hoard.layout-${LAYOUT - 1}.2026-12-12T183000Z.db`);
  assert.equal(copyPath(path, LAYOUT - 1, at), copy);
  assert.deepEqual(held(copy), { layout: LAYOUT - 1, readers: ['reader'] });
  assert.equal((db.prepare('PRAGMA user_version').get() as { user_version: number }).user_version, LAYOUT);
  assert.deepEqual(told, [`kept a copy of the database as it was at layout ${LAYOUT - 1}, before bringing it up to layout ${LAYOUT}: ${copy} (removed after ${COPY_DAYS} days, or when an account is deleted)`]);
  assert.deepEqual(keptCopies(path), [{ path: copy, layout: LAYOUT - 1, at: new Date('2026-12-12T18:30:00Z') }]);
  db.close();
  assert.equal(COPY_DAYS, 30);
});

test('no copy is kept of a new database, of one already at this layout, or of one in memory', (t) => {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  const told: string[] = [];
  openDb(path, { told: (line) => told.push(line) }).close();
  openDb(path, { told: (line) => told.push(line) }).close();
  const memory = openDb(':memory:', { told: (line) => told.push(line) });
  assert.deepEqual(told, []);
  assert.deepEqual(copiesIn(dir), []);
  assert.equal(fileOf(memory), undefined);
  assert.deepEqual(removeCopies(memory), []);
  memory.close();
});

test('a database whose copy cannot be kept is left as it was, and the server says where and why', (t) => {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  oldDb(path, LAYOUT - 1);
  const at = new Date('2026-12-12T18:30:00Z');
  const copy = copyPath(path, LAYOUT - 1, at);
  mkdirSync(copy); // something else is where the copy would go
  const told: string[] = [];
  assert.throws(() => openDb(path, { now: () => at, told: (line) => told.push(line) }), (error: Error) => {
    assert.ok(error.message.startsWith(`${path} is left at layout ${LAYOUT - 1}: a copy of it could not be kept at ${copy} before it was brought up to layout ${LAYOUT} (`), error.message);
    assert.ok(error.message.endsWith('). Make room for it there, about as much as the database takes, and start again.'), error.message);
    return true;
  });
  assert.deepEqual(told, []);
  assert.deepEqual(readdirSync(dir).filter((name) => name.startsWith('fic-hoard.db')), ['fic-hoard.db'], 'closed: nothing of it held open');
  assert.deepEqual(held(path), { layout: LAYOUT - 1, readers: ['reader'] });
  rmSync(copy, { recursive: true });
  openDb(path, { now: () => at, told: () => {} }).close();
  assert.deepEqual(held(path), { layout: LAYOUT, readers: ['reader'] });
  assert.deepEqual(held(copy), { layout: LAYOUT - 1, readers: ['reader'] });
});

test('a database in a folder with a quote in its name is copied all the same', (t) => {
  const dir = join(folder(t), "the reader's hoard");
  mkdirSync(dir);
  const path = join(dir, 'fic-hoard.db');
  oldDb(path, LAYOUT - 1);
  const at = new Date('2026-12-12T18:30:00Z');
  openDb(path, { now: () => at, told: () => {} }).close();
  assert.deepEqual(held(copyPath(path, LAYOUT - 1, at)), { layout: LAYOUT - 1, readers: ['reader'] });
});

test('a copy made from this layout in the same second is kept, not made again: a server that failed at a later step comes back to that step', (t) => {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  const at = new Date('2026-12-12T18:30:00Z');
  const copy = copyPath(path, LAYOUT - 1, at);
  oldDb(copy, LAYOUT - 1, 'the first try');
  oldDb(path, LAYOUT - 1);
  const told: string[] = [];
  openDb(path, { now: () => at, told: (line) => told.push(line) }).close();
  assert.deepEqual(held(copy), { layout: LAYOUT - 1, readers: ['the first try'] });
  assert.deepEqual(held(path), { layout: LAYOUT, readers: ['reader'] });
  assert.equal(told.length, 1);
});

test('the newest copy of each layout is kept: one older of the same layout goes, with what SQLite left beside it', (t) => {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  const older = copyPath(path, LAYOUT - 1, new Date('2026-12-01T09:00:00Z'));
  const otherLayout = copyPath(path, LAYOUT - 2, new Date('2026-11-01T09:00:00Z'));
  oldDb(older, LAYOUT - 1, 'older');
  for (const part of ['-wal', '-shm', '-journal']) writeFileSync(`${older}${part}`, '');
  oldDb(otherLayout, LAYOUT - 2, 'other layout');
  oldDb(path, LAYOUT - 1);
  const at = new Date('2026-12-12T18:30:00Z');
  openDb(path, { now: () => at, told: () => {} }).close();
  assert.deepEqual(keptCopies(path).map((copy) => copy.path).sort(), [copyPath(path, LAYOUT - 1, at), otherLayout].sort());
  assert.deepEqual(readdirSync(dir).filter((name) => name.startsWith('fic-hoard.layout-' + (LAYOUT - 1))), [copyPath(path, LAYOUT - 1, at).slice(dir.length + 1)]);
});

test('an older copy that cannot be removed is said, and the database is still brought up to this layout', (t) => {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  const older = copyPath(path, LAYOUT - 1, new Date('2026-12-01T09:00:00Z'));
  mkdirSync(older); // a folder where a copy's name is, with something in it
  writeFileSync(join(older, 'inside'), '');
  oldDb(path, LAYOUT - 1);
  const told: string[] = [];
  openDb(path, { now: () => new Date('2026-12-12T18:30:00Z'), told: (line) => told.push(line) }).close();
  assert.deepEqual(held(path), { layout: LAYOUT, readers: ['reader'] });
  assert.equal(told.length, 2, told.join('\n'));
  assert.ok(told[0]!.startsWith(`could not remove the older copies of layout ${LAYOUT - 1} beside it: `), told[0]);
  assert.ok(told[1]!.startsWith(`kept a copy of the database as it was at layout ${LAYOUT - 1}`), told[1]);
});

test('the copies kept are known by name: those of this database alone, whatever its name holds', (t) => {
  const dir = folder(t);
  const at = new Date('2026-12-12T18:30:00Z');
  for (const name of [
    'fic+hoard.layout-7.2026-12-12T183000Z.db',
    'fichoard.layout-7.2026-12-12T183000Z.db', // another database's ("fic+hoard" read as a pattern would take it)
    'ficchoard.layout-7.2026-12-12T183000Z.db',
    'fic+hoard.layout-7.2026-12-12T183000Z.db.bak',
    'fic+hoard.layout-x.2026-12-12T183000Z.db',
    'fic+hoard.layout-7.2026-12-12T18300Z.db',
    'hoard.sqlite.layout-3.2026-01-02T030405Z.db',
  ]) writeFileSync(join(dir, name), '');
  assert.deepEqual(keptCopies(join(dir, 'fic+hoard.db')), [{ path: join(dir, 'fic+hoard.layout-7.2026-12-12T183000Z.db'), layout: 7, at }]);
  assert.equal(copyPath(join(dir, 'hoard.sqlite'), 3, new Date('2026-01-02T03:04:05.999Z')), join(dir, 'hoard.sqlite.layout-3.2026-01-02T030405Z.db'));
  assert.equal(copyPath('/srv/old.dbz/fic-hoard.db', 7, at), '/srv/old.dbz/fic-hoard.layout-7.2026-12-12T183000Z.db');
  writeFileSync(join(dir, 'a.db-old.layout-2.2026-12-12T183000Z.db'), '');
  assert.deepEqual(keptCopies(join(dir, 'a.db-old.db')), [{ path: join(dir, 'a.db-old.layout-2.2026-12-12T183000Z.db'), layout: 2, at }]);
  assert.deepEqual(keptCopies(join(dir, 'hoard.sqlite')), [{ path: join(dir, 'hoard.sqlite.layout-3.2026-01-02T030405Z.db'), layout: 3, at: new Date('2026-01-02T03:04:05Z') }]);
});

/** A server on a database in a folder of its own, its clock in the test's hands, and what it logged. */
function server(t: TestContext, admins: string[] = []) {
  const dir = folder(t);
  const path = join(dir, 'fic-hoard.db');
  let now = Date.parse('2026-12-12T12:00:00Z');
  const said: string[] = [];
  t.mock.method(console, 'log', (line: string) => { said.push(line); });
  t.mock.method(console, 'error', (line: string) => { said.push(`error: ${line}`); });
  const copy = (layout: number, at: number) => {
    const where = copyPath(path, layout, new Date(at));
    writeFileSync(where, '');
    return where;
  };
  const db = openDb(path);
  const start = () => {
    const app = createApp({ db, signup: 'open', admins, now: () => new Date(now) });
    const call = async (method: string, url: string, body?: unknown, token?: string) => {
      const res = await app.handle(new Request(`http://test${url}`, {
        method,
        headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(body ? { 'content-type': 'application/json' } : {}) },
        body: body === undefined ? undefined : JSON.stringify(body),
      }), '10.0.0.1');
      return res.status;
    };
    const signUp = async (username: string) => {
      const res = await app.handle(new Request('http://test/v1/accounts', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ username, password: PW }) }), '10.0.0.1');
      return ((await res.json()) as { token: string }).token;
    };
    return { call, signUp };
  };
  return { dir, path, said, copy, start, now: () => now, wait: (ms: number) => { now += ms; } };
}

test('a copy goes after 30 days: looked for when the server starts, then once an hour as it is asked things', async (t) => {
  const s = server(t);
  const t0 = s.now();
  const long = s.copy(LAYOUT - 3, t0 - 31 * DAY);
  const soon = s.copy(LAYOUT - 2, t0 - 30 * DAY + 30 * 60_000);
  const young = s.copy(LAYOUT - 1, t0 - 29 * DAY);
  const exact = s.copy(LAYOUT - 4, t0 - 30 * DAY); // 30 days old to the second: not yet
  writeFileSync(join(s.dir, 'other.layout-7.2026-01-01T000000Z.db'), ''); // another database's
  const app = s.start();
  assert.deepEqual(s.said, [`removed ${long}: kept 30 days`]);
  assert.deepEqual(keptCopies(s.path).map((c) => c.path).sort(), [soon, young, exact].sort());

  s.wait(59 * 60_000);
  await app.call('GET', '/v1/nothing-here');
  assert.deepEqual(keptCopies(s.path).map((c) => c.path).sort(), [soon, young, exact].sort(), 'not looked for again within the hour');
  s.wait(60_000);
  await app.call('GET', '/v1/nothing-here');
  assert.deepEqual(keptCopies(s.path).map((c) => c.path), [young]);
  assert.deepEqual(s.said.slice(1).sort(), [`removed ${soon}: kept 30 days`, `removed ${exact}: kept 30 days`].sort());
  assert.ok(readdirSync(s.dir).includes('other.layout-7.2026-01-01T000000Z.db'));
});

test('every copy goes once an account is deleted, by its reader or by whoever runs the server, and none when a deletion is refused', async (t) => {
  const s = server(t, ['boss']);
  const app = s.start();
  const boss = await app.signUp('boss');
  const reader = await app.signUp('reader');
  await app.signUp('other');
  const a = s.copy(LAYOUT - 1, s.now() - DAY);
  const b = s.copy(LAYOUT - 2, s.now() - 2 * DAY);

  assert.equal(await app.call('DELETE', '/v1/account', { password: 'not the password' }, reader), 401);
  assert.equal(await app.call('DELETE', '/v1/admin/people/boss', undefined, boss), 403);
  assert.equal(keptCopies(s.path).length, 2);

  assert.equal(await app.call('DELETE', '/v1/account', { password: PW }, reader), 204);
  assert.deepEqual(keptCopies(s.path), []);
  assert.deepEqual(s.said.filter((line) => line.startsWith('removed')).sort(), [`removed ${a}: an account was deleted`, `removed ${b}: an account was deleted`].sort());

  const c = s.copy(LAYOUT - 1, s.now());
  assert.equal(await app.call('DELETE', '/v1/admin/people/other', undefined, boss), 200);
  assert.deepEqual(keptCopies(s.path), []);
  assert.ok(s.said.includes(`removed ${c}: an account was deleted`));
});

test('a copy that cannot be removed is said, the others still go, and the server goes on answering', async (t) => {
  const s = server(t);
  const stuck = s.copy(LAYOUT - 2, s.now() - 40 * DAY);
  rmSync(stuck);
  mkdirSync(stuck);
  writeFileSync(join(stuck, 'inside'), '');
  const old = s.copy(LAYOUT - 1, s.now() - 31 * DAY);
  const app = s.start();
  assert.deepEqual(keptCopies(s.path).map((c) => c.path), [stuck]);
  assert.ok(s.said.some((line) => line.startsWith(`error: could not remove ${stuck} (kept 30 days): `)), s.said.join('\n'));
  assert.ok(s.said.includes(`removed ${old}: kept 30 days`));
  const reader = await app.signUp('reader');
  assert.equal(await app.call('DELETE', '/v1/account', { password: PW }, reader), 204);
  assert.ok(s.said.some((line) => line.startsWith(`error: could not remove ${stuck} (an account was deleted): `)));

  // A folder that cannot be looked in is said too.
  rmSync(s.dir, { recursive: true, force: true });
  s.wait(2 * 60 * 60_000);
  assert.equal(await app.call('GET', '/v1/nothing-here'), 404);
  assert.ok(s.said.some((line) => line.startsWith('error: could not look for the copies of the database kept before a change of its layout (kept 30 days): ')), s.said.join('\n'));
});
