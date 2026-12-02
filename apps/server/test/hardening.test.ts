/** What a hostile or merely unlucky client can send: found by a review of the whole server, 2026-12. */
import assert from 'node:assert/strict';
import { connect } from 'node:net';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { createApp } from '../src/app.ts';
import type { SignupMode } from '../src/app.ts';
import { createInvite } from '../src/auth.ts';
import { openDb } from '../src/db.ts';
import { RateLimiter } from '../src/http.ts';
import { clientAddress, listen } from '../src/serve.ts';

const DAY = 86_400_000;
const PW = 'correct horse battery';

function setup(opts: { signup?: SignupMode; admins?: string[]; invitesPerUser?: number } = {}) {
  let t = Date.parse('2026-01-10T00:00:00Z');
  const db = openDb(':memory:');
  const app = createApp({ db, now: () => new Date(t), ...opts });
  const call = async (method: string, path: string, body?: unknown, token?: string, ip = '10.0.0.1') => {
    const res = await app.handle(
      new Request(`http://test${path}`, {
        method,
        headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(body ? { 'content-type': 'application/json' } : {}) },
        body: body === undefined ? undefined : JSON.stringify(body),
      }),
      ip,
    );
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : undefined };
  };
  const signUp = async (username = 'reader', invite?: string) => (await call('POST', '/v1/accounts', { username, password: PW, invite })).body.token as string;
  return { app, call, signUp, db, advance: (ms: number) => { t += ms; } };
}

const AO3 = { site: 'ao3', siteWorkId: '1234' };
const meta = (over: Record<string, unknown> = {}) => ({
  ...AO3, title: 'An Invented Title', authors: [{ name: 'someone' }], fandoms: ['Example Fandom'], tags: ['Slow Burn'], categories: ['F/F'],
  series: [{ name: 'Example Series', position: 2 }], publishedAt: '2025-12-01',
  words: 10_000, chaptersPosted: 5, chaptersPlanned: 10, complete: false, updatedAt: '2026-01-01', ...over,
});

/** Send raw bytes to the server and collect what comes back until it closes (or `ms` pass). */
const raw = (port: number, bytes: string, hangUpAfter?: number) =>
  new Promise<string>((resolve) => {
    let got = '';
    const sock = connect(port, '127.0.0.1', () => {
      sock.write(bytes);
      if (hangUpAfter !== undefined) setTimeout(() => sock.destroy(), hangUpAfter);
    });
    sock.on('data', (d) => { got += String(d); });
    sock.on('close', () => resolve(got));
    sock.on('error', () => resolve(got));
    setTimeout(() => { sock.destroy(); resolve(got); }, 1500);
  });

test('the server outlives requests it cannot read: an odd method, a host that is no host, a body cut off', async () => {
  const s = setup();
  const server = await listen(s.app, 0, '127.0.0.1');
  const port = (server.address() as AddressInfo).port;
  try {
    assert.match(await raw(port, 'TRACE / HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n'), /^HTTP\/1\.1 405 /);
    assert.match(await raw(port, 'GET /v1/health HTTP/1.1\r\nHost: a b\r\nConnection: close\r\n\r\n'), /^HTTP\/1\.1 200 /);
    assert.match(await raw(port, 'GET /v1/health HTTP/1.1\r\nHost:\r\nConnection: close\r\n\r\n'), /^HTTP\/1\.1 200 /);
    await raw(port, 'POST /v1/sessions HTTP/1.1\r\nHost: x\r\nContent-Type: application/json\r\nContent-Length: 100\r\n\r\n{"username":', 50);
    // Still there, and still answering.
    assert.equal((await (await fetch(`http://127.0.0.1:${port}/v1/health`)).json() as { ok: boolean }).ok, true);
  } finally {
    server.close();
  }
});

test('the client address is the one the trusted proxy wrote, not one the client sent', () => {
  assert.equal(clientAddress('6.6.6.6, 203.0.113.9', '127.0.0.1', 1), '203.0.113.9');
  assert.equal(clientAddress('203.0.113.9', '127.0.0.1', 1), '203.0.113.9');
  assert.equal(clientAddress('6.6.6.6, 203.0.113.9, 10.0.0.2', '127.0.0.1', 2), '203.0.113.9');
  assert.equal(clientAddress('6.6.6.6', '198.51.100.7', 0), '198.51.100.7', 'no proxy trusted: the header is ignored');
  assert.equal(clientAddress(undefined, '198.51.100.7', 1), '198.51.100.7');
});

test('rate limits: a flood of other keys does not wipe a guesser\'s count', () => {
  const l = new RateLimiter(3, 60_000);
  for (let i = 0; i < 4; i++) try { l.hit('guesser', 0); } catch { /* now over the limit */ }
  for (let i = 0; i <= RateLimiter.MAX_KEYS + 10; i++) l.hit(`junk${i}`, 1);
  assert.throws(() => l.hit('guesser', 2), /Too many/);
});

test('sign-in: guesses are counted per address across accounts, and per account across addresses', async () => {
  const s = setup();
  await s.signUp('reader');
  let last = 0;
  for (let i = 0; i < 45; i++) last = (await s.call('POST', '/v1/sessions', { username: `name${i}`, password: 'wrong wrong wrong' }, undefined, '10.9.9.9')).status;
  assert.equal(last, 429, 'one address, many usernames');
  for (let i = 0; i < 65; i++) last = (await s.call('POST', '/v1/sessions', { username: 'reader', password: 'wrong wrong wrong' }, undefined, `10.1.${i}.1`)).status;
  assert.equal(last, 429, 'many addresses, one username');
});

test('a device token works in the hoard and nowhere else; a session can do the rest', async () => {
  const s = setup({ admins: ['boss'] });
  const boss = await s.signUp('boss');
  await s.signUp('other');
  const device = (await s.call('POST', '/v1/tokens', { name: 'kobo' }, boss)).body.token as string;
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, device)).status, 200);
  assert.equal((await s.call('GET', '/v1/account', undefined, device)).status, 200);
  for (const [method, path, body] of [
    ['POST', '/v1/tokens', { name: 'another' }], ['GET', '/v1/tokens', undefined], ['POST', '/v1/invites', {}], ['GET', '/v1/invites', undefined],
    ['DELETE', '/v1/sessions/others', undefined], ['GET', '/v1/admin/people', undefined], ['DELETE', '/v1/admin/people/other', undefined],
    ['DELETE', '/v1/account', { password: PW }], ['POST', '/v1/account/password', { current: PW, password: 'another long password' }],
  ] as const) {
    assert.equal((await s.call(method, path, body, device)).status, 403, `${method} ${path}`);
  }
  assert.equal((await s.call('GET', '/v1/admin/people', undefined, boss)).status, 200);
});

test('a browser session nobody has used for 90 days is over; a device token is not', async () => {
  const s = setup();
  const session = await s.signUp();
  const device = (await s.call('POST', '/v1/tokens', { name: 'kobo' }, session)).body.token as string;
  s.advance(89 * DAY);
  assert.equal((await s.call('GET', '/v1/account', undefined, session)).status, 200, 'used within 90 days: kept, and counted from now');
  s.advance(91 * DAY);
  assert.equal((await s.call('GET', '/v1/account', undefined, session)).status, 401);
  assert.equal((await s.call('GET', '/v1/account', undefined, device)).status, 200);
});

test('changing the password: needs the current one, and ends every other session', async () => {
  const s = setup();
  const here = await s.signUp();
  const there = (await s.call('POST', '/v1/sessions', { username: 'reader', password: PW })).body.token as string;
  assert.equal((await s.call('POST', '/v1/account/password', { current: 'not the password', password: 'a brand new password' }, here)).status, 401);
  assert.equal((await s.call('POST', '/v1/account/password', { current: PW, password: 'short' }, here)).status, 400);
  const done = await s.call('POST', '/v1/account/password', { current: PW, password: 'a brand new password' }, here);
  assert.deepEqual([done.status, done.body.ended], [200, 1]);
  assert.equal((await s.call('GET', '/v1/account', undefined, there)).status, 401, 'the other session is over');
  assert.equal((await s.call('GET', '/v1/account', undefined, here)).status, 200);
  assert.equal((await s.call('POST', '/v1/sessions', { username: 'reader', password: PW })).status, 401);
  assert.equal((await s.call('POST', '/v1/sessions', { username: 'reader', password: 'a brand new password' })).status, 201);
});

test('asking "is this my password?" with a token is limited too', async () => {
  const s = setup();
  const t = await s.signUp();
  let last = 0;
  for (let i = 0; i < 12; i++) last = (await s.call('DELETE', '/v1/account', { password: `guess number ${i}` }, t)).status;
  assert.equal(last, 429);
});

test('a name on the admin list cannot be claimed by whoever signs up first, nor freed by deleting the account', async () => {
  const s = setup({ admins: ['boss'] });
  const first = await s.signUp('somebody');
  assert.ok(first);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'BOSS', password: PW })).status, 409);
  // On a new server the first account may be the admin; so may the holder of an invite made from the command line.
  const fresh = setup({ admins: ['boss'] });
  const boss = await fresh.signUp('boss');
  assert.equal((await fresh.call('GET', '/v1/account', undefined, boss)).body.admin, true);
  assert.equal((await fresh.call('DELETE', '/v1/account', { password: PW }, boss)).status, 403, 'an admin cannot free the name');
  const invited = setup({ admins: ['boss'], signup: 'invite' });
  await invited.signUp('first', createInvite(invited.db, null, '2026-01-01T00:00:00.000Z'));
  const fromUser = (await invited.call('POST', '/v1/invites', {}, await invited.signUp('helper', createInvite(invited.db, null, '2026-01-01T00:00:00.000Z')))).body?.code;
  assert.equal(fromUser, undefined, 'a plain account cannot invite here at all');
  assert.equal((await invited.call('POST', '/v1/accounts', { username: 'boss', password: PW, invite: createInvite(invited.db, null, '2026-01-01T00:00:00.000Z') })).status, 201);
});

test('sign-up by invite: without a good code, nothing is said about which names are taken', async () => {
  const s = setup({ signup: 'invite' });
  await s.signUp('reader', createInvite(s.db, null, '2026-01-01T00:00:00.000Z'));
  const taken = await s.call('POST', '/v1/accounts', { username: 'reader', password: PW, invite: 'hoard-notacode' });
  const free = await s.call('POST', '/v1/accounts', { username: 'nobody', password: PW, invite: 'hoard-notacode' });
  assert.deepEqual([taken.status, taken.body.error.code], [403, 'bad_invite']);
  assert.deepEqual([free.status, free.body.error.code], [403, 'bad_invite']);
});

test('catalogue: a date that has not come yet is refused, so it cannot shut out every later report', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta() }, t);
  const poison = await s.call('POST', '/v1/observations', { works: [meta({ title: 'POISONED', chaptersPosted: 1, complete: true, updatedAt: '9999-12-31' })] }, t);
  assert.equal(poison.status, 400);
  assert.equal((await s.call('POST', '/v1/observations', { works: [meta({ updatedAt: '2026-02-31' })] }, t)).status, 400, 'not a real day');
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 9, updatedAt: '2026-01-09' })] }, t);
  const now = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body;
  assert.deepEqual([now.work.title, now.work.chaptersPosted], ['An Invented Title', 9]);
});

test('catalogue: a report that says less does not erase what was known', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta({ summary: 'An invented summary.' }) }, t);
  // What a listing on a fandom's own page, or an e-reader bridge, can see: far less.
  const partial = { ...AO3, title: 'An Invented Title', complete: false, updatedAt: '2026-01-01' };
  assert.equal((await s.call('POST', '/v1/observations', { works: [partial] }, t)).status, 200);
  const w = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work;
  assert.deepEqual(
    [w.words, w.chaptersPosted, w.chaptersPlanned, w.meta.fandoms, w.meta.categories, w.meta.series[0].name, w.meta.publishedAt, w.meta.summary, w.meta.authors[0].name],
    [10_000, 5, 10, ['Example Fandom'], ['F/F'], 'Example Series', '2025-12-01', 'An invented summary.', 'someone'],
  );
  // Saying "the writer does not know how many chapters" is saying something.
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPlanned: null })] }, t);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.chaptersPlanned, null);
});

test('a fic shelved as Finished before its length was known counts as read once it is known', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, status: 'finished' }, t);
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 10, complete: true })] }, t);
  const e = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body;
  assert.deepEqual([e.status, e.lastChapter, e.unreadChapters], ['finished', 10, 0]);
});

test('a bridge repeating "finished" does not take a fic back off the shelf the reader chose since', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta({ chaptersPosted: 5, chaptersPlanned: 5, complete: true }) }, t);
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, finished: true }, t)).body.status, 'finished');
  await s.call('PATCH', '/v1/library/ao3/1234', { status: 'dropped' }, t);
  const again = await s.call('POST', '/v1/progress', { work: AO3, finished: true }, t);
  assert.deepEqual([again.body.moved, again.body.status], [false, 'dropped']);
});

test('people: suspending withdraws unused invites; deleting one link keeps the chain to the top', async () => {
  const s = setup({ signup: 'invite', admins: ['boss'], invitesPerUser: 2 });
  const boss = await s.signUp('boss', createInvite(s.db, null, '2026-01-01T00:00:00.000Z'));
  const invite = async (from: string) => (await s.call('POST', '/v1/invites', {}, from)).body.code as string;
  const mallory = await s.signUp('mallory', await invite(boss));
  const spare = await invite(mallory);
  const sock1 = await s.signUp('sock1', await invite(mallory));
  await s.signUp('sock2', await invite(sock1));
  assert.equal((await s.call('DELETE', '/v1/account', { password: PW }, sock1)).status, 204);
  const people = (await s.call('GET', '/v1/admin/people', undefined, boss)).body.people as { username: string; invitedBy: string | null }[];
  assert.equal(people.find((p) => p.username === 'sock2')?.invitedBy, 'mallory', 'sock2 now answers to whoever let sock1 in');
  assert.equal((await s.call('POST', '/v1/admin/people/mallory/suspend', {}, boss)).status, 200);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'mallory2', password: PW, invite: spare })).status, 403, 'the invite she kept back is gone');
  const gone = await s.call('DELETE', '/v1/admin/people/mallory?invited=1', undefined, boss);
  assert.deepEqual(gone.body.deleted.sort(), ['mallory', 'sock2']);
});

test('search: page numbers that are not whole numbers are not a server error; repeated aspects are kept once', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta() }, t);
  for (const q of ['limit=1.5', 'offset=1.5', 'offset=Infinity', 'offset=1e300', 'limit=x', 'q=constructor:x']) {
    assert.equal((await s.call('GET', `/v1/discover/search?${q}`, undefined, t)).status, 200, q);
    assert.equal((await s.call('GET', `/v1/discover/recommendations?${q}`, undefined, t)).status, 200, q);
  }
  const set = await s.call('PUT', '/v1/signals/ao3/1234', { signal: 'more', aspects: ['length', 'length', 'length'] }, t);
  assert.deepEqual(set.body.aspects, ['length']);
  assert.equal((await s.call('PUT', '/v1/signals/ao3/1234', { aspects: Array(500).fill('length') }, t)).status, 400);
});

test('fandom list: one entry per fandom, under the name most fics use', async () => {
  const s = setup();
  const t = await s.signUp();
  const fic = (id: string, fandom: string) => ({ ...meta({ fandoms: [fandom] }), siteWorkId: id });
  await s.call('POST', '/v1/observations', { works: [fic('1', 'The Example Show'), fic('2', 'The Example Show'), fic('3', 'the example show'), fic('4', 'Other Thing')] }, t);
  const list = (await s.call('GET', '/v1/discover/fandoms', undefined, t)).body.fandoms as { fandom: string; works: number; names: number }[];
  assert.deepEqual(list.map((f) => [f.fandom, f.works]), [['The Example Show', 3], ['Other Thing', 1]]);
});

test('event times: only real timestamps, and none from before there was anything to read here', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta() }, t);
  for (const at of ['1', '-200000-01-01T00:00:00Z', 'yesterday', '1999-12-31T23:59:59Z']) {
    assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, at }, t)).status, 400, at);
  }
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, at: '2026-01-09T10:00:00Z' }, t)).status, 200);
});

test('a database from a newer release is refused, not opened and written to', () => {
  const db = openDb(':memory:');
  assert.ok(db);
  // An in-memory database cannot be reopened, so the check itself is exercised through a file.
  const path = `${process.env.TMPDIR ?? '/tmp'}/fh-newer-${process.pid}.db`;
  const made = openDb(path);
  made.exec('PRAGMA user_version = 99');
  made.close();
  assert.throws(() => openDb(path), /newer Fic Hoard/);
});

test('a database from any earlier release opens in this one, with what it held', async () => {
  const { DatabaseSync } = await import('node:sqlite');
  const { MIGRATIONS, openDb } = await import('../src/db.ts');
  const { mkdtempSync, rmSync } = await import('node:fs');
  const { tmpdir } = await import('node:os');
  const { join } = await import('node:path');
  const dir = mkdtempSync(join(tmpdir(), 'fh-upgrade-'));
  try {
    for (let from = 1; from < MIGRATIONS.length; from++) {
      const path = join(dir, `from-${from}.db`);
      const old = new DatabaseSync(path);
      for (let v = 0; v < from; v++) old.exec(MIGRATIONS[v]!);
      old.exec(`PRAGMA user_version = ${from}`);
      old.prepare('INSERT INTO users (username, pw_hash, created_at) VALUES (?, ?, ?)').run('reader', 'x', '2025-01-01T00:00:00.000Z');
      old.close();
      const db = openDb(path);
      assert.equal((db.prepare('PRAGMA user_version').get() as { user_version: number }).user_version, MIGRATIONS.length, `from layout ${from}`);
      assert.equal((db.prepare('SELECT username FROM users').get() as { username: string }).username, 'reader', `from layout ${from}`);
      assert.equal((db.prepare('PRAGMA foreign_key_check').all() as unknown[]).length, 0, `from layout ${from}`);
      db.close();
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('hoarding a fic again without naming a shelf moves nothing', async () => {
  const { call, signUp } = setup();
  const t = await signUp();
  const work = { site: 'ao3', siteWorkId: '4242' };
  assert.equal((await call('PUT', '/v1/library', { work }, t)).body.status, 'to_read', 'a new fic lands on To read');
  await call('PATCH', '/v1/library/ao3/4242', { status: 'waiting', rating: 4, note: 'mine' }, t);
  const again = await call('PUT', '/v1/library', { work, meta: { ...work, title: 'A Title', authors: [], fandoms: [], relationships: [], characters: [], tags: [], warnings: [], categories: [], complete: false, series: [] } }, t);
  assert.deepEqual([again.status, again.body.status, again.body.rating, again.body.note, again.body.work.title], [200, 'waiting', 4, 'mine', 'A Title']);
});
