import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createApp } from '../src/app.ts';
import type { SignupMode } from '../src/app.ts';
import { createInvite } from '../src/auth.ts';
import { openDb } from '../src/db.ts';
import { loadWeb } from '../src/static.ts';

/** A fresh in-memory server with a controllable clock. */
function setup(opts: { signup?: SignupMode; admins?: string[] } = {}) {
  let t = Date.parse('2026-01-01T00:00:00Z');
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
  assert.equal((await s.call('GET', '/v1/invites', undefined, friend.body.token)).status, 403);

  const spare = await s.call('POST', '/v1/invites', {}, boss);
  const list = (await s.call('GET', '/v1/invites', undefined, boss)).body.invites;
  assert.deepEqual(list.map((i: { note: string | null; used: boolean }) => [i.note, i.used]), [[null, false], ['for a friend', true], [null, true]]);
  assert.equal(JSON.stringify(list).includes(spare.body.code), false, 'codes are shown once');
  assert.equal((await s.call('DELETE', `/v1/invites/${list[1].id}`, undefined, boss)).status, 404, 'a used invite stays on record');
  assert.equal((await s.call('DELETE', `/v1/invites/${list[0].id}`, undefined, boss)).status, 204);
  assert.equal((await s.call('POST', '/v1/accounts', { username: 'late', password: 'correct horse battery', invite: spare.body.code })).status, 403);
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
  assert.equal(patched.body.startedAt, '2026-01-01T00:00:00.000Z');
  assert.equal((await s.call('PATCH', '/v1/library/ao3/1234', { rating: 9 }, t)).status, 400);

  // Another reader sees neither the entry nor the rating.
  const other = await s.signUp('other');
  assert.equal((await s.call('GET', '/v1/library/ao3/1234', undefined, other)).status, 404);

  assert.equal((await s.call('DELETE', '/v1/library/ao3/1234', undefined, t)).status, 204);
  assert.equal((await s.call('GET', '/v1/library', undefined, t)).body.entries.length, 0);
});

test('library lookup: which of the works on a page are mine', async () => {
  const s = setup();
  const t = await s.signUp();
  await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, meta: meta() }, t);
  const r = await s.call('POST', '/v1/library/lookup', { works: [AO3, { site: 'ao3', siteWorkId: '999' }, { url: 'https://www.fanfiction.net/s/5/1/' }] }, t);
  assert.deepEqual(r.body.entries.map((e: { work: { siteWorkId: string }; lastChapter: number }) => [e.work.siteWorkId, e.lastChapter]), [['1234', 2]]);
  assert.equal((await s.call('POST', '/v1/library/lookup', { works: 'x' }, t)).status, 400);
});

test('progress: forward only, idempotent, adds the work, finishes a complete work', async () => {
  const s = setup();
  const t = await s.signUp();
  const first = await s.call('POST', '/v1/progress', { work: AO3, chapter: 2, meta: meta(), client: 'extension' }, t);
  assert.equal(first.status, 200);
  assert.deepEqual([first.body.moved, first.body.status, first.body.lastChapter, first.body.unreadChapters], [true, 'reading', 2, 3]);
  assert.equal(first.body.work.readUrl, 'https://archiveofourown.org/works/1234/navigate');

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

test('progress: metadata for a different work is refused; event times cannot be in the future', async () => {
  const s = setup();
  const t = await s.signUp();
  assert.equal((await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, meta: meta({ siteWorkId: '999' }) }, t)).status, 400);
  const r = await s.call('POST', '/v1/progress', { work: AO3, chapter: 1, at: '2030-01-01T00:00:00Z' }, t);
  assert.equal(r.body.progressAt, '2026-01-01T00:00:00.000Z');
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

test('updates: first details for a story added by link are not announced as new chapters', async () => {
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

test('observations: only known metadata fields are kept', async () => {
  const s = setup();
  const t = await s.signUp();
  const r = await s.call('POST', '/v1/observations', { works: [{ ...meta(), summary: 'author text', body: 'story text' }] }, t);
  assert.deepEqual(r.body, { accepted: 1 });
  await s.call('PUT', '/v1/library', { work: AO3 }, t);
  const stored = (await s.call('GET', '/v1/library/ao3/1234', undefined, t)).body.work.meta;
  assert.equal('summary' in stored || 'body' in stored, false);
  assert.equal(stored.title, 'An Invented Title');
  assert.equal((await s.call('POST', '/v1/observations', { works: [] }, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/observations', { works: [{ ...meta(), title: '' }] }, t)).status, 400);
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
  const app = createApp({ db: openDb(':memory:') });
  const res = await app.handle(new Request('http://test/v1/accounts', { method: 'POST', body: '{not json' }));
  assert.equal(res.status, 400);
});

test('web app: served outside /v1 with a strict content policy; unknown paths open the app', async () => {
  const web = loadWeb(new URL('../../web', import.meta.url).pathname, new URL('../../../assets', import.meta.url).pathname);
  const app = createApp({ db: openDb(':memory:'), web });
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
