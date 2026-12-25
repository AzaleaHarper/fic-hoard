/** What a hostile or merely unlucky client can send: found by a review of the whole server, 2026-12. */
import assert from 'node:assert/strict';
import { randomBytes, scryptSync } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { connect } from 'node:net';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import { MOST_LISTED, createApp } from '../src/app.ts';
import type { SignupMode } from '../src/app.ts';
import { SCRYPT, createInvite } from '../src/auth.ts';
import { openDb } from '../src/db.ts';
import { MAX_BODY, RateLimiter } from '../src/http.ts';
import { clientAddress, listen } from '../src/serve.ts';

const DAY = 86_400_000;
const PW = 'correct horse battery';

function setup(opts: { signup?: SignupMode; admins?: string[]; invitesPerUser?: number } = {}) {
  let t = Date.parse('2026-01-10T00:00:00Z');
  const db = openDb(':memory:');
  const app = createApp({ db, signup: 'open', now: () => new Date(t), ...opts });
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
  return { app, call, signUp, db, advance: (ms: number) => { t += ms; }, now: () => new Date(t).toISOString() };
}

const AO3 = { site: 'ao3', siteWorkId: '1234' };
const meta = (over: Record<string, unknown> = {}) => ({
  ...AO3, title: 'An Invented Title', authors: [{ name: 'someone' }], fandoms: ['Example Fandom'], tags: ['Slow Burn'], categories: ['F/F'],
  series: [{ name: 'Example Series', position: 2 }], publishedAt: '2025-12-01',
  words: 10_000, chaptersPosted: 5, chaptersPlanned: 10, complete: false, updatedAt: '2026-01-01', ...over,
});

/** Send raw bytes to the server and collect what comes back until it closes. A server that has
 * not closed within 1.5 s fails, unless this end hangs up first (`hangUpAfter` ms). */
const raw = (port: number, bytes: string, hangUpAfter?: number) =>
  new Promise<string>((resolve, reject) => {
    let got = '';
    const sock = connect(port, '127.0.0.1', () => {
      sock.write(bytes);
      if (hangUpAfter !== undefined) setTimeout(() => sock.destroy(), hangUpAfter);
    });
    sock.on('data', (d) => { got += String(d); });
    sock.on('close', () => resolve(got));
    sock.on('error', () => resolve(got));
    setTimeout(() => { sock.destroy(); reject(new Error(`the server did not close within 1.5 s; it sent: ${JSON.stringify(got)}`)); }, 1500);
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

test('the client is counted as a whole: an IPv6 address by its /64, an IPv4 one written the IPv6 way as itself', () => {
  const one = clientAddress(undefined, '2001:db8:aa:1::5', 0);
  assert.equal(one, '2001:0db8:00aa:0001::/64');
  for (const same of ['2001:db8:aa:1:ffff:ffff:ffff:ffff', '2001:0DB8:00AA:0001:0:0:0:9', '2001:db8:aa:1::5%eth0']) {
    assert.equal(clientAddress(undefined, same, 0), one, same);
  }
  assert.equal(clientAddress('2001:db8:aa:1::77', '127.0.0.1', 1), one, 'as a trusted proxy wrote it');
  assert.notEqual(clientAddress(undefined, '2001:db8:aa:2::5', 0), one, 'the next /64 is another client');
  assert.equal(clientAddress(undefined, '::ffff:203.0.113.9', 0), '203.0.113.9');
  assert.equal(clientAddress(undefined, '::1', 0), '0000:0000:0000:0000::/64');
});

test('rate limits: a flood of other keys does not wipe a guesser\'s count', () => {
  const l = new RateLimiter(3, 60_000);
  for (let i = 0; i < 4; i++) try { l.hit('guesser', 0); } catch { /* now over the limit */ }
  for (let i = 0; i <= RateLimiter.MAX_KEYS + 10; i++) l.hit(`junk${i}`, 1);
  assert.throws(() => l.hit('guesser', 2), /Too many/);
});

test('limits: a body too long is refused, a list is no longer than asked for at most, and the API doc says both as they are', async () => {
  const s = setup();
  const me = await s.signUp('reader');
  const long = { work: AO3, note: 'x'.repeat(MAX_BODY) };
  assert.equal((await s.call('PUT', '/v1/library', long, me)).status, 413);
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, me)).status, 200);
  const doc = readFileSync(new URL('../../../docs/API.md', import.meta.url), 'utf8').replace(/\s+/g, ' ');
  assert.ok(doc.includes(`request body over ${MAX_BODY / 1024} KB is refused with \`413\``), 'the body limit');
  assert.ok(doc.includes(`\`limit\` on lists is 1 to ${MOST_LISTED} (more is answered as ${MOST_LISTED})`), 'the list limit');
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

test('rate limits: whether a key has used its attempts up is asked without counting one', () => {
  const l = new RateLimiter(3, 60_000);
  assert.equal(l.spent('k', 0), false, 'nothing counted yet');
  l.hit('k', 0);
  l.hit('k', 1);
  for (let i = 0; i < 5; i++) assert.equal(l.spent('k', 2), false, 'two of three, however often it is asked');
  l.hit('k', 2);
  assert.equal(l.spent('k', 3), true, 'three of three: one more would be refused');
  assert.equal(l.spent('other', 3), false, 'each key by itself');
  assert.throws(() => l.hit('k', 3), /Too many/);
  assert.equal(l.spent('k', 59_999), true, 'to the end of its time');
  assert.equal(l.spent('k', 60_000), false, 'and no longer');
  const said = l.refusal();
  assert.deepEqual([said.status, said.code, said.message], [429, 'rate_limited', 'Too many attempts. Try again later.']);
});

test('sign-in: wrong passwords sent under a name do not keep its owner out of a place they signed in from', async () => {
  const s = setup();
  const HOME = '203.0.113.7';
  const signIn = async (from: string, password = PW) => (await s.call('POST', '/v1/sessions', { username: 'reader', password }, undefined, from)).status;
  await s.signUp('reader');
  assert.equal(await signIn(HOME), 201, 'the owner at home, before anything');
  // Seventy wrong passwords under the owner's name, ten from each of seven addresses: no address
  // may try a name more often, and a name has sixty tries in a quarter of an hour.
  const answers: number[] = [];
  for (let i = 0; i < 70; i++) answers.push(await signIn(`198.51.100.${1 + (i % 7)}`, 'wrong wrong wrong'));
  assert.deepEqual([answers.filter((a) => a === 401).length, answers.filter((a) => a === 429).length], [59, 11], 'the name\'s tries are used up (the owner\'s own was the first of the sixty)');
  assert.equal(await signIn(HOME), 201, 'the owner with the right password, where they signed in before');
  // What still holds.
  assert.equal(await signIn('192.0.2.200'), 429, 'the right password from a place never signed in from is refused unlooked at, as every try there is');
  assert.equal(await signIn(HOME, 'wrong wrong wrong'), 401, 'at home a wrong password is looked at, and is wrong');
  for (let i = 0; i < 7; i++) assert.equal(await signIn(HOME, 'wrong wrong wrong'), 401, `home's try ${4 + i} of ten at this name`);
  assert.equal(await signIn(HOME), 429, 'an address has ten tries at a name, the owner\'s own too');
  s.advance(15 * 60_000);
  assert.equal(await signIn('192.0.2.200'), 201, 'a quarter of an hour on, the name can be tried from anywhere again');
});

test('sign-in: a name that is nobody\'s is refused like any other once its allowance is used up', async () => {
  const s = setup();
  const tryFrom = (from: string) => s.call('POST', '/v1/sessions', { username: 'nobody-at-all', password: 'wrong wrong wrong' }, undefined, from);
  // Sixty tries under a name nobody has, ten from each of six addresses: the name's allowance.
  const answers: number[] = [];
  for (let i = 0; i < 60; i++) answers.push((await tryFrom(`198.51.100.${1 + (i % 6)}`)).status);
  assert.deepEqual(answers, Array<number>(60).fill(401));
  // The next one, from an address that has tried nothing yet, is refused as a try at someone's
  // name would be: the server does not trip over there being no one whose places to look up.
  const said = await tryFrom('198.51.100.7');
  assert.deepEqual([said.status, said.body.error.code], [429, 'rate_limited']);
});

test('sign-in: what is kept of a place is a scrambled note, for 30 days, and it goes with the account', async () => {
  const { PLACE_DAYS, signedInFrom } = await import('../src/places.ts');
  const s = setup();
  const MADE_AT = '10.0.0.1'; // where the tests' accounts are made
  const HOME = '203.0.113.7';
  const idOf = (name: string) => (s.db.prepare('SELECT id FROM users WHERE username = ?').get(name) as { id: number }).id;
  const places = (name: string) => s.db.prepare('SELECT note, at FROM sign_in_places WHERE user_id = ? ORDER BY at, note').all(idOf(name)) as { note: string; at: string }[];
  const signIn = async (name: string, from: string, password = PW) => (await s.call('POST', '/v1/sessions', { username: name, password }, undefined, from)).body;
  const everything = () =>
    JSON.stringify((s.db.prepare("SELECT name FROM sqlite_master WHERE type = 'table'").all() as { name: string }[]).map((t) => s.db.prepare(`SELECT * FROM ${t.name}`).all()));

  const t = await s.signUp('reader');
  const made = s.now();
  assert.deepEqual(places('reader').map((p) => p.at), [made], 'a new account is signed in where it was made: its first place');
  await signIn('reader', HOME, 'wrong wrong wrong');
  assert.equal(places('reader').length, 1, 'a wrong password keeps nothing');
  await signIn('reader', '', PW);
  assert.equal(places('reader').length, 1, 'a sign-in whose address is not known keeps nothing');
  s.advance(DAY);
  assert.match((await signIn('reader', HOME)).token, /^fh_/);
  s.advance(DAY);
  await signIn('reader', HOME);
  const later = s.now();
  assert.deepEqual(places('reader').map((p) => p.at), [made, later], 'signed in from again, a place is the same note, known from then');

  // No address is kept, only the notes: and one address is another note for another person.
  const all = everything();
  assert.ok(all.includes('reader'), 'everything kept is looked through');
  for (const address of [MADE_AT, HOME]) assert.equal(all.includes(address), false, `${address} is nowhere in the database`);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'other', password: PW }, undefined, HOME)).status, 201);
  const [theirs] = places('other');
  assert.ok(theirs && theirs.note.length >= 40, 'a note of some length');
  assert.equal(places('reader').some((p) => p.note === theirs!.note), false, 'the same address is not the same note for someone else');

  // "Download my data" says when, and not the note.
  const exported = (await s.call('GET', '/v1/account/export', undefined, t)).body;
  assert.deepEqual(exported.signedInFrom, [{ at: made }, { at: later }]);
  for (const p of places('reader')) assert.equal(JSON.stringify(exported).includes(p.note), false, 'the note itself is not handed out');

  // Known for PLACE_DAYS days from the last sign-in there, to the moment.
  const reader = idOf('reader');
  assert.equal(PLACE_DAYS, 30);
  assert.equal(await signedInFrom(s.db, reader, HOME, s.now()), true);
  assert.equal(await signedInFrom(s.db, reader, MADE_AT, s.now()), true, 'and where the account was made: the first note a server makes is found again like every later one');
  assert.equal(await signedInFrom(s.db, reader, '198.51.100.9', s.now()), false, 'somewhere else');
  assert.equal(await signedInFrom(s.db, idOf('other'), MADE_AT, s.now()), false, 'someone else\'s place');
  assert.equal(await signedInFrom(s.db, undefined, HOME, s.now()), false, 'a name that is nobody\'s has no place');
  assert.equal(await signedInFrom(s.db, reader, '', s.now()), false, 'no address is no place');
  s.advance(DAY);
  await signIn('other', HOME);
  const theirsAt = s.now();
  assert.deepEqual(places('other').map((p) => p.at), [theirsAt], 'the place their account was made at, signed in from a day later');
  s.advance((PLACE_DAYS - 1) * DAY);
  assert.equal(await signedInFrom(s.db, reader, HOME, s.now()), true, 'thirty days on, to the moment');
  assert.equal(await signedInFrom(s.db, reader, MADE_AT, s.now()), false, 'the place the account was made at is two days older');
  s.advance(1);
  assert.equal(await signedInFrom(s.db, reader, HOME, s.now()), false, 'and a moment later no longer');
  assert.equal(places('reader').length, 2, 'not known from that moment: the notes themselves go when the server next looks');
  assert.equal((await s.call('GET', '/v1/health')).status, 200);
  assert.deepEqual([places('reader'), places('other').map((p) => p.at)], [[], [theirsAt]], 'looked for as the server is used, at most hourly: what is older than thirty days is gone, and nothing younger');

  // With the account.
  await signIn('reader', HOME);
  assert.equal(places('reader').length, 1);
  assert.equal((await s.call('DELETE', '/v1/account', { password: PW }, t)).status, 204);
  assert.equal((s.db.prepare('SELECT COUNT(*) AS n FROM sign_in_places WHERE user_id = ?').get(reader) as { n: number }).n, 0, 'deleting the account removes its places');
  assert.equal(places('other').length, 1, 'and nobody else\'s');
});

test('sign-in: the days a place stays known are what the documents say', async () => {
  const { PLACE_DAYS } = await import('../src/places.ts');
  const read = (file: string) => readFileSync(new URL(`../../../${file}`, import.meta.url), 'utf8').replace(/\s+/g, ' ');
  assert.ok(read('docs/API.md').includes(`a place its owner signed in from in the last ${PLACE_DAYS} days`), 'docs/API.md, on signing in');
  const how = read('docs/HOW-IT-WORKS.md');
  assert.ok(how.includes(`the last sign-in there, for ${PLACE_DAYS} days after it`), 'docs/HOW-IT-WORKS.md, what is stored about a person');
  assert.ok(how.includes(`is kept for ${PLACE_DAYS} days only`), 'docs/HOW-IT-WORKS.md, on network addresses');
  // (The app's privacy page says the days too: its own test reads them here, apps/app/test/presentation/privacy_test.dart.)
});

test('a device token works in the hoard and nowhere else; a session can do the rest', async () => {
  const s = setup({ admins: ['boss'] });
  const boss = await s.signUp('boss');
  await s.signUp('other');
  const device = (await s.call('POST', '/v1/tokens', { name: 'kobo' }, boss)).body.token as string;
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, device)).status, 200);
  const seen = await s.call('GET', '/v1/account', undefined, device);
  assert.equal(seen.status, 200);
  assert.equal(seen.body.username, 'boss');
  assert.equal('email' in seen.body, false, 'the email address is not a device token\'s to read');
  assert.equal('email' in (await s.call('GET', '/v1/account', undefined, boss)).body, true);
  assert.equal((await s.call('GET', '/v1/account/export', undefined, boss)).status, 200);
  for (const [method, path, body] of [
    ['GET', '/v1/account/export', undefined],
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

test('a session that ran out is not listed or counted as a place signed in, though never presented again', async () => {
  const s = setup();
  const here = await s.signUp();
  await s.call('POST', '/v1/sessions', { username: 'reader', password: PW }); // a browser never used again
  assert.equal((await s.call('GET', '/v1/tokens', undefined, here)).body.sessions.length, 2);
  for (let month = 0; month < 4; month++) {
    s.advance(30 * DAY);
    assert.equal((await s.call('GET', '/v1/account', undefined, here)).status, 200);
  }
  assert.equal((await s.call('GET', '/v1/tokens', undefined, here)).body.sessions.length, 1);
  assert.equal((await s.call('DELETE', '/v1/sessions/others', undefined, here)).body.ended, 0);
  assert.equal((s.db.prepare("SELECT COUNT(*) AS n FROM tokens WHERE kind = 'session'").get() as { n: number }).n, 1);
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

test('changing the password withdraws every device token when asked, and only then', async () => {
  const s = setup();
  const here = await s.signUp();
  const token = async (name: string) => (await s.call('POST', '/v1/tokens', { name }, here)).body.token as string;
  const kobo = await token('kobo');
  const kept = await s.call('POST', '/v1/account/password', { current: PW, password: 'a brand new password' }, here);
  assert.deepEqual([kept.status, kept.body.withdrawn], [200, 0]);
  assert.equal((await s.call('GET', '/v1/library', undefined, kobo)).status, 200, 'not asked: the token keeps working');
  const other = await token('phone');
  const gone = await s.call('POST', '/v1/account/password', { current: 'a brand new password', password: 'yet another password', withdrawTokens: true }, here);
  assert.deepEqual([gone.status, gone.body.withdrawn, gone.body.ended], [200, 2, 0]);
  for (const t of [kobo, other]) assert.equal((await s.call('GET', '/v1/library', undefined, t)).status, 401, 'asked: every token is withdrawn');
  assert.equal((await s.call('GET', '/v1/account', undefined, here)).status, 200, 'the sign-in that changed it stays');
  assert.equal((await s.call('GET', '/v1/tokens', undefined, here)).body.tokens.length, 0);
  const wrong = await s.call('POST', '/v1/account/password', { current: 'wrong password!!', password: 'one more password', withdrawTokens: true }, here);
  assert.equal(wrong.status, 401);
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

test('catalogue: a report that gives no date cannot say a dated fic has moved on; one that never had a date still can', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta({ summary: undefined }) }, t);
  const { updatedAt: _, ...undated } = meta({ chaptersPosted: 99, chaptersPlanned: 99, words: 999_999, complete: true, summary: 'Filled in.' });
  assert.equal((await s.call('POST', '/v1/observations', { works: [undated] }, t)).status, 200);
  const held = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body;
  assert.deepEqual([held.work.chaptersPosted, held.work.chaptersPlanned, held.work.words, held.work.complete], [5, 10, 10_000, false]);
  assert.equal(held.newChapters, 0);
  assert.equal(held.work.meta.summary, 'Filled in.', 'what was not known is still filled in');

  // A fic whose site never gives a date (some forums) is still moved on by what is reported.
  const forum = { site: 'ao3', siteWorkId: '777' };
  const { updatedAt: __, ...noDate } = meta({ ...forum, chaptersPosted: 3 });
  await s.call('PUT', '/v1/library', { work: forum, meta: noDate }, t);
  await s.call('POST', '/v1/observations', { works: [{ ...noDate, chaptersPosted: 4 }] }, t);
  assert.equal((await s.call('GET', '/v1/library/ao3/777', undefined, t)).body.work.chaptersPosted, 4);
});

test('catalogue: a site date may be a day ahead (time zones), not two; a date ahead of today never shuts out a report dated today', async () => {
  const s = setup(); // now: 2026-01-10T00:00Z
  const t = await s.signUp();
  const chapters = async () => (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.chaptersPosted;
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta() }, t);
  assert.equal((await s.call('POST', '/v1/observations', { works: [meta({ updatedAt: '2026-01-12' })] }, t)).status, 400, 'two days ahead');
  assert.equal((await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 1, updatedAt: '2026-01-11' })] }, t)).status, 200, 'a day ahead: a site east of here');
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 6, updatedAt: '2026-01-10' })] }, t);
  assert.equal(await chapters(), 6, 'dated today: not stale');

  // Held from when two days were allowed, or written by hand.
  s.db.prepare("UPDATE works SET site_updated_at = '2026-01-15' WHERE site_work_id = '1234'").run();
  s.advance(86_400_000);
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 7, updatedAt: '2026-01-11' })] }, t);
  assert.equal(await chapters(), 7);
  // Older than today, and than what is held: still stale.
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 2, updatedAt: '2026-01-05' })] }, t);
  assert.equal(await chapters(), 7);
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

test('catalogue: an author named again without their page keeps the page', async () => {
  const s = setup();
  const t = await s.signUp();
  const page = 'https://archiveofourown.org/users/someone/pseuds/someone';
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta({ authors: [{ name: 'someone', url: page }, { name: 'a co-writer' }] }) }, t);
  const authors = async () => (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.meta.authors;
  // An e-reader bridge: names only, and one it has that the site's page did not.
  await s.call('POST', '/v1/observations', { works: [meta({ authors: [{ name: 'someone' }, { name: 'a third' }] })] }, t);
  assert.deepEqual(await authors(), [{ name: 'someone', url: page }, { name: 'a third' }]);
  // A page given is the page: it is never the held one that wins.
  const moved = 'https://archiveofourown.org/users/someone/pseuds/renamed';
  await s.call('POST', '/v1/observations', { works: [meta({ authors: [{ name: 'someone', url: moved }] })] }, t);
  assert.deepEqual(await authors(), [{ name: 'someone', url: moved }]);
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
  assert.throws(() => openDb(path, { told: (line) => assert.fail(line) }), /newer Fic Hoard/);
});

test('a database left at any layout, released or not, is brought up to this one', async () => {
  const { DatabaseSync } = await import('node:sqlite');
  const { MIGRATIONS, keptCopies, openDb } = await import('../src/db.ts');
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
      const db = openDb(path, { told: () => {} });
      assert.equal((db.prepare('PRAGMA user_version').get() as { user_version: number }).user_version, MIGRATIONS.length, `from layout ${from}`);
      // A copy of it as it was is kept for going back.
      const copies = keptCopies(path);
      assert.deepEqual(copies.map((copy) => copy.layout), [from], `from layout ${from}`);
      const copy = new DatabaseSync(copies[0]!.path);
      assert.equal((copy.prepare('PRAGMA user_version').get() as { user_version: number }).user_version, from, `the copy from layout ${from}`);
      assert.equal((copy.prepare('SELECT username FROM users').get() as { username: string }).username, 'reader', `the copy from layout ${from}`);
      copy.close();
      assert.equal((db.prepare('SELECT username FROM users').get() as { username: string }).username, 'reader', `from layout ${from}`);
      assert.equal((db.prepare('PRAGMA foreign_key_check').all() as unknown[]).length, 0, `from layout ${from}`);
      db.close();
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('a database made by each earlier layout\'s own release opens in this one with every row it held', async () => {
  const { DatabaseSync } = await import('node:sqlite');
  const { MIGRATIONS, keptCopies, openDb } = await import('../src/db.ts');
  const { RELEASES } = await import('./dbs/releases.ts');
  const { copyFileSync, mkdtempSync, rmSync } = await import('node:fs');
  const { tmpdir } = await import('node:os');
  const { join } = await import('node:path');
  // (Made again from the fics' details when the rules for names change.)
  const remade = new Set(['work_tags.norm', 'app_state.value', 'names.key', 'names.also']);
  const dir = mkdtempSync(join(tmpdir(), 'fh-released-'));
  try {
    for (const [i, tag] of RELEASES.entries()) {
      const layout = i + 2;
      const path = join(dir, `${tag}.db`);
      copyFileSync(new URL(`./dbs/${tag}.db`, import.meta.url), path);
      const old = new DatabaseSync(path);
      const held = new Map<string, Record<string, unknown>[]>();
      for (const { name } of old.prepare("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'").all() as { name: string }[]) {
        held.set(name, old.prepare(`SELECT * FROM ${name}`).all() as Record<string, unknown>[]);
      }
      old.close();

      const db = openDb(path, { told: () => {} });
      // A copy of it as it was is kept for going back, every row in it, unless it was at this layout.
      const copies = keptCopies(path);
      assert.deepEqual(copies.map((copy) => copy.layout), layout < MIGRATIONS.length ? [layout] : [], tag);
      for (const { path: copyPath } of copies) {
        const copy = new DatabaseSync(copyPath);
        for (const [table, rows] of held) assert.deepEqual(copy.prepare(`SELECT * FROM ${table}`).all(), rows, `${tag}: ${table} in the copy`);
        copy.close();
      }
      for (const [table, rows] of held) {
        assert.ok(rows.length > 0, `${tag}: ${table} has a row to keep`);
        for (const row of rows) {
          const kept = Object.entries(row).filter(([column]) => !remade.has(`${table}.${column}`));
          const found = db.prepare(`SELECT COUNT(*) AS n FROM ${table} WHERE ${kept.map(([column]) => `${column} IS ?`).join(' AND ')}`).get(...kept.map(([, value]) => value as string | number | null)) as { n: number };
          assert.equal(found.n, 1, `${tag}: ${table} ${JSON.stringify(row)} is still there`);
        }
      }
      assert.equal((db.prepare('PRAGMA foreign_key_check').all() as unknown[]).length, 0, tag);
      db.close();
    }
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('the migrations already released are never changed: a database made by them would not be what they now say', async () => {
  const { MIGRATIONS } = await import('../src/db.ts');
  const { createHash } = await import('node:crypto');
  // As released in 0.22.0. A new migration is added after these; these stay as they are.
  const released = ['26881d5b88d6a916', 'a5f5e31d5da89a37', 'c637e1989c0984de', '00e9cc20c8822c56', '14bb97e718b80f80', '90120e5bf29e6845', '1187def62c078ebf', '7406618b5bb8e089', '2536c012f54277b3'];
  assert.deepEqual(
    MIGRATIONS.slice(0, released.length).map((sql) => createHash('sha256').update(sql).digest('hex').slice(0, 16)),
    released,
  );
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

test('a password is hashed at today\'s cost; one hashed at an older cost is hashed again when it is next given, and still signs in', async () => {
  const s = setup();
  await s.signUp('fresh');
  const cost = (name: string) => (s.db.prepare('SELECT pw_hash FROM users WHERE username = ?').get(name) as { pw_hash: string }).pw_hash.split('$').slice(1, 4).map(Number);
  assert.deepEqual(cost('fresh'), [SCRYPT.N, SCRYPT.r, SCRYPT.p]);
  assert.ok(SCRYPT.N * SCRYPT.p >= 2 ** 14 * 5, 'no weaker than OWASP\'s minimum');

  // An account from before: its hash made the old way.
  const salt = randomBytes(16);
  const old = `scrypt$16384$8$1$${salt.toString('base64')}$${scryptSync(PW, salt, 64, { N: 16384, r: 8, p: 1 }).toString('base64')}`;
  s.db.prepare('INSERT INTO users (username, pw_hash, created_at) VALUES (?, ?, ?)').run('older', old, '2025-01-01T00:00:00Z');
  assert.equal((await s.call('POST', '/v1/sessions', { username: 'older', password: 'not the password' })).status, 401);
  assert.deepEqual(cost('older'), [16384, 8, 1], 'a wrong password changes nothing');
  assert.equal((await s.call('POST', '/v1/sessions', { username: 'older', password: PW })).status, 201);
  assert.deepEqual(cost('older'), [SCRYPT.N, SCRYPT.r, SCRYPT.p]);
  assert.equal((await s.call('POST', '/v1/sessions', { username: 'older', password: PW })).status, 201, 'and the new hash signs in');
});

test('while a password is being checked, the server goes on answering everyone else', async () => {
  const s = setup();
  await s.signUp();
  // Every turn the one thread takes for something else while the password is worked out: done on
  // that thread, the whole of it is one turn, and everyone else waits it out.
  let finished = false;
  let turns = 0;
  const signingIn = s.call('POST', '/v1/sessions', { username: 'reader', password: PW }).then((r) => {
    finished = true;
    return r.status;
  });
  while (!finished) {
    await new Promise((turn) => setImmediate(turn));
    turns++;
  }
  assert.equal(await signingIn, 201);
  assert.ok(turns > 50, `${turns} turns for everyone else while it was worked out`);
});

test('a fic\'s details sent to mislead can be forgotten by the people who run the server, and are filled in afresh with no false news', async () => {
  const s = setup({ admins: ['boss'] });
  const boss = await s.signUp('boss');
  const t = await s.signUp('reader');
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta() }, t);
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 3 }, t)).status, 200);
  await s.call('POST', '/v1/observations', { works: [meta({ title: 'POISONED', chaptersPosted: 99, tags: ['spam'], updatedAt: '2026-01-10' })] }, t);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.newChapters, 94);

  assert.equal((await s.call('POST', '/v1/admin/works/ao3/1234/reset', undefined, t)).status, 403, 'not for a reader');
  assert.equal((await s.call('POST', '/v1/admin/works/ao3/999/reset', undefined, boss)).status, 404);
  assert.equal((await s.call('POST', '/v1/admin/works/ao3/1234/reset', undefined, boss)).status, 200);
  assert.equal((s.db.prepare("SELECT COUNT(*) AS n FROM work_tags WHERE tag = 'spam'").get() as { n: number }).n, 0);

  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 6, updatedAt: '2026-01-09' })] }, t);
  const now = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body;
  assert.deepEqual([now.work.title, now.work.chaptersPosted, now.newChapters, now.lastChapter, now.status], ['An Invented Title', 6, 0, 3, 'reading']);
});

test('each account has its share: a flood of writes or costly searches from one is refused for a minute, and no one else is held up', async () => {
  const s = setup();
  const flood = await s.signUp('flood');
  const other = await s.signUp('other');
  let status = 200;
  let sent = 0;
  while (status !== 429 && sent < 1000) {
    status = (await s.call('POST', '/v1/observations', { works: [meta({ siteWorkId: String(10_000 + sent) })] }, flood)).status;
    sent++;
  }
  assert.equal(status, 429, 'refused at last');
  assert.ok(sent > 200, `not before a reader could need: ${sent}`);
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, other)).status, 200, 'another account writes on');
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, flood)).status, 429, 'every write of that account');
  // Every write that counts towards the share, whichever it is.
  for (const [method, path, body] of [
    ['POST', '/v1/library/import', { works: [{ url: 'https://archiveofourown.org/works/1234' }] }],
    ['PUT', '/v1/library/ao3/1234/place', { chapter: 1, fraction: 0.5 }],
    ['POST', '/v1/progress', { work: AO3, fraction: 0.5 }],
    ['POST', '/v1/observations', { works: [meta()] }],
    ['PUT', '/v1/signals/ao3/1234', { hidden: true }],
    ['POST', '/v1/saved-searches', { name: 'Fluff', sort: 'title' }],
    ['DELETE', '/v1/saved-searches', { name: 'Fluff' }],
    ['POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [], whole: false }],
    ['PUT', '/v1/names/ffn/choices', { page: '/cartoon/Owl-House/', languages: [], characters: [] }],
  ] as const) {
    assert.equal((await s.call(method, path, body, flood)).status, 429, `${method} ${path}`);
  }
  s.advance(61_000);
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, flood)).status, 200, 'a minute later');

  let searched = 0;
  for (status = 200; status !== 429 && searched < 500; searched++) {
    status = (await s.call('GET', '/v1/discover/search?q=x', undefined, flood)).status;
  }
  assert.equal(status, 429);
  assert.ok(searched > 50, `${searched}`);
  assert.equal((await s.call('GET', '/v1/names/ffn/fandom?name=Owl&sections=cartoon', undefined, flood)).status, 429, "asking where a FanFiction.Net fandom is too");
  assert.equal((await s.call('GET', '/v1/discover/search?q=x', undefined, other)).status, 200);
});
