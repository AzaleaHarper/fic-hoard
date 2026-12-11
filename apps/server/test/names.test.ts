import assert from 'node:assert/strict';
import { test } from 'node:test';
import { readFileSync } from 'node:fs';
import { createApp } from '../src/app.ts';
import { openDb } from '../src/db.ts';
import type { Db } from '../src/db.ts';
import { LIST_KEPT_DAYS, MOST_CHOICES, MOST_LISTED_AT_ONCE, keepFfnChoices, keepFfnFandoms } from '../src/names.ts';

function setup() {
  const db = openDb(':memory:');
  let at = new Date('2026-01-01T00:00:00Z');
  const app = createApp({ db, signup: 'open', now: () => at });
  const call = async (method: string, path: string, body?: unknown, token?: string) => {
    const res = await app.handle(new Request(`http://test${path}`, {
      method, headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(body ? { 'content-type': 'application/json' } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
    }), '10.0.0.1');
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : undefined };
  };
  const signUp = async (username: string) => (await call('POST', '/v1/accounts', { username, password: 'correct horse battery' })).body.token as string;
  const later = (days: number) => { at = new Date(at.getTime() + days * 86_400_000); };
  return { call, signUp, db, later };
}

const fandom = (name: string, sections = 'cartoon,tv') => `/v1/names/ffn/fandom?name=${encodeURIComponent(name)}&sections=${sections}`;
const choices = (characters: [string, string][], languages: [string, string][] = [['English', '1']]) => ({
  languages: languages.map(([name, code]) => ({ name, code })),
  characters: characters.map(([name, code]) => ({ name, code })),
});

test("FanFiction.Net's fandoms: a section's list read by one device is known to every other, by any site's name for a fandom", async () => {
  const s = setup();
  const one = await s.signUp('reader');
  const other = await s.signUp('another');
  assert.deepEqual((await s.call('GET', fandom('The Owl House (Cartoon)'), undefined, one)).body, { page: null, read: 'cartoon' }, 'the likeliest section is read first');

  const listed = await s.call('POST', '/v1/names/ffn/fandoms', {
    section: 'cartoon',
    fandoms: [{ name: 'Owl House', page: '/cartoon/Owl-House/' }, { name: 'Gravity Falls', page: '/cartoon/Gravity-Falls/' }],
    whole: true,
  }, one);
  assert.equal(listed.status, 200);
  assert.deepEqual((await s.call('GET', fandom('The Owl House (Cartoon)'), undefined, other)).body, { page: '/cartoon/Owl-House/', choices: null }, "its form not read yet");
  assert.deepEqual((await s.call('GET', fandom('Elsewhere'), undefined, other)).body, { page: null, read: 'tv' }, 'not in the section read: the next is read');
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'tv', fandoms: [{ name: 'Sherlock', page: '/tv/Sherlock/' }], whole: true }, other);
  assert.deepEqual((await s.call('GET', fandom('Elsewhere'), undefined, one)).body, { page: null }, 'in none of the sections asked about');
  assert.deepEqual((await s.call('GET', fandom('Sherlock (TV)'), undefined, one)).body, { page: '/tv/Sherlock/', choices: null });
});

test("FanFiction.Net's fandoms: a list read in parts is known whole only with its last; one read long ago is read again for what it lacks", async () => {
  const s = setup();
  const t = await s.signUp('reader');
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [{ name: 'Owl House', page: '/cartoon/Owl-House/' }], whole: false }, t);
  assert.deepEqual((await s.call('GET', fandom('Owl House'), undefined, t)).body, { page: '/cartoon/Owl-House/', choices: null }, 'what a part brings is known at once');
  assert.deepEqual((await s.call('GET', fandom('Gravity Falls'), undefined, t)).body, { page: null, read: 'cartoon' }, 'what it lacks is not known yet');
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [{ name: 'Danny Phantom', page: '/cartoon/Danny-Phantom/' }], whole: true }, t);
  assert.deepEqual((await s.call('GET', fandom('Gravity Falls', 'cartoon'), undefined, t)).body, { page: null });

  s.later(LIST_KEPT_DAYS);
  assert.deepEqual((await s.call('GET', fandom('Gravity Falls', 'cartoon'), undefined, t)).body, { page: null }, `for ${LIST_KEPT_DAYS} days`);
  s.later(1);
  assert.deepEqual((await s.call('GET', fandom('Gravity Falls', 'cartoon'), undefined, t)).body, { page: null, read: 'cartoon' }, 'then read again');
  assert.deepEqual((await s.call('GET', fandom('Owl House', 'cartoon'), undefined, t)).body.page, '/cartoon/Owl-House/', 'one found stays found');
});

test("FanFiction.Net's fandoms: a title in another alphabet, or a second one, after a stroke; the likeliest section's first", async () => {
  const s = setup();
  const t = await s.signUp('reader');
  await s.call('POST', '/v1/names/ffn/fandoms', {
    section: 'anime',
    fandoms: [
      { name: 'Overlord/オーバーロード', page: '/anime/Overlord/' },
      { name: 'Gundam Wing/AC', page: '/anime/Gundam-Wing-AC/' },
      { name: 'Gundam Wing/Other', page: '/anime/Gundam-Wing-Other/' },
      { name: 'Avatar', page: '/anime/Avatar/' },
    ],
    whole: true,
  }, t);
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'movie', fandoms: [{ name: 'Avatar', page: '/movie/Avatar/' }, { name: 'Gundam Wing', page: '/movie/Gundam-Wing/' }], whole: true }, t);
  assert.equal((await s.call('GET', fandom('オーバーロード | Overlord (Anime)', 'anime'), undefined, t)).body.page, '/anime/Overlord/');
  assert.equal((await s.call('GET', fandom('Gundam Wing (Anime)', 'anime'), undefined, t)).body.page, '/anime/Gundam-Wing-AC/', 'by its first title, the first listed');
  assert.equal((await s.call('GET', fandom('Gundam Wing', 'anime,movie'), undefined, t)).body.page, '/anime/Gundam-Wing-AC/', 'in the likeliest section');
  assert.equal((await s.call('GET', fandom('Gundam Wing', 'movie,anime'), undefined, t)).body.page, '/movie/Gundam-Wing/', 'its whole name before a first title');
  assert.equal((await s.call('GET', fandom('Avatar (Movies)', 'movie,anime'), undefined, t)).body.page, '/movie/Avatar/');
});

test("FanFiction.Net's fandoms: what a fandom's form offers is known to every device, all of it, however many fandoms", async () => {
  const s = setup();
  const one = await s.signUp('reader');
  const other = await s.signUp('another');
  const many = Array.from({ length: 30 }, (_, i) => ({ name: `Fandom ${i}`, page: `/cartoon/Fandom-${i}/` }));
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [{ name: 'Owl House', page: '/cartoon/Owl-House/' }, ...many], whole: true }, one);
  const owl = choices([['Luz N.', '176858'], ['Amity B.', '176860']], [['English', '1'], ['Spanish', '2']]);
  assert.equal((await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Owl-House/', ...owl }, one)).status, 200);
  for (const { page } of many) await s.call('PUT', '/v1/names/ffn/choices', { page, ...choices([['Someone', '7']]) }, one);
  assert.deepEqual((await s.call('GET', fandom('The Owl House (Cartoon)'), undefined, other)).body, { page: '/cartoon/Owl-House/', choices: owl }, 'not only the last browsed');

  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Owl-House/', ...choices([], []) }, other);
  assert.deepEqual((await s.call('GET', fandom('Owl House'), undefined, one)).body.choices, owl, 'a form read with nothing in it takes the place of none');
  const now = choices([['Luz N.', '176858'], ['Eda C.', '176861']]);
  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Owl-House/', ...now }, other);
  assert.deepEqual((await s.call('GET', fandom('Owl House'), undefined, one)).body.choices, now, 'what it offers now, and no longer what it does not');
  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Fandom-0/', ...choices([], []) }, other);
  assert.deepEqual((await s.call('GET', fandom('Fandom 0'), undefined, one)).body.choices, choices([['Someone', '7']]));
  // A form with languages and no characters, or characters and no languages, is a form read too.
  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Fandom-1/', ...choices([], [['Spanish', '2']]) }, other);
  assert.deepEqual((await s.call('GET', fandom('Fandom 1'), undefined, one)).body.choices, choices([], [['Spanish', '2']]), 'languages alone');
  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Fandom-1/', ...choices([['Other', '8']], []) }, other);
  assert.deepEqual((await s.call('GET', fandom('Fandom 1'), undefined, one)).body.choices, choices([['Other', '8']], []), 'characters alone');

  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [{ name: 'Bare', page: '/cartoon/Bare/' }], whole: true }, one);
  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Bare/', ...choices([], []) }, one);
  assert.deepEqual((await s.call('GET', fandom('Bare'), undefined, other)).body.choices, { languages: [], characters: [] }, 'one whose form offers nothing is known to');
  assert.equal((await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Unlisted/', ...owl }, one)).body.kept, false, 'a page no list had is not taken');

  // The site's name for a fandom changed, its page the same: what the page offers is known by either name.
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [{ name: "Luz's Owl House", page: '/cartoon/Owl-House/' }], whole: true }, other);
  assert.deepEqual((await s.call('GET', fandom("Luz's Owl House"), undefined, one)).body, { page: '/cartoon/Owl-House/', choices: now }, 'by its new name');
  const renamed = choices([['Luz N.', '176858'], ['King', '176862']]);
  await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Owl-House/', ...renamed }, one);
  assert.deepEqual((await s.call('GET', fandom('Owl House'), undefined, other)).body.choices, renamed, 'and by its old one');
});

test("FanFiction.Net's fandoms: what is not one is refused, and nothing says who read what", async () => {
  const s = setup();
  const t = await s.signUp('reader');
  assert.equal((await s.call('GET', fandom('Owl House'))).status, 401);
  assert.equal((await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [], whole: true })).status, 401);
  assert.equal((await s.call('PUT', '/v1/names/ffn/choices', { page: '/cartoon/Owl-House/', ...choices([]) })).status, 401);
  assert.equal((await s.call('GET', '/v1/names/ffn/fandom?name=Owl&sections=cartoon', undefined, t)).status, 200, 'with a token: asked');
  for (const [path, why, said] of [
    ['/v1/names/ffn/fandom?sections=cartoon', 'no name', '"name" must be text.'],
    [fandom('x'.repeat(301)), 'a name too long', '"name" must be 1-300 characters.'],
    ['/v1/names/ffn/fandom?name=Owl', 'no sections', '"sections" must be 1-9 of FanFiction.Net\'s sections, each once.'],
    [fandom('Owl', 'cartoon,elsewhere'), 'a section that is none', '"sections" must be 1-9 of FanFiction.Net\'s sections, each once.'],
    [fandom('Owl', 'cartoon,cartoon'), 'a section twice', '"sections" must be 1-9 of FanFiction.Net\'s sections, each once.'],
  ] as const) {
    const refused = await s.call('GET', path, undefined, t);
    assert.equal(refused.status, 400, why);
    assert.equal(refused.body.error.message, said, why);
  }
  const page = (n: number) => ({ name: `Fandom ${n}`, page: `/cartoon/Fandom-${n}/` });
  for (const [body, why, said] of [
    [{ section: 'elsewhere', fandoms: [page(1)], whole: true }, 'a section that is none', '"section" must be one of: anime, book, cartoon, comic, game, misc, movie, play, tv.'],
    [{ section: 'cartoon', fandoms: 'Owl House', whole: true }, 'fandoms that are no list', `"fandoms" must be a list of at most ${MOST_LISTED_AT_ONCE}.`],
    [{ section: 'cartoon', fandoms: Array.from({ length: MOST_LISTED_AT_ONCE + 1 }, (_, i) => page(i)), whole: true }, 'too many at once', `"fandoms" must be a list of at most ${MOST_LISTED_AT_ONCE}.`],
    [{ section: 'cartoon', fandoms: [page(1), { name: '', page: '/cartoon/X/' }], whole: true }, 'a fandom with no name', '"fandoms[1].name" must be 1-300 characters.'],
    [{ section: 'cartoon', fandoms: [{ name: 'X', page: '/tv/X/' }], whole: true }, "another section's page", '"fandoms[0].page" must be a fandom\'s page in the section: /cartoon/<name>/.'],
    [{ section: 'cartoon', fandoms: [{ name: 'X', page: 'https://www.fanfiction.net/cartoon/X/' }], whole: true }, 'an address', '"fandoms[0].page" must be a fandom\'s page in the section: /cartoon/<name>/.'],
    [{ section: 'cartoon', fandoms: [{ name: 'X', page: '/crossovers/X/14714/' }], whole: true }, 'crossovers', '"fandoms[0].page" must be a fandom\'s page in the section: /cartoon/<name>/.'],
    [{ section: 'cartoon', fandoms: [page(1)] }, 'not said whether whole', '"whole" must be true or false.'],
    [{ section: 'cartoon', fandoms: [page(1), 'Owl House'], whole: true }, 'a fandom that is only a name', '"fandoms[1]" must be a fandom: its name and its page.'],
    [{ section: 'cartoon', fandoms: [{ name: 'Owl House' }], whole: true }, 'a fandom with no page', '"fandoms[0].page" must be text.'],
    [{ section: 'cartoon', fandoms: [{ name: 'X', page: '/cartoon/X/more/' }], whole: true }, "a page within a fandom's", '"fandoms[0].page" must be a fandom\'s page in the section: /cartoon/<name>/.'],
    [{ section: 'cartoon', fandoms: [], whole: true }, 'a whole list with nothing in it', '"fandoms" must not be empty in a whole list: every section has some.'],
  ] as const) {
    const refused = await s.call('POST', '/v1/names/ffn/fandoms', body, t);
    assert.equal(refused.status, 400, why);
    assert.equal(refused.body.error.message, said, why);
  }
  await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [{ name: 'Owl House', page: '/cartoon/Owl-House/' }], whole: true }, t);
  const owl = { page: '/cartoon/Owl-House/' };
  for (const [body, why, said] of [
    [{ ...owl, languages: [], characters: 'Luz' }, 'characters that are no list', `"characters" must be a list of at most ${MOST_CHOICES}.`],
    [{ ...owl, languages: [], characters: Array.from({ length: MOST_CHOICES + 1 }, (_, i) => ({ name: `C${i}`, code: String(i + 1) })) }, 'too many', `"characters" must be a list of at most ${MOST_CHOICES}.`],
    [{ ...owl, characters: [] }, 'no languages', `"languages" must be a list of at most ${MOST_CHOICES}.`],
    [{ ...owl, languages: [], characters: [{ name: 'Luz N.', code: '0' }] }, 'a code that is no number of the site', '"characters[0].code" must be a number of 1-12 digits, not starting with 0.'],
    [{ ...owl, languages: [{ name: 'x'.repeat(101), code: '1' }], characters: [] }, 'a name too long', '"languages[0].name" must be 1-100 characters.'],
    [{ page: '/cartoon/', languages: [], characters: [] }, 'no fandom\'s page', '"page" must be a fandom\'s page on FanFiction.Net: /<section>/<name>/.'],
    [{ page: '/x/cartoon/Owl-House/', languages: [], characters: [] }, 'a page under another', '"page" must be a fandom\'s page on FanFiction.Net: /<section>/<name>/.'],
    [{ page: '/cartoon/Owl-House/x', languages: [], characters: [] }, "more after a fandom's page", '"page" must be a fandom\'s page on FanFiction.Net: /<section>/<name>/.'],
    [{ languages: [], characters: [] }, 'no page', '"page" must be text.'],
    [{ ...owl, languages: [], characters: ['Luz N.'] }, 'a character that is only a name', '"characters[0]" must be a name and a code.'],
    [{ ...owl, languages: [], characters: [{ name: 'Luz N.' }] }, 'a character with no code', '"characters[0].code" must be text.'],
    [{ ...owl, languages: [], characters: [{ name: 'Luz N.', code: '0176858' }] }, 'a code starting with 0', '"characters[0].code" must be a number of 1-12 digits, not starting with 0.'],
    [{ ...owl, languages: [{ name: 'English', code: '1a' }], characters: [] }, 'a code that is not all digits', '"languages[0].code" must be a number of 1-12 digits, not starting with 0.'],
  ] as const) {
    const refused = await s.call('PUT', '/v1/names/ffn/choices', body, t);
    assert.equal(refused.status, 400, why);
    assert.equal(refused.body.error.message, said, why);
  }
  assert.deepEqual((await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: [], whole: false }, t)).body, { kept: 0 }, 'a part with nothing in it is taken, and keeps nothing');
  // As many as may be sent at once are taken.
  const most = await s.call('POST', '/v1/names/ffn/fandoms', { section: 'cartoon', fandoms: Array.from({ length: MOST_LISTED_AT_ONCE }, (_, i) => page(i)), whole: false }, t);
  assert.deepEqual(most.body, { kept: MOST_LISTED_AT_ONCE }, `${MOST_LISTED_AT_ONCE} fandoms`);
  const offered = { ...owl, languages: [], characters: Array.from({ length: MOST_CHOICES }, (_, i) => ({ name: `C${i}`, code: String(i + 1) })) };
  assert.deepEqual((await s.call('PUT', '/v1/names/ffn/choices', offered, t)).body, { kept: true }, `${MOST_CHOICES} characters`);
  // Nothing kept refers to anyone.
  for (const table of ['names', 'name_lists']) {
    const columns = (s.db.prepare(`PRAGMA table_info(${table})`).all() as { name: string }[]).map((c) => c.name);
    assert.ok(!columns.some((c) => /user|by|who|account/.test(c)), `${table}: ${columns.join(', ')}`);
  }
  const doc = readFileSync(new URL('../../../docs/API.md', import.meta.url), 'utf8').replace(/\s+/g, ' ');
  for (const said of [`${MOST_LISTED_AT_ONCE} at a time`, `${LIST_KEPT_DAYS} days`, `at most ${MOST_CHOICES}`]) assert.ok(doc.includes(said), `the API doc says "${said}"`);
});

test("FanFiction.Net's fandoms: when the rules for names change, what is kept is keyed again as keeping it now would key it", async () => {
  const { mkdtempSync, rmSync } = await import('node:fs');
  const { tmpdir } = await import('node:os');
  const { join } = await import('node:path');
  const dir = mkdtempSync(join(tmpdir(), 'fh-names-'));
  try {
    const path = join(dir, 'names.db');
    const keys = (db: Db) => (db.prepare('SELECT kind, name, key, also FROM names ORDER BY id').all() as Record<string, unknown>[]).map((row) => ({ ...row }));
    const db = openDb(path);
    const at = new Date('2026-01-01T00:00:00Z');
    keepFfnFandoms(db, 'anime', [{ name: 'Gundam Wing/AC', page: '/anime/Gundam-Wing-AC/' }, { name: 'Avatar', page: '/anime/Avatar/' }], true, at);
    keepFfnChoices(db, '/anime/Gundam-Wing-AC/', {
      languages: [{ name: 'English', code: '1' }],
      characters: [{ name: 'Heero Y./Odin Lowe Jr.', code: '5' }, { name: 'Relena D.', code: '6' }],
    }, at);
    const kept = keys(db);
    assert.deepEqual(kept.map(({ kind, also }) => [kind, also !== null]), [['fandom', true], ['fandom', false], ['language', false], ['character', false], ['character', false]], "a key of its first title for a fandom's name alone");
    db.exec("UPDATE names SET key = 'stale', also = 'stale'");
    db.exec("UPDATE app_state SET value = '0' WHERE key = 'names_version'");
    db.close();

    const opened = openDb(path);
    assert.deepEqual(keys(opened), kept);
    opened.close();
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});
