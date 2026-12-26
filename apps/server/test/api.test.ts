import assert from 'node:assert/strict';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { brotliDecompressSync } from 'node:zlib';
import { createApp, signupFromEnv } from '../src/app.ts';
import type { SignupMode } from '../src/app.ts';
import { createInvite } from '../src/auth.ts';
import { openDb } from '../src/db.ts';
import { loadWeb } from '../src/static.ts';

/** A fresh in-memory server with a controllable clock. */
function setup(opts: { signup?: SignupMode; admins?: string[]; invitesPerUser?: number } = {}) {
  let t = Date.parse('2026-01-10T00:00:00Z'); // after every date the sample fics carry: a date still to come is refused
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
  const signUp = async (username = 'reader') => (await call('POST', '/v1/accounts', { username, password: 'correct horse battery' })).body.token as string;
  return { call, signUp, db, advance: (ms: number) => { t += ms; } };
}

const AO3 = { site: 'ao3', siteWorkId: '1234' };
const meta = (over: Record<string, unknown> = {}) => ({
  ...AO3, title: 'An Invented Title', authors: [{ name: 'someone' }], fandoms: ['Example Fandom'], tags: ['Slow Burn'],
  words: 10_000, chaptersPosted: 5, chaptersPlanned: null, complete: false, updatedAt: '2026-01-01', ...over,
});

test('accounts: sign up, sign in, sign out; bad input is refused', async () => {
  const s = setup();
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'ab', password: 'correct horse battery' })).status, 400);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'reader', password: 'short' })).status, 400);
  const up = await s.call('POST', '/v1/accounts', { username: 'Reader', password: 'correct horse battery' });
  assert.equal(up.status, 201);
  assert.match(up.body.token, /^fh_/);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'reader', password: 'correct horse battery' })).status, 409, 'usernames are case-insensitive');

  assert.equal((await s.call('POST', '/v1/sessions', { username: 'reader', password: 'wrong wrong wrong' })).status, 401);
  const login = await s.call('POST', '/v1/sessions', { username: 'reader', password: 'correct horse battery' });
  assert.equal(login.status, 201);
  assert.equal((await s.call('GET', '/v1/account', undefined, login.body.token)).body.username, 'Reader');
  assert.equal((await s.call('DELETE', '/v1/sessions/current', undefined, login.body.token)).status, 204);
  assert.equal((await s.call('GET', '/v1/account', undefined, login.body.token)).status, 401);
  assert.equal((await s.call('GET', '/v1/account')).status, 401);
});

test('accounts: sign-in attempts are rate limited; sign-up can be closed', async () => {
  const s = setup();
  await s.signUp();
  let last = 0;
  for (let i = 0; i < 12; i++) last = (await s.call('POST', '/v1/sessions', { username: 'reader', password: 'nope nope nope' })).status;
  assert.equal(last, 429);
  assert.equal((await setup({ signup: 'closed' }).call('POST', '/v1/accounts', { username: 'reader', password: 'correct horse battery' })).status, 403);
});

test('accounts: invite-only sign-up takes each code once and keeps nothing on a bad code', async () => {
  const s = setup({ signup: 'invite' });
  const code = createInvite(s.db, 'test', '2026-01-01T00:00:00.000Z');
  const acct = (invite?: string) => s.call('POST', '/v1/accounts', { username: 'reader', password: 'correct horse battery', invite });
  assert.equal((await acct()).status, 400, 'a code is required');
  assert.equal((await acct('hoard-not-a-code')).status, 403);
  assert.equal((await acct(` ${code} `)).status, 201, 'the bad attempts did not take the username');
  const second = await s.call('POST', '/v1/accounts', { username: 'other', password: 'correct horse battery', invite: code });
  assert.equal(second.status, 403, 'a code works once');
  assert.equal((await s.call('GET', '/v1/health')).body.signup, 'invite');
});

test('invites: only the people who run the server can create, list and withdraw them', async () => {
  const s = setup({ signup: 'invite', admins: ['Boss'] });
  const first = createInvite(s.db, null, '2026-01-01T00:00:00.000Z');
  const boss = (await s.call('POST', '/v1/accounts', { username: 'boss', password: 'correct horse battery', invite: first })).body.token;
  assert.equal((await s.call('GET', '/v1/account', undefined, boss)).body.admin, true);

  const made = await s.call('POST', '/v1/invites', { note: 'for a friend' }, boss);
  assert.equal(made.status, 201);
  const friend = await s.call('POST', '/v1/accounts', { username: 'friend', password: 'correct horse battery', invite: made.body.code });
  assert.equal(friend.status, 201);
  assert.equal((await s.call('GET', '/v1/account', undefined, friend.body.token)).body.admin, false);
  assert.equal((await s.call('POST', '/v1/invites', {}, friend.body.token)).status, 403);
  assert.deepEqual((await s.call('GET', '/v1/invites', undefined, friend.body.token)).body.invites, [], 'others see only invites they made');

  const spare = await s.call('POST', '/v1/invites', {}, boss);
  const list = (await s.call('GET', '/v1/invites', undefined, boss)).body.invites;
  assert.deepEqual(list.map((i: { note: string | null; used: boolean }) => [i.note, i.used]), [[null, false], ['for a friend', true], [null, true]]);
  assert.equal(JSON.stringify(list).includes(spare.body.code), false, 'codes are shown once');
  assert.equal((await s.call('DELETE', `/v1/invites/${list[1].id}`, undefined, boss)).status, 404, 'a used invite stays on record');
  assert.equal((await s.call('DELETE', `/v1/invites/${list[0].id}`, undefined, boss)).status, 204);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'late', password: 'correct horse battery', invite: spare.body.code })).status, 403);
});

test('invites: other accounts can be given a small allowance, and manage only their own', async () => {
  const s = setup({ signup: 'invite', admins: ['boss'], invitesPerUser: 1 });
  const boss = (await s.call('POST', '/v1/accounts', { username: 'boss', password: 'correct horse battery', invite: createInvite(s.db, null, '2026-01-01T00:00:00.000Z') })).body.token;
  const amyCode = (await s.call('POST', '/v1/invites', {}, boss)).body.code;
  const amy = (await s.call('POST', '/v1/accounts', { username: 'amy', password: 'correct horse battery', invite: amyCode })).body.token;
  assert.equal((await s.call('GET', '/v1/account', undefined, amy)).body.invitesLeft, 1);
  assert.equal((await s.call('GET', '/v1/account', undefined, boss)).body.invitesLeft, null);
  const mine = await s.call('POST', '/v1/invites', { note: 'for ben' }, amy);
  assert.equal(mine.status, 201);
  assert.equal((await s.call('POST', '/v1/invites', {}, amy)).status, 403, 'the allowance is used up');
  assert.deepEqual((await s.call('GET', '/v1/invites', undefined, amy)).body.invites.map((i: { note: string; by: string }) => [i.note, i.by]), [['for ben', 'amy']]);
  const bossList = (await s.call('GET', '/v1/invites', undefined, boss)).body.invites;
  assert.equal(bossList.length, 3, 'the people who run the server see every invite');
  assert.equal((await s.call('DELETE', `/v1/invites/${bossList.find((i: { by: string | null }) => i.by === 'boss').id}`, undefined, amy)).status, 404, 'nobody can withdraw an invite they did not make');
});

test('people: suspending ends access at once and can be undone; signing out everywhere', async () => {
  const s = setup({ admins: ['boss'] });
  const boss = await s.signUp('boss');
  const amy = await s.signUp('amy');
  const device = (await s.call('POST', '/v1/tokens', { name: 'bridge' }, amy)).body.token;
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, meta: meta() }, amy);

  assert.equal((await s.call('GET', '/v1/admin/people', undefined, amy)).status, 403);
  const people = (await s.call('GET', '/v1/admin/people', undefined, boss)).body.people;
  assert.deepEqual(people.map((p: { username: string; admin: boolean; suspended: boolean; invited: number }) => [p.username, p.admin, p.suspended, p.invited]), [['boss', true, false, 0], ['amy', false, false, 0]]);
  assert.equal(JSON.stringify(people).includes('Invented Title'), false, 'the list says nothing about what anyone reads');

  assert.equal((await s.call('POST', '/v1/admin/people/amy/suspend', {}, boss)).body.suspended, true);
  assert.equal((await s.call('GET', '/v1/library', undefined, amy)).status, 401);
  assert.equal((await s.call('GET', '/v1/library', undefined, device)).status, 401, 'device tokens stop too');
  const refused = await s.call('POST', '/v1/sessions', { username: 'amy', password: 'correct horse battery' });
  assert.deepEqual([refused.status, refused.body.error.code], [403, 'suspended']);

  await s.call('POST', '/v1/admin/people/amy/suspend', { suspended: false }, boss);
  const back = (await s.call('POST', '/v1/sessions', { username: 'amy', password: 'correct horse battery' })).body.token;
  assert.equal((await s.call('GET', '/v1/library', undefined, back)).body.entries.length, 1, 'nothing was lost while suspended');

  const second = (await s.call('POST', '/v1/sessions', { username: 'amy', password: 'correct horse battery' })).body.token;
  assert.deepEqual((await s.call('DELETE', '/v1/sessions/others', undefined, second)).body, { ended: 1 });
  assert.equal((await s.call('GET', '/v1/account', undefined, back)).status, 401);
  assert.equal((await s.call('GET', '/v1/account', undefined, second)).status, 200);
  assert.equal((await s.call('POST', '/v1/admin/people/amy/sign-out', {}, boss)).body.ended, 1);
  assert.equal((await s.call('GET', '/v1/account', undefined, second)).status, 401);

  assert.equal((await s.call('POST', '/v1/admin/people/boss/suspend', {}, boss)).status, 403, 'not on yourself');
  assert.equal((await s.call('DELETE', '/v1/admin/people/nobody', undefined, boss)).status, 404);
});

test('people: an account can be erased alone, or with everyone it let in', async () => {
  const s = setup({ signup: 'invite', admins: ['boss'], invitesPerUser: 5 });
  const join = async (username: string, inviter: string | null) => {
    const code = inviter ? (await s.call('POST', '/v1/invites', {}, inviter)).body.code : createInvite(s.db, null, '2026-01-01T00:00:00.000Z');
    return (await s.call('POST', '/v1/accounts', { username, password: 'correct horse battery', invite: code })).body.token as string;
  };
  const boss = await join('boss', null);
  const amy = await join('amy', boss);
  const ben = await join('ben', amy);
  const cat = await join('cat', ben);
  const dan = await join('dan', boss);
  await s.call('POST', '/v1/invites', { note: 'spare' }, amy);
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, meta: meta() }, cat);

  const tree = (await s.call('GET', '/v1/admin/people', undefined, boss)).body.people;
  assert.deepEqual(tree.map((p: { username: string; invitedBy: string | null; invited: number }) => [p.username, p.invitedBy, p.invited]),
    [['boss', null, 4], ['amy', 'boss', 2], ['ben', 'amy', 1], ['cat', 'ben', 0], ['dan', 'boss', 0]]);

  // Alone: the people they invited stay.
  assert.deepEqual((await s.call('DELETE', '/v1/admin/people/cat', undefined, boss)).body.deleted, ['cat']);
  assert.equal((await s.call('GET', '/v1/account', undefined, cat)).status, 401);
  assert.equal((await s.call('GET', '/v1/account', undefined, ben)).status, 200);

  // With everyone they let in: amy, ben, and amy's unused invite; dan and the catalogue are untouched.
  assert.deepEqual((await s.call('DELETE', '/v1/admin/people/amy?invited=1', undefined, boss)).body.deleted, ['amy', 'ben']);
  assert.equal((await s.call('GET', '/v1/account', undefined, ben)).status, 401);
  assert.equal((await s.call('GET', '/v1/account', undefined, dan)).status, 200);
  assert.deepEqual((await s.call('GET', '/v1/invites', undefined, boss)).body.invites.filter((i: { used: boolean }) => !i.used), [], 'unused invites they made are withdrawn');
  assert.equal((await s.call('PUT', '/v1/library', { work: AO3 }, dan)).body.work.title, 'An Invented Title', 'fic details are not personal data and stay');
});

test('api tokens: a device token works and can be revoked', async () => {
  const s = setup();
  const session = await s.signUp();
  const made = await s.call('POST', '/v1/tokens', { name: 'kobo bridge' }, session);
  assert.equal(made.status, 201);
  assert.equal((await s.call('GET', '/v1/library', undefined, made.body.token)).status, 200);
  const listed = await s.call('GET', '/v1/tokens', undefined, session);
  assert.deepEqual(listed.body.tokens.map((t: { name: string }) => t.name), ['kobo bridge']);
  assert.equal(JSON.stringify(listed.body).includes(made.body.token), false, 'tokens are never shown again');
  assert.equal((await s.call('DELETE', `/v1/tokens/${made.body.id}`, undefined, session)).status, 204);
  assert.equal((await s.call('GET', '/v1/library', undefined, made.body.token)).status, 401);
});

test('library: add by URL, set status, rate privately, remove', async () => {
  const s = setup();
  const t = await s.signUp();
  const add = await s.call('PUT', '/v1/library', { work: { url: 'https://archiveofourown.org/works/1234/chapters/9' }, status: 'waiting' }, t);
  assert.equal(add.status, 200);
  assert.equal(add.body.work.url, 'https://archiveofourown.org/works/1234');
  assert.equal(add.body.work.observedAt, null, 'nothing is known about the work until someone observes it');
  assert.equal((await s.call('PUT', '/v1/library', { work: { url: 'https://example.org/works/1' } }, t)).status, 400);

  const patched = await s.call('PATCH', '/v1/library/ao3/1234', { status: 'reading', rating: 4, note: 'mine' }, t);
  assert.equal(patched.body.rating, 4);
  assert.equal(patched.body.startedAt, '2026-01-10T00:00:00.000Z');
  assert.equal((await s.call('PATCH', '/v1/library/ao3/1234', { rating: 9 }, t)).status, 400);

  // Another reader sees neither the entry nor the rating.
  const other = await s.signUp('other');
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, other)).status, 404);

  assert.equal((await s.call('DELETE', '/v1/library/ao3/1234', undefined, t)).status, 204);
  assert.equal((await s.call('GET', '/v1/library', undefined, t)).body.entries.length, 0);
});

test('import: many fics at once, from links or from another tracker; nothing already hoarded is touched', async () => {
  const s = setup();
  const t = await s.signUp();
  // One fic is already in the hoard, part-way read, rated.
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 3, meta: meta() }, t);
  await s.call('PATCH', '/v1/library/ao3/1234', { rating: 5 }, t);

  // A list of links, as found in any file: fic pages, the same fic twice, and a link to somewhere else.
  const links = await s.call('POST', '/v1/library/import', {
    status: 'to_read',
    works: [
      { work: { url: 'https://archiveofourown.org/works/1234/chapters/1' } },
      { work: { url: 'https://archiveofourown.org/works/2000' } },
      { work: { url: 'https://archiveofourown.org/works/2000/chapters/77#workskin' } },
      { work: { url: 'https://www.fanfiction.net/s/3000/1/A-Story' } },
      { work: { url: 'https://example.org/not-a-fic' } },
    ],
  }, t);
  assert.equal(links.status, 200);
  assert.deepEqual(links.body, { added: 2, already: 1, unsupported: ['https://example.org/not-a-fic'], unsupportedCount: 1 });
  const mine = async () => Object.fromEntries(((await s.call('GET', '/v1/library', undefined, t)).body.entries as any[]).map((e) => [`${e.work.site}:${e.work.siteWorkId}`, e]));
  let now = await mine();
  assert.deepEqual([now['ao3:2000'].status, now['ffn:3000'].status], ['to_read', 'to_read']);
  assert.deepEqual([now['ao3:1234'].status, now['ao3:1234'].lastChapter, now['ao3:1234'].rating], ['reading', 3, 5], 'the fic already hoarded is exactly as it was');

  // Asked first what an import would do: it says, and does nothing.
  const dry = await s.call('POST', '/v1/library/import', { dryRun: true, works: [{ work: { url: 'https://archiveofourown.org/works/1234' } }, { work: { url: 'https://archiveofourown.org/works/5000' } }, { work: { url: 'https://archiveofourown.org/works/5000/chapters/2' } }, { work: { url: 'mailto:someone' } }] }, t);
  assert.deepEqual(dry.body, { new: ['ao3:5000'], have: ['ao3:1234'], unsupported: ['mailto:someone'], unsupportedCount: 1 });
  assert.equal((await s.call('GET', '/v1/library/ao3/5000', undefined, t)).status, 404);

  // What another tracker knew: shelf, chapter reached, rating, note, and what describes the fic.
  const rich = await s.call('POST', '/v1/library/import', {
    works: [
      { work: { site: 'ao3', siteWorkId: '4000' }, status: 'waiting', chapter: 7, rating: 4, note: 'from before', meta: meta({ siteWorkId: '4000', title: 'Brought Along', chaptersPosted: 9 }) },
      { work: { site: 'ao3', siteWorkId: '4001' }, status: 'finished', meta: meta({ siteWorkId: '4001', chaptersPosted: 2, complete: true }) },
      { work: { site: 'ao3', siteWorkId: '4002' }, chapter: 1, meta: { title: 7 } },
      { work: { site: 'ao3', siteWorkId: '1234' }, status: 'dropped', chapter: 1, rating: 1 },
    ],
  }, t);
  assert.deepEqual([rich.body.added, rich.body.already], [3, 1]);
  now = await mine();
  assert.deepEqual([now['ao3:4000'].status, now['ao3:4000'].lastChapter, now['ao3:4000'].rating, now['ao3:4000'].note, now['ao3:4000'].work.title], ['waiting', 7, 4, 'from before', 'Brought Along']);
  assert.deepEqual([now['ao3:4001'].status, now['ao3:4001'].lastChapter], ['finished', 2], 'Finished means all of it has been read');
  assert.deepEqual([now['ao3:4002'].status, now['ao3:4002'].lastChapter], ['reading', 1], 'a fic described badly is still imported, by its link');
  assert.deepEqual([now['ao3:1234'].status, now['ao3:1234'].lastChapter, now['ao3:1234'].rating], ['reading', 3, 5]);
  // An import is the reader's own: nobody else's hoard grows.
  const other = await s.signUp('other');
  assert.equal((await s.call('GET', '/v1/library', undefined, other)).body.entries.length, 0);

  // Bad input.
  assert.equal((await s.call('POST', '/v1/library/import', { works: [] }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/library/import', { works: Array.from({ length: 501 }, () => ({ work: { url: 'https://archiveofourown.org/works/1' } })) }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/library/import', { works: [{ work: { url: 'https://archiveofourown.org/works/1' }, status: 'nowhere' }] }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/library/import', { works: ['https://archiveofourown.org/works/1'] }, t)).status, 400);
});

test('library lookup: which of the works on a page are mine', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, meta: meta() }, t);
  const r = await s.call('POST', '/v1/library/lookup', { works: [AO3, { site: 'ao3', siteWorkId: '999' }, { url: 'https://www.fanfiction.net/s/5/1/' }] }, t);
  assert.deepEqual(r.body.entries.map((e: { work: { siteWorkId: string }; lastChapter: number }) => [e.work.siteWorkId, e.lastChapter]), [['1234', 2]]);
  assert.equal((await s.call('POST', '/v1/library/lookup', { works: 'x' }, t)).status, 400);
});

test('library: the Finished shelf means all of it has been read', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, status: 'to_read', meta: meta() }, t);
  const done = await s.call('PATCH', '/v1/library/ao3/1234', { status: 'finished' }, t);
  assert.deepEqual([done.body.lastChapter, done.body.unreadChapters, done.body.finishedAt !== null], [5, 0, true]);
  const again = await s.call('PATCH', '/v1/library/ao3/1234', { status: 'reading' }, t);
  assert.deepEqual([again.body.lastChapter, again.body.finishedAt], [5, null], 'moving it back keeps the position');
});

test('progress: forward only, idempotent, adds the work, finishes a complete work', async () => {
  const s = setup();
  const t = await s.signUp();
  const first = await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, meta: meta(), client: 'browser' }, t);
  assert.equal(first.status, 200);
  assert.deepEqual([first.body.moved, first.body.status, first.body.lastChapter, first.body.unreadChapters], [true, 'reading', 2, 3]);
  assert.equal(first.body.work.readUrl, 'https://archiveofourown.org/works/1234/navigate#chapter-3');

  const again = await s.call('POST', '/v1/progress', { work: AO3, chapter: 2 }, t);
  assert.equal(again.body.moved, false, 'the same report twice changes nothing');
  const stale = await s.call('POST', '/v1/progress', { work: AO3, chapter: 1 }, t);
  assert.deepEqual([stale.body.moved, stale.body.lastChapter], [false, 2], 'a late device cannot rewind');

  // The work finishes at 6 chapters; reaching the end marks it finished.
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 6, chaptersPlanned: 6, complete: true, words: 12_500, updatedAt: '2026-01-05' })] }, t);
  const end = await s.call('POST', '/v1/progress', { work: AO3, chapter: 6 }, t);
  assert.deepEqual([end.body.status, end.body.unreadChapters, end.body.finishedAt !== null], ['finished', 0, true]);

  const reread = await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, reread: true }, t);
  assert.deepEqual([reread.body.moved, reread.body.status, reread.body.lastChapter], [true, 'reading', 1]);

  const exported = await s.call('GET', '/v1/account/export', undefined, t);
  assert.deepEqual(exported.body.reads.map((r: { fromChapter: number; toChapter: number }) => [r.fromChapter, r.toChapter]), [[0, 2], [2, 6], [6, 1]]);
});

test('progress told late: a re-read from before the last progress is ignored; ifHoarded never adds a fic', async () => {
  const s = setup();
  const t = await s.signUp();
  const hourAgo = '2026-01-09T23:00:00.000Z'; // an hour before the test's clock
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 3, meta: meta() }, t);
  const late = await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, reread: true, at: hourAgo }, t);
  assert.deepEqual([late.body.moved, late.body.lastChapter], [false, 3], 'an Undo from an hour ago does not undo reading since');
  const lateForward = await s.call('POST', '/v1/progress', { work: AO3, chapter: 4, at: hourAgo }, t);
  assert.deepEqual([lateForward.body.moved, lateForward.body.lastChapter], [true, 4]);
  assert.ok(lateForward.body.progressAt > hourAgo, 'the newest reading time stays');
  const now = await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, reread: true }, t);
  assert.deepEqual([now.body.moved, now.body.lastChapter], [true, 1]);

  await s.call('DELETE', '/v1/library/ao3/1234', undefined, t);
  const gone = await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, ifHoarded: true }, t);
  assert.equal(gone.status, 404);
  assert.equal((await s.call('GET', '/v1/library', undefined, t)).body.entries.length, 0, 'not hoarded again');
});

test('progress: an e-reader reports a fraction of its own copy', async () => {
  const s = setup();
  const t = await s.signUp();
  // Unknown work and no chapter count: a bare fraction cannot be placed.
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, fraction: 0.5 }, t)).status, 400);
  // The copy on the device has 4 chapters; the site now has 5.
  await s.call('POST', '/v1/observations', { works: [meta()] }, t);
  const half = await s.call('POST', '/v1/progress', { work: AO3, fraction: 0.5, chaptersInCopy: 4, client: 'kobo-bridge' }, t);
  assert.deepEqual([half.body.lastChapter, half.body.unreadChapters], [2, 3]);
  const done = await s.call('POST', '/v1/progress', { work: AO3, fraction: 0.998, chaptersInCopy: 4 }, t);
  assert.deepEqual([done.body.lastChapter, done.body.status, done.body.unreadChapters], [4, 'reading', 1], 'finishing an old copy is not finishing the work');
  // Without chaptersInCopy the fraction is taken against the site's count.
  const full = await s.call('POST', '/v1/progress', { work: AO3, fraction: 1 }, t);
  assert.equal(full.body.lastChapter, 5);
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, fraction: 1.5 }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 9, chaptersInCopy: 4 }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3 }, t)).status, 400);
});

test('place: where the reader stopped inside a chapter is kept until that chapter is read', async () => {
  const s = setup();
  const token = await s.signUp();
  const place = (body: unknown, as = token) => s.call('PUT', '/v1/library/ao3/1234/place', body, as);

  // Nothing is kept for a fic that is not in the hoard.
  assert.equal((await place({ chapter: 1, fraction: 0.2 })).status, 404);
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, meta: meta() }, token);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, token)).body.place, null);

  // Part-way through chapter 3.
  const set = await place({ chapter: 3, fraction: 0.2 });
  assert.equal(set.status, 200);
  assert.deepEqual({ chapter: set.body.place.chapter, fraction: set.body.place.fraction }, { chapter: 3, fraction: 0.2 });
  assert.equal(set.body.lastChapter, 2, 'a place is not progress: no chapter is marked read by it');
  // Scrolling back is as real as scrolling on: the newest report wins.
  s.advance(60_000);
  assert.equal((await place({ chapter: 3, fraction: 0.1 })).body.place.fraction, 0.1);
  // ... but a report from before, sent late by a device that was offline, does not undo it.
  assert.equal((await place({ chapter: 3, fraction: 0.9, at: '2026-01-10T00:00:30Z' })).body.place.fraction, 0.1);
  // It is in the hoard as listed, in a lookup, and in the export.
  assert.equal((await s.call('GET', '/v1/library', undefined, token)).body.entries[0].place.fraction, 0.1);
  assert.equal((await s.call('POST', '/v1/library/lookup', { works: [AO3] }, token)).body.entries[0].place.chapter, 3);
  assert.equal((await s.call('GET', '/v1/account/export', undefined, token)).body.library[0].place.fraction, 0.1);

  // A place in a chapter already read is not kept.
  assert.equal((await place({ chapter: 2, fraction: 0.5 })).body.place.chapter, 3);
  // Bad input.
  assert.equal((await place({ chapter: 3 })).status, 400);
  assert.equal((await place({ chapter: 3, fraction: 1.5 })).status, 400);
  assert.equal((await place({ chapter: 0, fraction: 0.5 })).status, 400);
  assert.equal((await place({ fraction: 0.5 })).status, 400);
  // It is one reader's own: somebody else has no place in this fic, and cannot set this reader's.
  const other = await s.signUp('other');
  assert.equal((await place({ chapter: 3, fraction: 0.7 }, other)).status, 404);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, token)).body.place.fraction, 0.1);

  // Reading the chapter to its end takes the place away; so does reading past it.
  const read = await s.call('POST', '/v1/progress', { work: AO3, chapter: 3 }, token);
  assert.equal(read.body.place, null);
  await place({ chapter: 4, fraction: 0.4 });
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 5 }, token)).body.place, null);
  // Going back to re-read does not bring an old place back.
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, reread: true }, token)).body.place, null);
});

test('progress: metadata for a different work is refused; event times cannot be in the future', async () => {
  const s = setup();
  const t = await s.signUp();
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, meta: meta({ siteWorkId: '999' }) }, t)).status, 400);
  const r = await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, at: '2030-01-01T00:00:00Z' }, t);
  assert.equal(r.body.progressAt, '2026-01-10T00:00:00.000Z');
});

test('updates: new chapters and completion are announced once, with unread words', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 5, meta: meta() }, t);
  assert.equal((await s.call('GET', '/v1/updates', undefined, t)).body.updates.length, 0, 'caught up: nothing to announce');

  s.advance(86_400_000);
  // Someone else's browsing reports two new chapters.
  const other = await s.signUp('other');
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 7, words: 16_000, updatedAt: '2026-01-02' })] }, other);
  const up = (await s.call('GET', '/v1/updates', undefined, t)).body.updates;
  assert.equal(up.length, 1);
  assert.deepEqual([up[0].newChapters, up[0].newWords, up[0].unreadChapters, up[0].unreadWords, up[0].newlyComplete], [2, 6000, 2, 6000, false]);

  assert.equal((await s.call('POST', '/v1/updates/seen', { works: [AO3] }, t)).status, 204);
  assert.equal((await s.call('GET', '/v1/updates', undefined, t)).body.updates.length, 0);
  const entry = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body;
  assert.deepEqual([entry.newChapters, entry.unreadChapters], [0, 2], 'acknowledged, but still unread');

  // "Tell me when it's finished": a waiting entry is announced when the work completes.
  await s.call('PATCH', '/v1/library/ao3/1234', { status: 'waiting' }, t);
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 7, chaptersPlanned: 7, complete: true, words: 16_000, updatedAt: '2026-01-03' })] }, other);
  const done = (await s.call('GET', '/v1/updates', undefined, t)).body.updates;
  assert.deepEqual([done.length, done[0].newlyComplete, done[0].newChapters], [1, true, 0]);
  await s.call('POST', '/v1/updates/seen', {}, t);
  assert.equal((await s.call('GET', '/v1/updates', undefined, t)).body.updates.length, 0);
});

test('updates: first details for a fic added by link are not announced as new chapters', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, status: 'waiting' }, t);
  await s.call('POST', '/v1/observations', { works: [meta()] }, t);
  assert.equal((await s.call('GET', '/v1/updates', undefined, t)).body.updates.length, 0);
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 6, updatedAt: '2026-01-02' })] }, t);
  const up = (await s.call('GET', '/v1/updates', undefined, t)).body.updates;
  assert.deepEqual([up.length, up[0].newChapters], [1, 1]);
});

test('catalogue: a stale cached page does not overwrite newer data; deleted chapters are accepted', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta({ chaptersPosted: 7, updatedAt: '2026-01-05' }) }, t);
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 5, updatedAt: '2026-01-01' })] }, t);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.chaptersPosted, 7);
  await s.call('POST', '/v1/observations', { works: [meta({ chaptersPosted: 6, updatedAt: '2026-01-05' })] }, t);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.chaptersPosted, 6);
});

test('observations: only known fields are kept; the summary is one of them, fic text is not', async () => {
  const s = setup();
  const t = await s.signUp();
  const r = await s.call('POST', '/v1/observations', { works: [{ ...meta(), summary: 'author text', body: 'fic text' }] }, t);
  assert.deepEqual(r.body, { accepted: 1 });
  await s.call('PUT', '/v1/library', { work: AO3 }, t);
  const stored = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.meta;
  assert.equal('body' in stored, false);
  assert.equal(stored.summary, 'author text');
  await s.call('POST', '/v1/observations', { works: [meta()] }, t);
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.meta.summary, 'author text', 'a later report without a summary does not erase it');
  assert.equal((await s.call('POST', '/v1/observations', { works: [{ ...meta(), summary: 'x'.repeat(5001) }] }, t)).status, 400);
  assert.equal(stored.title, 'An Invented Title');
  assert.equal((await s.call('POST', '/v1/observations', { works: [] }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/observations', { works: [{ ...meta(), title: '' }] }, t)).status, 400);
});

test('reading log: a reader’s own moves in the order told, and since when; gone with the fic, and nobody else’s', async () => {
  const s = setup();
  const t = await s.signUp();
  const other = await s.signUp('second');
  assert.deepEqual((await s.call('GET', '/v1/reads', undefined, t)).body, { since: '2026-01-10T00:00:00.000Z', moves: [] });

  await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, meta: meta(), client: 'browser' }, t);
  s.advance(60_000);
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, reread: true }, t);
  await s.call('POST', '/v1/library/import', { works: [{ work: { site: 'ao3', siteWorkId: '77' }, chapter: 4 }] }, t);
  // A shelf chosen by hand is not a move.
  await s.call('PATCH', '/v1/library/ao3/1234', { status: 'finished' }, t);

  assert.deepEqual((await s.call('GET', '/v1/reads', undefined, t)).body.moves, [
    { ...AO3, at: '2026-01-10T00:00:00.000Z', fromChapter: 0, toChapter: 2, client: 'browser' },
    { ...AO3, at: '2026-01-10T00:01:00.000Z', fromChapter: 2, toChapter: 1, client: null },
    { site: 'ao3', siteWorkId: '77', at: '2026-01-10T00:01:00.000Z', fromChapter: 0, toChapter: 4, client: 'import' },
  ]);
  assert.deepEqual((await s.call('GET', '/v1/reads', undefined, other)).body.moves, []);
  assert.equal((await s.call('GET', '/v1/reads')).status, 401);

  await s.call('DELETE', '/v1/library/ao3/1234', undefined, t);
  assert.deepEqual((await s.call('GET', '/v1/reads', undefined, t)).body.moves.map((m: { siteWorkId: string }) => m.siteWorkId), ['77']);
});

test('account: export holds everything; deletion removes the person and keeps the shared catalogue', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, meta: meta() }, t);
  const exp = (await s.call('GET', '/v1/account/export', undefined, t)).body;
  assert.equal(exp.user.username, 'reader');
  assert.equal(exp.library.length, 1);
  assert.equal(JSON.stringify(exp).includes('pw_hash'), false);

  assert.equal((await s.call('DELETE', '/v1/account', { password: 'wrong wrong wrong' }, t)).status, 401);
  assert.equal((await s.call('DELETE', '/v1/account', { password: 'correct horse battery' }, t)).status, 204);
  assert.equal((await s.call('GET', '/v1/account', undefined, t)).status, 401);
  // A new reader still benefits from what the catalogue learned.
  const t2 = await s.signUp('second');
  const add = await s.call('PUT', '/v1/library', { work: AO3 }, t2);
  assert.equal(add.body.work.title, 'An Invented Title');
});

test('http: unknown routes, wrong methods, bad JSON, preflight', async () => {
  const s = setup();
  assert.equal((await s.call('GET', '/v1/nope')).status, 404);
  assert.equal((await s.call('DELETE', '/v1/health')).status, 405);
  assert.equal((await s.call('OPTIONS', '/v1/progress')).status, 204);
  const app = createApp({ db: openDb(':memory:'), signup: 'open' });
  const res = await app.handle(new Request('http://test/v1/accounts', { method: 'POST', body: '{not json' }));
  assert.equal(res.status, 400);
});

/** A web app written by hand (a page, its script, its styles), in a folder that lasts as long as the test. */
function plainWeb(t: { after(end: () => void): void }) {
  const dir = mkdtempSync(join(tmpdir(), 'fic-hoard-plain-web-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  writeFileSync(join(dir, 'index.html'), '<!doctype html><title>Fic Hoard</title><link rel="stylesheet" href="/style.css"><div id="app"></div><script src="/app.js"></script>');
  writeFileSync(join(dir, 'app.js'), "document.getElementById('app').textContent = 'A page.';\n".repeat(200));
  writeFileSync(join(dir, 'style.css'), 'body { margin: 0; }\n'.repeat(100));
  return loadWeb(dir, new URL('../../../assets', import.meta.url).pathname);
}

test('web app: served outside /v1 with a strict content policy; unknown paths open the app', async (t) => {
  const web = plainWeb(t);
  const app = createApp({ db: openDb(':memory:'), signup: 'open', web });
  const get = (path: string) => app.handle(new Request(`http://test${path}`));
  const index = await get('/');
  assert.equal(index.status, 200);
  assert.match(index.headers.get('content-type') ?? '', /text\/html/);
  assert.match(index.headers.get('content-security-policy') ?? '', /default-src 'self'/);
  assert.match(await index.text(), /<div id="app">/);
  assert.match((await get('/app.js')).headers.get('content-type') ?? '', /javascript/);
  assert.equal((await get('/icons/icon-192.png')).headers.get('content-type'), 'image/png');
  assert.match(await (await get('/share?url=x')).text(), /<div id="app">/);
  assert.match(await (await get('/../../etc/passwd')).text(), /<div id="app">/, 'paths never reach the file system');
  assert.equal((await get('/v1/nope')).status, 404);
  assert.deepEqual(await (await get('/v1/health')).json(), { ok: true, signup: 'open', contact: null });
});

test('a server started from its settings takes invites unless SIGNUP says otherwise', () => {
  assert.equal(signupFromEnv({}), 'invite', 'nothing said: invite');
  assert.equal(signupFromEnv({ SIGNUP: 'open' }), 'open');
  assert.equal(signupFromEnv({ SIGNUP: 'closed' }), 'closed');
  assert.equal(signupFromEnv({ ALLOW_SIGNUP: '0' }), 'closed', 'the older spelling');
  assert.equal(signupFromEnv({ ALLOW_SIGNUP: '0', SIGNUP: 'open' }), 'closed', 'the older spelling still closes');
  assert.throws(() => signupFromEnv({ SIGNUP: 'yes' }), /SIGNUP must be open, invite or closed/);
});

test('web app: a file is sent once, then only when it has changed; a browser that reads brotli is sent less', async (t) => {
  const web = plainWeb(t);
  const app = createApp({ db: openDb(':memory:'), signup: 'open', web });
  const get = (path: string, headers: Record<string, string> = {}) => app.handle(new Request(`http://test${path}`, { headers }));
  const first = await get('/app.js');
  const tag = first.headers.get('etag') ?? '';
  assert.match(tag, /^"[\w-]{22}"$/);
  assert.equal(first.headers.get('cache-control'), 'no-cache', 'always asked about');
  const whole = Buffer.from(await first.arrayBuffer());

  const again = await get('/app.js', { 'if-none-match': tag });
  assert.equal(again.status, 304);
  assert.equal((await again.arrayBuffer()).byteLength, 0);
  assert.equal(again.headers.get('etag'), tag);
  assert.equal((await get('/app.js', { 'if-none-match': `W/${tag}, "other"` })).status, 304, 'as a proxy may have rewritten it, among others');
  assert.equal((await get('/app.js', { 'if-none-match': '"something-older"' })).status, 200);
  assert.notEqual((await get('/style.css')).headers.get('etag'), tag, 'each file has its own');

  const packed = await get('/app.js', { 'accept-encoding': 'gzip, deflate, br' });
  assert.equal(packed.headers.get('content-encoding'), 'br');
  assert.equal(packed.headers.get('vary'), 'accept-encoding');
  const sent = Buffer.from(await packed.arrayBuffer());
  assert.ok(sent.length < whole.length / 2, `${sent.length} of ${whole.length} bytes`);
  assert.deepEqual(brotliDecompressSync(sent), whole);
  assert.equal(first.headers.get('content-encoding'), null, 'a browser that did not ask is sent it plain');
  assert.equal((await get('/icons/icon-192.png', { 'accept-encoding': 'br' })).headers.get('content-encoding'), null, 'a picture is compressed already');
  assert.equal((await get('/app.js', { 'accept-encoding': 'gzip, x-br-like' })).headers.get('content-encoding'), null);
  assert.equal((await get('/app.js', { 'accept-encoding': 'gzip, br;q=0' })).headers.get('content-encoding'), null, 'ruled out');
  assert.equal((await get('/app.js', { 'accept-encoding': 'gzip;q=0.8, BR;q=1.0' })).headers.get('content-encoding'), 'br');
});

test('web app: its pages share nothing with another site’s window, and nothing in them can ask a browser for what the app never uses', async (t) => {
  const web = plainWeb(t);
  const app = createApp({ db: openDb(':memory:'), signup: 'open', web });
  const get = (path: string, headers?: Record<string, string>) => app.handle(new Request(`http://test${path}`, { headers }));
  const has = (await get('/')).headers.get('etag') ?? '';
  const answers = {
    'a screen': await get('/hoard'),
    'a file': await get('/app.js'),
    'a file that is not there': await get('/missing.js'),
    'a page the browser has already': await get('/', { 'if-none-match': has }),
  };
  assert.equal(answers['a page the browser has already'].status, 304);
  for (const [which, res] of Object.entries(answers)) {
    // A window another site opened this one in, or one this page opens on another site, is no
    // hold on this one.
    assert.equal(res.headers.get('cross-origin-opener-policy'), 'same-origin', which);
    const off = (res.headers.get('permissions-policy') ?? '').split(', ');
    for (const feature of ['accelerometer', 'camera', 'display-capture', 'geolocation', 'gyroscope', 'magnetometer', 'microphone', 'midi', 'payment', 'usb']) {
      assert.ok(off.includes(`${feature}=()`), `${which}: ${feature} is not turned off (${off.join(', ')})`);
    }
    // What the app does use (copying a link, a file chosen or saved) is not named: it stays as
    // the browser has it.
    assert.deepEqual(off.filter((each) => !each.endsWith('=()')), [], which);
    assert.deepEqual(off.filter((each) => /clipboard|share|fullscreen|storage/.test(each)), [], which);
  }
});

test('web app: a file that is not there is not found, never answered with a page', async (t) => {
  const web = plainWeb(t);
  const app = createApp({ db: openDb(':memory:'), signup: 'open', web });
  const get = (path: string) => app.handle(new Request(`http://test${path}`));
  for (const path of ['/main.dart.js', '/assets/fonts/missing.otf', '/canvaskit/canvaskit.wasm', '/favicon.ico']) {
    const res = await get(path);
    assert.equal(res.status, 404, path);
    assert.equal(res.headers.get('x-content-type-options'), 'nosniff');
  }
  assert.equal((await get('/hoard')).status, 200, 'a screen');
  assert.equal((await get('/account/people')).status, 200, 'a screen inside a screen');
});

test('web app: one built by Flutter is served whole, with the policy its engine needs', async (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'fic-hoard-web-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  const put = (path: string, body: string | Buffer) => {
    mkdirSync(join(dir, path, '..'), { recursive: true });
    writeFileSync(join(dir, path), body);
  };
  put('index.html', '<!doctype html><base href="/"><script src="flutter_bootstrap.js" async></script>');
  put('flutter_bootstrap.js', 'load();'.repeat(400));
  put('main.dart.js', 'main();'.repeat(400));
  put('manifest.json', '{"name":"Fic Hoard"}');
  put('assets/fonts/MaterialIcons-Regular.otf', Buffer.from([0, 1, 0, 0]));
  put('assets/AssetManifest.bin.json', '"x"');
  put('assets/shaders/ink_sparkle.frag', Buffer.from([1, 2, 3]));
  put('canvaskit/chromium/canvaskit.wasm', Buffer.from([0, 97, 115, 109]));
  // Left out: what a browser never asks for, and what is not a kind of file the server knows.
  put('canvaskit/canvaskit.js.symbols', 'names');
  put('flutter.js.map', '{}');
  put('.last_build_id', 'abc');
  put('assets/run.sh', 'echo');
  put('assets/LICENSE', 'no such file is asked for');
  // What the app's "Licences" screen reads: the list of what it is made with, and each typeface's own.
  put('assets/NOTICES', 'licences\n'.repeat(300));
  put('assets/assets/fonts/reader/literata/OFL.txt', 'SIL Open Font License');
  const web = loadWeb(dir, new URL('../../../assets', import.meta.url).pathname);
  const app = createApp({ db: openDb(':memory:'), signup: 'open', web });
  const get = (path: string) => app.handle(new Request(`http://test${path}`));

  const types: Record<string, string> = {
    '/flutter_bootstrap.js': 'text/javascript; charset=utf-8',
    '/manifest.json': 'application/json',
    '/assets/fonts/MaterialIcons-Regular.otf': 'font/otf',
    '/assets/AssetManifest.bin.json': 'application/json',
    '/assets/shaders/ink_sparkle.frag': 'application/octet-stream',
    '/canvaskit/chromium/canvaskit.wasm': 'application/wasm',
    '/icons/icon-192.png': 'image/png',
    '/assets/NOTICES': 'text/plain; charset=utf-8',
    '/assets/assets/fonts/reader/literata/OFL.txt': 'text/plain; charset=utf-8',
  };
  for (const [path, type] of Object.entries(types)) {
    const res = await get(path);
    assert.equal(res.status, 200, path);
    assert.equal(res.headers.get('content-type'), type, path);
  }
  assert.deepEqual([...Buffer.from(await (await get('/canvaskit/chromium/canvaskit.wasm')).arrayBuffer())], [0, 97, 115, 109], 'byte for byte');
  for (const path of ['/canvaskit/canvaskit.js.symbols', '/flutter.js.map', '/.last_build_id', '/assets/run.sh']) assert.equal((await get(path)).status, 404, path);
  assert.match(await (await get('/assets/LICENSE')).text(), /flutter_bootstrap/, 'no file of that name: a screen');
  assert.equal(await (await get('/assets/NOTICES')).text(), 'licences\n'.repeat(300), 'the licences themselves, not a screen of the app');
  assert.equal((await app.handle(new Request('http://test/assets/NOTICES', { headers: { 'accept-encoding': 'br' } }))).headers.get('content-encoding'), 'br', 'sent compressed: it is long');

  // Every screen is the one page; its files are named from the top, whatever the screen's address.
  for (const path of ['/', '/hoard', '/account/privacy', '/share?url=x']) assert.match(await (await get(path)).text(), /flutter_bootstrap\.js/, path);

  const policy = (await get('/discover/browse')).headers.get('content-security-policy') ?? '';
  assert.match(policy, /default-src 'self'/);
  assert.match(policy, /script-src 'self' 'wasm-unsafe-eval'(;|$)/, 'the engine is compiled; nothing else is evaluated');
  assert.doesNotMatch(policy, /script-src[^;]*'unsafe-inline'|script-src[^;]*'unsafe-eval'|https?:/, 'no inline script, no eval, nowhere else');
  assert.match(policy, /base-uri 'self'/);
  assert.match(policy, /frame-ancestors 'none'/);
  assert.equal((await get('/main.dart.js')).headers.get('content-security-policy'), policy, 'on every answer');
});

test('catalogue: a rounded word count from a phone page does not replace an exact one', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('PUT', '/v1/library', { work: AO3, meta: meta({ words: 12_345 }) }, t);
  const words = async () => (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.words;
  await s.call('POST', '/v1/observations', { works: [{ ...meta({ words: 12_000 }), wordsRounded: true }] }, t);
  assert.equal(await words(), 12_345, '"12k+" fits the exact count already held');
  await s.call('POST', '/v1/observations', { works: [{ ...meta({ words: 14_000 }), wordsRounded: true }] }, t);
  assert.equal(await words(), 14_000, 'the fic has grown past it: a rounded count is better than a stale one');
  await s.call('POST', '/v1/observations', { works: [meta({ words: 11_000 })] }, t);
  assert.equal(await words(), 11_000, 'an exact count always wins');
});

test('catalogue: a report silent on how many chapters are to be does not make a finished fic unfinished', async () => {
  const s = setup();
  const t = await s.signUp();
  const SB = { site: 'sb', siteWorkId: '4242' };
  const forum = (over: Record<string, unknown> = {}) => ({ ...meta(over), ...SB });
  await s.call('PUT', '/v1/library', { work: SB, meta: forum({ chaptersPosted: 12, chaptersPlanned: 12, complete: true }) }, t);
  const work = async () => (await s.call('GET', '/v1/library/sb/4242', undefined, t)).body.work;
  // A later reader page or a list: no count, no word on completeness (chaptersPlanned left out).
  const { chaptersPlanned: _, chaptersPosted: __, ...silent } = forum({ updatedAt: '2026-01-02' });
  await s.call('POST', '/v1/observations', { works: [silent] }, t);
  assert.equal((await work()).complete, true, 'saying nothing is not saying "unfinished"');
  assert.equal((await work()).chaptersPosted, 12);
  await s.call('POST', '/v1/observations', { works: [forum({ chaptersPosted: 13, chaptersPlanned: null, complete: false, updatedAt: '2026-01-03' })] }, t);
  assert.equal((await work()).complete, false, 'the writer took it up again: that is said, and taken');
});
