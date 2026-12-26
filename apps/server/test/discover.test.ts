import assert from 'node:assert/strict';
import { test } from 'node:test';
import { readFileSync } from 'node:fs';
import { createApp } from '../src/app.ts';
import { openDb } from '../src/db.ts';
import { MOST_SAVED } from '../src/discover.ts';

function setup() {
  const db = openDb(':memory:');
  const app = createApp({ db, signup: 'open', now: () => new Date('2026-01-01T00:00:00Z') });
  const call = async (method: string, path: string, body?: unknown, token?: string) => {
    const res = await app.handle(new Request(`http://test${path}`, {
      method, headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(body ? { 'content-type': 'application/json' } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
    }), '10.0.0.1');
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : undefined };
  };
  const signUp = async (username: string) => (await call('POST', '/v1/accounts', { username, password: 'correct horse battery' })).body.token as string;
  return { call, signUp, db };
}

let next = 1000;
const fic = (title: string, o: { fandom?: string; ship?: string; tags?: string[]; author?: string; words?: number; complete?: boolean; site?: string } = {}) => ({
  site: o.site ?? 'ao3', siteWorkId: String(++next), title, authors: [{ name: o.author ?? `author of ${title}` }], fandoms: [o.fandom ?? 'Fandom One'],
  relationships: o.ship ? [o.ship] : [], tags: o.tags ?? [], words: o.words ?? 20_000, chaptersPosted: 5, chaptersPlanned: o.complete ? 5 : null, complete: o.complete ?? false, updatedAt: '2025-12-01',
});
const ref = (w: { site: string; siteWorkId: string }) => ({ site: w.site, siteWorkId: w.siteWorkId });
const titles = (r: { body: { recommendations: { work: { title: string } }[] } }) => r.body.recommendations.map((x) => x.work.title);

test('search: finds catalogued fics by title or any tag, with filters, and shows the reader\'s shelf', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const a = fic('Moonlit Road', { fandom: 'Fandom One', ship: 'Ada/Bea', tags: ['Slow Burn'], complete: true, words: 80_000 });
  const b = fic('Harbour Lights', { fandom: 'Fandom Two', tags: ['Found Family'], site: 'ffn', words: 3000 });
  await s.call('POST', '/v1/observations', { works: [a, b] }, t);
  await s.call('PUT', '/v1/library', { work: ref(a), status: 'reading' }, t);

  const all = await s.call('GET', '/v1/discover/search', undefined, t);
  assert.equal(all.body.total, 2);
  const fresh = await s.call('GET', '/v1/discover/search?hideMine=1', undefined, t);
  assert.deepEqual([fresh.body.total, fresh.body.inLibrary, fresh.body.works.map((w: { title: string }) => w.title)], [1, 1, ['Harbour Lights']], 'fics already on a shelf can be left out, and are counted');
  assert.deepEqual([(await s.call('GET', '/v1/discover/search?hideMine=1&q=moonlit', undefined, t)).body.total, (await s.call('GET', '/v1/discover/search?hideMine=1&q=moonlit', undefined, t)).body.inLibrary], [0, 1]);
  const byTag = await s.call('GET', '/v1/discover/search?q=slow+burn', undefined, t);
  assert.deepEqual(byTag.body.works.map((w: { title: string; shelf: string | null }) => [w.title, w.shelf]), [['Moonlit Road', 'reading']]);
  assert.deepEqual((await s.call('GET', '/v1/discover/search?q=harbour', undefined, t)).body.works.map((w: { shelf: string | null }) => w.shelf), [null]);
  assert.equal((await s.call('GET', '/v1/discover/search?fandom=Fandom%20Two', undefined, t)).body.works[0].title, 'Harbour Lights');
  assert.equal((await s.call('GET', '/v1/discover/search?complete=1', undefined, t)).body.works[0].title, 'Moonlit Road');
  assert.equal((await s.call('GET', '/v1/discover/search?site=ffn', undefined, t)).body.total, 1);
  assert.equal((await s.call('GET', '/v1/discover/search?sort=shortest', undefined, t)).body.works[0].title, 'Harbour Lights');
  assert.equal((await s.call('GET', '/v1/discover/search?q=100%25', undefined, t)).body.total, 0, 'wildcards in a search are taken literally');
  assert.deepEqual((await s.call('GET', '/v1/discover/fandoms', undefined, t)).body.fandoms, [{ key: 'fandom one', fandom: 'Fandom One', works: 1, names: 1 }, { key: 'fandom two', fandom: 'Fandom Two', works: 1, names: 1 }]);
});

test('search: in the order the sites can be asked for: newest posted, the most liked, followed, commented on and read', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  // Kudos, bookmarks, comments and hits on Archive of Our Own; favs, follows and reviews on FanFiction.Net.
  const a = { ...fic('Moonlit Road'), publishedAt: '2025-01-01', likes: 900, follows: 10, comments: 5, hits: 20_000 };
  const b = { ...fic('Harbour Lights', { site: 'ffn' }), publishedAt: '2025-06-01', likes: 40, follows: 300, comments: 70 };
  const c = fic('Quiet Fields');
  await s.call('POST', '/v1/observations', { works: [a, b, c] }, t);
  const first = async (sort: string) => (await s.call('GET', `/v1/discover/search?sort=${sort}`, undefined, t)).body.works.map((w: { title: string }) => w.title);
  assert.deepEqual(await first('published'), ['Harbour Lights', 'Moonlit Road', 'Quiet Fields']);
  assert.deepEqual(await first('liked'), ['Moonlit Road', 'Harbour Lights', 'Quiet Fields']);
  assert.deepEqual(await first('followed'), ['Harbour Lights', 'Moonlit Road', 'Quiet Fields']);
  assert.deepEqual(await first('commented'), ['Harbour Lights', 'Moonlit Road', 'Quiet Fields']);
  // Fics their site shows no count for come last (FanFiction.Net shows no hits), the newest-seen first.
  assert.deepEqual(await first('read'), ['Moonlit Road', 'Quiet Fields', 'Harbour Lights']);
  // Each fic carries its counts.
  const found = (await s.call('GET', '/v1/discover/search?q=moonlit', undefined, t)).body.works[0];
  assert.deepEqual([found.meta.likes, found.meta.follows, found.meta.comments, found.meta.hits], [900, 10, 5, 20_000]);
  assert.equal((await s.call('GET', '/v1/discover/search?sort=popular', undefined, t)).status, 400);
  assert.equal((await s.call('POST', '/v1/observations', { works: [{ ...fic('Bad Count'), likes: -1 }] }, t)).status, 400);
});

test('recommendations: follow the shelves, say why, and leave out what the reader already has', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const liked = fic('Liked', { ship: 'Ada/Bea', tags: ['Slow Burn', 'Found Family'] });
  const same = fic('Same Pairing', { ship: 'Ada/Bea', tags: ['Fluff'] });
  const trope = fic('Same Trope', { fandom: 'Fandom Two', tags: ['Slow Burn', 'Found Family'] });
  const oneTag = fic('One Common Tag', { fandom: 'Fandom Four', tags: ['Slow Burn'] });
  const other = fic('Unrelated', { fandom: 'Fandom Three', tags: ['Angst'], words: 900_000 });
  await s.call('POST', '/v1/observations', { works: [liked, same, trope, oneTag, other] }, t);

  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), [], 'nothing to go on yet');
  await s.call('PUT', '/v1/library', { work: ref(liked), status: 'finished' }, t);
  const r = await s.call('GET', '/v1/discover/recommendations', undefined, t);
  assert.deepEqual(titles(r), ['Same Pairing', 'Same Trope'], 'a shared pairing leads; two shared tags are enough; one common tag, or nothing, is not');
  assert.equal(r.body.catalogue, 5);
  assert.equal(r.body.total, 2);
  const second = await s.call('GET', '/v1/discover/recommendations?limit=1&offset=1', undefined, t);
  assert.deepEqual([titles(second), second.body.total], [['Same Trope'], 2], 'suggestions come in pages');
  assert.deepEqual(r.body.recommendations[0].reasons[0], { kind: 'relationship', tag: 'Ada/Bea', because: 'Liked', explicit: false });

  // Another fic by an author the reader finished is suggested for that reason alone.
  const byAuthor = fic('Same Author', { fandom: 'Fandom Nine', author: 'author of Liked' });
  await s.call('POST', '/v1/observations', { works: [byAuthor] }, t);
  const withAuthor = await s.call('GET', '/v1/discover/recommendations', undefined, t);
  assert.deepEqual(withAuthor.body.recommendations.find((x: { work: { title: string } }) => x.work.title === 'Same Author').reasons.map((x: { kind: string }) => x.kind), ['author']);
  await s.call('PUT', `/v1/signals/ao3/${byAuthor.siteWorkId}`, { hidden: true }, t);

  await s.call('PUT', '/v1/library', { work: ref(same) }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Same Trope'], 'a fic on a shelf is not suggested again');
});

test('recommendations: what the reader says outweighs ratings and shelves', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const a = fic('Read A', { ship: 'Ada/Bea', fandom: 'Fandom One' });
  const b = fic('Read B', { ship: 'Cy/Dee', fandom: 'Fandom Two' });
  const likeA = fic('Like A', { ship: 'Ada/Bea', fandom: 'Fandom One' });
  const likeB = fic('Like B', { ship: 'Cy/Dee', fandom: 'Fandom Two' });
  await s.call('POST', '/v1/observations', { works: [a, b, likeA, likeB] }, t);
  await s.call('PUT', '/v1/library', { work: ref(a), status: 'finished' }, t);
  await s.call('PUT', '/v1/library', { work: ref(b), status: 'finished' }, t);
  await s.call('PATCH', `/v1/library/ao3/${a.siteWorkId}`, { rating: 5 }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Like A', 'Like B'], 'a 5-star read leads');

  // "Less like this" on the 5-star fic beats its rating; "more like this" on the other lifts it.
  const less = await s.call('PUT', `/v1/signals/ao3/${a.siteWorkId}`, { signal: 'less' }, t);
  assert.equal(less.body.signal, 'less');
  await s.call('PUT', `/v1/signals/ao3/${b.siteWorkId}`, { signal: 'more' }, t);
  const r = await s.call('GET', '/v1/discover/recommendations', undefined, t);
  assert.deepEqual(titles(r), ['Like B']);
  assert.equal(r.body.recommendations[0].reasons[0].explicit, true);
  assert.equal((await s.call('GET', `/v1/library/ao3/${a.siteWorkId}`, undefined, t)).body.signal, 'less', 'the library entry shows the signal');

  // "Do not learn from this one": the fic stays on its shelf but stops steering.
  await s.call('PUT', `/v1/signals/ao3/${b.siteWorkId}`, { signal: 'exclude' }, t);
  await s.call('PUT', `/v1/signals/ao3/${a.siteWorkId}`, { signal: null }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Like A']);
  assert.equal((await s.call('GET', `/v1/library/ao3/${b.siteWorkId}`, undefined, t)).body.status, 'finished');
});

test('recommendations: "more like this" can be narrowed to a part of the fic', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const src = fic('Source', { ship: 'Ada/Bea', fandom: 'Fandom One', tags: ['Time Travel'] });
  const samePair = fic('Same Pair Elsewhere', { ship: 'Ada/Bea', fandom: 'Fandom One', tags: ['Coffee Shop'] });
  const sameTrope = fic('Same Trope Elsewhere', { ship: 'Cy/Dee', fandom: 'Fandom Two', tags: ['Time Travel'] });
  await s.call('POST', '/v1/observations', { works: [src, samePair, sameTrope] }, t);
  await s.call('PUT', `/v1/signals/ao3/${src.siteWorkId}`, { signal: 'more', aspects: ['tropes'] }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Same Trope Elsewhere'], 'only the trope was asked for');
  assert.equal((await s.call('PUT', `/v1/signals/ao3/${src.siteWorkId}`, { aspects: ['nonsense'] }, t)).status, 400);
});

test('recommendations: exclusions and "not interested" always win; nothing crosses between readers', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const liked = fic('Liked', { ship: 'Ada/Bea' });
  const fine = fic('Fine', { ship: 'Ada/Bea', tags: ['Fluff'] });
  const dark = fic('Dark', { ship: 'Ada/Bea', tags: ['Major Character Death'] });
  await s.call('POST', '/v1/observations', { works: [liked, fine, dark] }, t);
  await s.call('PUT', '/v1/library', { work: ref(liked), status: 'finished' }, t);
  assert.equal(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)).length, 2);

  assert.deepEqual((await s.call('PUT', '/v1/exclusions', { tags: ['major character death'] }, t)).body.tags, ['major character death']);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Fine'], 'an excluded tag removes the fic, whatever case it is typed in');

  await s.call('PUT', `/v1/signals/ao3/${fine.siteWorkId}`, { hidden: true }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), []);
  const listed = (await s.call('GET', '/v1/signals', undefined, t)).body.signals;
  assert.deepEqual(listed.map((x: { title: string; hidden: boolean }) => [x.title, x.hidden]), [['Fine', true]]);
  assert.equal((await s.call('DELETE', `/v1/signals/ao3/${fine.siteWorkId}`, undefined, t)).status, 204);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Fine'], 'taking it back restores the suggestion');

  // Another reader with the same catalogue is untouched by any of it.
  const other = await s.signUp('other');
  await s.call('PUT', '/v1/library', { work: ref(liked), status: 'finished' }, other);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, other)).sort(), ['Dark', 'Fine']);
  assert.deepEqual((await s.call('GET', '/v1/signals', undefined, other)).body.signals, []);

  const exp = (await s.call('GET', '/v1/account/export', undefined, t)).body;
  assert.deepEqual(exp.exclusions, ['major character death']);
});

test('next parts: of the series the reader finished a part of, what is catalogued and not theirs', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const other = await s.signUp('other');
  const part = (title: string, position: number | undefined, id = 55, url = `https://archiveofourown.org/series/${id}`) => ({ ...fic(title), series: [{ name: 'Lamps', url, position }] });
  const [one, two, three] = [part('One', 1), part('Two', 2, 55, 'https://www.archiveofourown.org/series/55?page=1'), part('Three', 3)];
  const elsewhere = part('Two of another', 2, 555);
  const unnumbered = part('No number', undefined);
  await s.call('POST', '/v1/observations', { works: [one, two, three, elsewhere, unnumbered, fic('Alone')] }, t);
  const next = async (as: string) => (await s.call('GET', '/v1/discover/next-parts', undefined, as)).body.parts.map((p: { series: string; position: number; work: { title: string } }) => [p.series, p.position, p.work.title]);
  assert.deepEqual(await next(t), []);
  await s.call('PUT', '/v1/library', { work: ref(one), status: 'reading' }, t);
  assert.deepEqual(await next(t), [], 'not finished yet');
  await s.call('PATCH', `/v1/library/ao3/${one.siteWorkId}`, { status: 'finished' }, t);
  assert.deepEqual(await next(t), [['55', 2, 'Two']], 'part 2 of that series alone, however its address was written');
  assert.deepEqual(await next(other), [], 'nothing crosses between readers');
  await s.call('PUT', '/v1/library', { work: ref(two) }, t);
  assert.deepEqual(await next(t), [], 'the reader has it');
  assert.equal((await s.call('GET', '/v1/discover/next-parts')).status, 401);
});

test('next parts: one for each series; an address that is no series\' is none; asked too often, refused', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const part = (title: string, position: number, url: string) => ({ ...fic(title), series: [{ name: 'Lamps', url, position }] });
  const [lamps, ships] = ['https://archiveofourown.org/series/55', 'https://archiveofourown.org/series/77'];
  // A page that only names a series in what its address asks, and one that has nothing to do with any.
  const [asks, page] = ['https://archiveofourown.org/works/9?from=/series/88', 'https://archiveofourown.org/tags/Lamps'];
  const firsts = [lamps, ships, asks, page].map((url, i) => part(`First ${i}`, 1, url));
  await s.call('POST', '/v1/observations', { works: [...firsts, ...[lamps, ships, asks, page].map((url, i) => part(`Second ${i}`, 2, url))] }, t);
  for (const first of firsts) await s.call('PUT', '/v1/library', { work: ref(first), status: 'finished' }, t);
  const ask = () => s.call('GET', '/v1/discover/next-parts', undefined, t);
  const { status, body } = await ask();
  assert.equal(status, 200);
  assert.deepEqual(body.parts.map((p: { series: string; position: number; work: { title: string } }) => [p.series, p.position, p.work.title]).sort(), [['55', 2, 'Second 0'], ['77', 2, 'Second 1']]);

  let last = 200;
  for (let sent = 0; last === 200 && sent < 1000; sent++) last = (await ask()).status;
  assert.equal(last, 429, 'it reads the whole catalogue: as many times a minute as a search');
});

test('saved searches: kept with the account in the order saved, one to a name whatever its capitals, forgotten by name, and only their reader\'s', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const names = (r: { body: { searches: { name: string }[] } }) => r.body.searches.map((x) => x.name);
  assert.deepEqual((await s.call('GET', '/v1/saved-searches', undefined, t)).body, { searches: [] });

  const slow = await s.call('POST', '/v1/saved-searches', { name: ' Slow burns ', q: 'rain', filters: 'complete:yes rating:teen', sort: 'title', places: ['server', 'ao3', 'ao3'] }, t);
  assert.equal(slow.status, 200);
  assert.deepEqual(slow.body.searches, [{ name: 'Slow burns', q: 'rain', filters: 'complete:yes rating:teen', sort: 'title', places: ['server', 'ao3'] }], 'as given, the name trimmed and a place once');
  assert.deepEqual(names(await s.call('POST', '/v1/saved-searches', { name: 'Fluff', sort: 'updated' }, t)), ['Slow burns', 'Fluff'], 'after the others');
  assert.deepEqual((await s.call('GET', '/v1/saved-searches', undefined, t)).body.searches[1], { name: 'Fluff', q: '', filters: '', sort: 'updated', places: [] }, 'words, filters and places may be left out');

  // The same name with other capitals takes the place of the first: where it stood, as now written.
  const again = await s.call('POST', '/v1/saved-searches', { name: 'SLOW BURNS', q: 'snow', sort: 'liked' }, t);
  assert.deepEqual(again.body.searches, [
    { name: 'SLOW BURNS', q: 'snow', filters: '', sort: 'liked', places: [] },
    { name: 'Fluff', q: '', filters: '', sort: 'updated', places: [] },
  ]);
  // A name can be anything a reader types: it is in the body, never in the address.
  assert.deepEqual(names(await s.call('POST', '/v1/saved-searches', { name: '../Ä/b?c=d', sort: 'title' }, t)), ['SLOW BURNS', 'Fluff', '../Ä/b?c=d']);
  assert.deepEqual(names(await s.call('POST', '/v1/saved-searches', { name: '../ä/B?C=D', sort: 'updated' }, t)), ['SLOW BURNS', 'Fluff', '../ä/B?C=D'], 'capitals outside A to Z too');

  // Another reader has their own, and nothing of the first's.
  const other = await s.signUp('other');
  assert.deepEqual((await s.call('GET', '/v1/saved-searches', undefined, other)).body.searches, []);
  assert.deepEqual(names(await s.call('POST', '/v1/saved-searches', { name: 'Fluff', q: 'theirs', sort: 'title' }, other)), ['Fluff']);
  assert.deepEqual(names(await s.call('DELETE', '/v1/saved-searches', { name: 'slow burns' }, other)), ['Fluff'], 'forgetting a name they do not have');
  assert.deepEqual(names(await s.call('GET', '/v1/saved-searches', undefined, t)), ['SLOW BURNS', 'Fluff', '../ä/B?C=D']);
  assert.equal((await s.call('GET', '/v1/saved-searches', undefined, t)).body.searches[1].q, '', 'their "Fluff" is not this one');

  assert.deepEqual(names(await s.call('DELETE', '/v1/saved-searches', { name: 'slow Burns' }, t)), ['Fluff', '../ä/B?C=D'], 'forgotten whatever the capitals');
  const kept = await s.call('POST', '/v1/saved-searches', { name: 'Slow burns', sort: 'title' }, t);
  assert.deepEqual(names(kept), ['Fluff', '../ä/B?C=D', 'Slow burns'], 'saved again: after the others');

  assert.deepEqual((await s.call('GET', '/v1/account/export', undefined, t)).body.savedSearches, kept.body.searches, 'in the export');
  assert.equal((await s.call('DELETE', '/v1/account', { password: 'correct horse battery' }, t)).status, 204);
  const left = s.db.prepare('SELECT COUNT(*) AS n FROM saved_searches').get() as { n: number };
  assert.equal(left.n, 1, 'gone with the account: only the other reader\'s is left');
});

test('saved searches: two names are one when their small letters are, as the app compares them', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const save = async (name: string) => ((await s.call('POST', '/v1/saved-searches', { name, sort: 'title' }, t)).body.searches as { name: string }[]).map((x) => x.name);
  assert.deepEqual(await save('Straße'), ['Straße']);
  // In small letters "strasse" and "straße" (in capitals both would be "STRASSE").
  assert.deepEqual(await save('STRASSE'), ['Straße', 'STRASSE']);
  assert.deepEqual(await save('STRAßE'), ['STRAßE', 'STRASSE'], 'and "straße" again');
});

test('saved searches: what is not one is refused, at most ' + MOST_SAVED + ' are kept, and the API doc says so', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const save = (body: unknown) => s.call('POST', '/v1/saved-searches', body, t);
  assert.equal((await s.call('GET', '/v1/saved-searches')).status, 401);
  assert.equal((await s.call('POST', '/v1/saved-searches', { name: 'A', sort: 'title' })).status, 401);
  // Each refusal names what is wrong, as it was sent.
  const word = (name: string) => `"${name}" must be a word of letters and digits.`;
  for (const [body, why, said] of [
    [{ sort: 'title' }, 'no name', '"name" must be text.'],
    [{ name: '   ', sort: 'title' }, 'a name of spaces', '"name" must be 1-100 characters.'],
    [{ name: 'x'.repeat(101), sort: 'title' }, 'a name too long', '"name" must be 1-100 characters.'],
    [{ name: 'A' }, 'no order', word('sort')],
    [{ name: 'A', sort: 'new est' }, 'an order that is no word', word('sort')],
    [{ name: 'A', sort: 'x'.repeat(31) }, 'an order too long', word('sort')],
    [{ name: 'A', sort: 'title', q: 'x'.repeat(1001) }, 'words too long', '"q" must be 0-1000 characters.'],
    [{ name: 'A', sort: 'title', filters: 'x'.repeat(4001) }, 'a filter line too long', '"filters" must be 0-4000 characters.'],
    [{ name: 'A', sort: 'title', q: 7 }, 'words that are no text', '"q" must be text.'],
    [{ name: 'A', sort: 'title', places: 'ao3' }, 'places that are no list', '"places" must be a list of at most 20.'],
    [{ name: 'A', sort: 'title', places: Array.from({ length: 21 }, (_, i) => `p${i}`) }, 'too many places', '"places" must be a list of at most 20.'],
    [{ name: 'A', sort: 'title', places: ['ao3', 'a/b'] }, 'a place that is no word', word('places[1]')],
  ] as const) {
    const refused = await save(body);
    assert.equal(refused.status, 400, why);
    assert.equal(refused.body.error.message, said, why);
  }
  const forgetting = await s.call('DELETE', '/v1/saved-searches', {}, t);
  assert.equal(forgetting.status, 400, 'forgetting no name');
  assert.equal(forgetting.body.error.message, '"name" must be text.');
  assert.deepEqual((await s.call('GET', '/v1/saved-searches', undefined, t)).body.searches, [], 'nothing refused was kept');
  const twenty = Array.from({ length: 20 }, (_, i) => `p${i}`);
  assert.deepEqual((await save({ name: 'Everywhere', sort: 'title', places: twenty })).body.searches[0].places, twenty, 'twenty places are not too many');
  assert.equal((await s.call('DELETE', '/v1/saved-searches', { name: 'Everywhere' }, t)).status, 200);

  for (let i = 0; i < MOST_SAVED; i++) assert.equal((await save({ name: `search ${i}`, sort: 'title' })).status, 200);
  const over = await save({ name: 'one more', sort: 'title' });
  assert.equal(over.status, 400);
  assert.match(over.body.error.message, new RegExp(`At most ${MOST_SAVED}`));
  assert.equal((await save({ name: 'SEARCH 7', q: 'changed', sort: 'title' })).status, 200, 'one in the place of another is no more');
  assert.equal((await s.call('DELETE', '/v1/saved-searches', { name: 'search 0' }, t)).status, 200);
  assert.equal((await save({ name: 'one more', sort: 'title' })).status, 200, 'room again once one is forgotten');

  const doc = readFileSync(new URL('../../../docs/API.md', import.meta.url), 'utf8').replace(/\s+/g, ' ');
  assert.ok(doc.includes(`At most ${MOST_SAVED} are kept`), 'the API doc says the limit as it is');
});

test('one name for one thing: fics are found, filtered and suggested across sites that spell things differently', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const onAo3 = { ...fic('Archive Side', { fandom: 'Harry Potter - J. K. Rowling', ship: 'Hermione Granger/Draco Malfoy', tags: ['Slow Burn'], words: 80_000, complete: true }), characters: ['Hermione Granger', 'Draco Malfoy'], summary: 'A lighthouse keeper finds a letter.' };
  const onFfn = { ...fic('Net Side', { fandom: 'Harry Potter', ship: 'Draco M./Hermione G.', tags: ['Romance'], site: 'ffn', words: 4000 }), characters: ['Draco M.', 'Hermione G.'] };
  const other = fic('Elsewhere', { fandom: 'Pokémon', ship: 'Ash K./Misty W.', tags: ['Adventure'], site: 'ffn', words: 9000 });
  const mine = fic('Mine Already', { fandom: 'Harry Potter - J. K. Rowling', ship: 'Hermione Granger/Draco Malfoy', tags: ['Angst'] });
  await s.call('POST', '/v1/observations', { works: [onAo3, onFfn, other, mine] }, t);
  const found = async (q: string) => (await s.call('GET', `/v1/discover/search?sort=title&q=${encodeURIComponent(q)}`, undefined, t)).body.works.map((w: { title: string }) => w.title);

  // One fandom in the filter, whatever each site calls it.
  const fandoms = (await s.call('GET', '/v1/discover/fandoms', undefined, t)).body.fandoms;
  assert.deepEqual(fandoms.map((f: { key: string; works: number; names: number }) => [f.key, f.works, f.names]), [['harry potter', 3, 2], ['pokemon', 1, 1]]);
  assert.equal(fandoms[0].fandom, 'Harry Potter - J. K. Rowling', 'shown under the name most fics use');
  assert.deepEqual((await s.call('GET', '/v1/discover/search?sort=title&fandom=harry%20potter', undefined, t)).body.works.map((w: { title: string }) => w.title), ['Archive Side', 'Mine Already', 'Net Side']);
  assert.equal((await s.call('GET', '/v1/discover/search?fandom=Harry%20Potter%20-%20J.%20K.%20Rowling', undefined, t)).body.total, 3, 'a site\'s own name for the fandom works as the filter too');

  // Aimed words: by pairing in either order and spelling, by character, without a tag.
  assert.deepEqual(await found('pairing:draco/hermione'), ['Archive Side', 'Mine Already', 'Net Side']);
  assert.deepEqual(await found('pairing:"Hermione Granger/Draco Malfoy" -tag:angst'), ['Archive Side', 'Net Side']);
  assert.deepEqual(await found('character:"hermione granger" site:ffn'), ['Net Side']);
  assert.deepEqual(await found('character:"hermione granger" -site:ffn'), ['Archive Side'], 'a site left out');
  assert.deepEqual(await found('fandom:"harry potter" words>50k'), ['Archive Side']);
  assert.deepEqual(await found('fandom:potter words<5000'), ['Net Side']);
  assert.deepEqual(await found('complete:yes'), ['Archive Side']);
  assert.deepEqual(await found('-fandom:potter'), ['Elsewhere']);
  // Plain words: accents and punctuation do not matter, and the summary is searched.
  assert.deepEqual(await found('pokemon'), ['Elsewhere']);
  assert.deepEqual(await found('lighthouse letter'), ['Archive Side']);
  assert.deepEqual(await found('re:zero'), [], 'something that only looks like an aimed word is a plain word');
  // Whole words: a part of a word is not a name.
  assert.deepEqual(await found('character:mione'), []);
  assert.deepEqual(await found('character:granger'), ['Archive Side'], 'a surname, where the site wrote it');

  // Suggestions: hoarding the AO3 fic makes the FanFiction.Net one a match, by fandom and pairing.
  await s.call('PUT', '/v1/library', { work: ref(mine), status: 'finished' }, t);
  const recs = await s.call('GET', '/v1/discover/recommendations', undefined, t);
  assert.deepEqual(titles(recs).sort(), ['Archive Side', 'Net Side']);
  const net = recs.body.recommendations.find((r: { work: { title: string } }) => r.work.title === 'Net Side');
  assert.deepEqual(net.reasons.map((r: { kind: string; tag: string }) => [r.kind, r.tag]).sort(), [['fandom', 'Harry Potter'], ['relationship', 'Draco M./Hermione G.']], 'the reason is given in the suggested fic\'s own wording');
});

test('the filters: a rating is the same on both sites, several can be asked for or left out; genres, categories and warnings', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const teenAo3 = { ...fic('Teen Archive', { tags: ['Romance'] }), rating: 'Teen And Up Audiences', categories: ['F/F'], warnings: ['No Archive Warnings Apply'] };
  const teenFfn = { ...fic('Teen Net', { site: 'ffn', tags: ['Romance', 'Angst'] }), rating: 'T' };
  const general = { ...fic('Kids Net', { site: 'ffn', tags: ['Humor'] }), rating: 'K+' };
  const explicit = { ...fic('Grown Archive'), rating: 'Explicit', categories: ['M/M'], warnings: ['Major Character Death'] };
  const none = fic('Unsaid');
  await s.call('POST', '/v1/observations', { works: [teenAo3, teenFfn, general, explicit, none] }, t);
  const found = async (q: string) => (await s.call('GET', `/v1/discover/search?sort=title&q=${encodeURIComponent(q)}`, undefined, t)).body.works.map((w: { title: string }) => w.title);

  assert.deepEqual(await found('rating:teen'), ['Teen Archive', 'Teen Net'], 'Archive of Our Own\'s "Teen And Up Audiences" and FanFiction.Net\'s "T"');
  assert.deepEqual(await found('rating:general,teen'), ['Kids Net', 'Teen Archive', 'Teen Net'], 'K+ is for general audiences');
  assert.deepEqual(await found('-rating:explicit'), ['Kids Net', 'Teen Archive', 'Teen Net', 'Unsaid'], 'a fic with no rating is not left out by leaving one out');
  assert.deepEqual(await found('rating:T'), ['Teen Archive', 'Teen Net'], 'a site\'s own letter works too');
  assert.deepEqual(await found('rating:soon'), [], 'not a rating: a plain word');
  assert.deepEqual(await found('genre:romance -genre:angst'), ['Teen Archive']);
  assert.deepEqual(await found('category:f/f'), ['Teen Archive']);
  assert.deepEqual(await found('-warning:"major character death"'), ['Kids Net', 'Teen Archive', 'Teen Net', 'Unsaid']);
});

test('the filters: a language is the same on both sites, however each writes it', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  await s.call('POST', '/v1/observations', {
    works: [
      { ...fic('En Archivo'), language: 'Español' },
      { ...fic('En la Red', { site: 'ffn' }), language: 'Spanish' },
      { ...fic('In English'), language: 'English' },
    ],
  }, t);
  const found = async (q: string) => (await s.call('GET', `/v1/discover/search?sort=title&q=${encodeURIComponent(q)}`, undefined, t)).body.works.map((w: { title: string }) => w.title);
  assert.deepEqual(await found('language:spanish'), ['En Archivo', 'En la Red']);
  assert.deepEqual(await found('language:español'), ['En Archivo'], 'a site\'s own word for it is that site\'s');
});

test('the filters: Chinese is every kind of it that Archive of Our Own names, and the other site\'s one', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  // (Each as the site's list of languages names it, 2026-12-10.)
  const kinds = ['中文-普通话 國語', '中文-广东话 粵語', '中文-客家话', '中文-吴语', '中文-闽南话 臺語'];
  await s.call('POST', '/v1/observations', {
    works: [
      ...kinds.map((language, at) => ({ ...fic(`Kind ${at + 1}`), language })),
      { ...fic('On the Net', { site: 'ffn' }), language: 'Chinese' },
      { ...fic('In Japanese'), language: '日本語' },
    ],
  }, t);
  const found = async (q: string) => (await s.call('GET', `/v1/discover/search?sort=title&q=${encodeURIComponent(q)}`, undefined, t)).body.works.map((w: { title: string }) => w.title);
  assert.deepEqual(await found('language:chinese'), ['Kind 1', 'Kind 2', 'Kind 3', 'Kind 4', 'Kind 5', 'On the Net']);
});

test('names for the filter boxes: of one kind, most fics first, within a fandom, matching what is typed', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const owl = (title: string, characters: string[], ship?: string) => ({ ...fic(title, { fandom: 'The Owl House (Cartoon)', ship }), characters });
  await s.call('POST', '/v1/observations', {
    works: [
      owl('One', ['Luz Noceda', 'Amity Blight'], 'Amity Blight/Luz Noceda'),
      owl('Two', ['Luz Noceda', 'Eda Clawthorne']),
      owl('Three', ['Luz Noceda'], 'Amity Blight/Luz Noceda'),
      { ...fic('Elsewhere', { fandom: 'Gravity Falls' }), characters: ['Dipper Pines'] },
    ],
  }, t);
  const names = async (query: string) => (await s.call('GET', `/v1/discover/names?${query}`, undefined, t)).body.names.map((n: { name: string; works: number }) => `${n.name} ${n.works}`);

  assert.deepEqual(await names('kind=character'), ['Luz Noceda 3', 'Amity Blight 1', 'Dipper Pines 1', 'Eda Clawthorne 1']);
  assert.deepEqual(await names('kind=character&fandom=owl%20house'), ['Luz Noceda 3', 'Amity Blight 1', 'Eda Clawthorne 1'], 'the fandom by its key');
  assert.deepEqual(await names('kind=character&fandom=The%20Owl%20House%20(Cartoon)&q=am'), ['Amity Blight 1'], 'or by a site\'s name for it');
  assert.deepEqual(await names('kind=relationship&q=luz'), ['Amity Blight/Luz Noceda 2']);
  assert.deepEqual(await names('kind=character&limit=1'), ['Luz Noceda 3']);
  assert.equal((await s.call('GET', '/v1/discover/names?kind=password', undefined, t)).status, 400, 'only the kinds a filter asks for');
});
