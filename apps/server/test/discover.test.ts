import assert from 'node:assert/strict';
import { test } from 'node:test';
import { createApp } from '../src/app.ts';
import { openDb } from '../src/db.ts';

function setup() {
  const app = createApp({ db: openDb(':memory:'), now: () => new Date('2026-01-01T00:00:00Z') });
  const call = async (method: string, path: string, body?: unknown, token?: string) => {
    const res = await app.handle(new Request(`http://test${path}`, {
      method, headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(body ? { 'content-type': 'application/json' } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
    }), '10.0.0.1');
    const text = await res.text();
    return { status: res.status, body: text ? JSON.parse(text) : undefined };
  };
  const signUp = async (username: string) => (await call('POST', '/v1/accounts', { username, password: 'correct horse battery' })).body.token as string;
  return { call, signUp };
}

let next = 1000;
const story = (title: string, o: { fandom?: string; ship?: string; tags?: string[]; author?: string; words?: number; complete?: boolean; site?: string } = {}) => ({
  site: o.site ?? 'ao3', siteWorkId: String(++next), title, authors: [{ name: o.author ?? `author of ${title}` }], fandoms: [o.fandom ?? 'Fandom One'],
  relationships: o.ship ? [o.ship] : [], tags: o.tags ?? [], words: o.words ?? 20_000, chaptersPosted: 5, chaptersPlanned: o.complete ? 5 : null, complete: o.complete ?? false, updatedAt: '2025-12-01',
});
const ref = (w: { site: string; siteWorkId: string }) => ({ site: w.site, siteWorkId: w.siteWorkId });
const titles = (r: { body: { recommendations: { work: { title: string } }[] } }) => r.body.recommendations.map((x) => x.work.title);

test('search: finds catalogued stories by title or any tag, with filters, and shows the reader\'s shelf', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const a = story('Moonlit Road', { fandom: 'Fandom One', ship: 'Ada/Bea', tags: ['Slow Burn'], complete: true, words: 80_000 });
  const b = story('Harbour Lights', { fandom: 'Fandom Two', tags: ['Found Family'], site: 'ffn', words: 3000 });
  await s.call('POST', '/v1/observations', { works: [a, b] }, t);
  await s.call('PUT', '/v1/library', { work: ref(a), status: 'reading' }, t);

  const all = await s.call('GET', '/v1/discover/search', undefined, t);
  assert.equal(all.body.total, 2);
  const fresh = await s.call('GET', '/v1/discover/search?hideMine=1', undefined, t);
  assert.deepEqual([fresh.body.total, fresh.body.inLibrary, fresh.body.works.map((w: { title: string }) => w.title)], [1, 1, ['Harbour Lights']], 'stories already on a shelf can be left out, and are counted');
  assert.deepEqual([(await s.call('GET', '/v1/discover/search?hideMine=1&q=moonlit', undefined, t)).body.total, (await s.call('GET', '/v1/discover/search?hideMine=1&q=moonlit', undefined, t)).body.inLibrary], [0, 1]);
  const byTag = await s.call('GET', '/v1/discover/search?q=slow+burn', undefined, t);
  assert.deepEqual(byTag.body.works.map((w: { title: string; shelf: string | null }) => [w.title, w.shelf]), [['Moonlit Road', 'reading']]);
  assert.deepEqual((await s.call('GET', '/v1/discover/search?q=harbour', undefined, t)).body.works.map((w: { shelf: string | null }) => w.shelf), [null]);
  assert.equal((await s.call('GET', '/v1/discover/search?fandom=Fandom%20Two', undefined, t)).body.works[0].title, 'Harbour Lights');
  assert.equal((await s.call('GET', '/v1/discover/search?complete=1', undefined, t)).body.works[0].title, 'Moonlit Road');
  assert.equal((await s.call('GET', '/v1/discover/search?site=ffn', undefined, t)).body.total, 1);
  assert.equal((await s.call('GET', '/v1/discover/search?sort=shortest', undefined, t)).body.works[0].title, 'Harbour Lights');
  assert.equal((await s.call('GET', '/v1/discover/search?q=100%25', undefined, t)).body.total, 0, 'wildcards in a search are taken literally');
  assert.deepEqual((await s.call('GET', '/v1/discover/fandoms', undefined, t)).body.fandoms, [{ fandom: 'Fandom One', works: 1 }, { fandom: 'Fandom Two', works: 1 }]);
});

test('recommendations: follow the shelves, say why, and leave out what the reader already has', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const liked = story('Liked', { ship: 'Ada/Bea', tags: ['Slow Burn', 'Found Family'] });
  const same = story('Same Pairing', { ship: 'Ada/Bea', tags: ['Fluff'] });
  const trope = story('Same Trope', { fandom: 'Fandom Two', tags: ['Slow Burn', 'Found Family'] });
  const oneTag = story('One Common Tag', { fandom: 'Fandom Four', tags: ['Slow Burn'] });
  const other = story('Unrelated', { fandom: 'Fandom Three', tags: ['Angst'], words: 900_000 });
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

  // Another story by an author the reader finished is suggested for that reason alone.
  const byAuthor = story('Same Author', { fandom: 'Fandom Nine', author: 'author of Liked' });
  await s.call('POST', '/v1/observations', { works: [byAuthor] }, t);
  const withAuthor = await s.call('GET', '/v1/discover/recommendations', undefined, t);
  assert.deepEqual(withAuthor.body.recommendations.find((x: { work: { title: string } }) => x.work.title === 'Same Author').reasons.map((x: { kind: string }) => x.kind), ['author']);
  await s.call('PUT', `/v1/signals/ao3/${byAuthor.siteWorkId}`, { hidden: true }, t);

  await s.call('PUT', '/v1/library', { work: ref(same) }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Same Trope'], 'a story on a shelf is not suggested again');
});

test('recommendations: what the reader says outweighs ratings and shelves', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const a = story('Read A', { ship: 'Ada/Bea', fandom: 'Fandom One' });
  const b = story('Read B', { ship: 'Cy/Dee', fandom: 'Fandom Two' });
  const likeA = story('Like A', { ship: 'Ada/Bea', fandom: 'Fandom One' });
  const likeB = story('Like B', { ship: 'Cy/Dee', fandom: 'Fandom Two' });
  await s.call('POST', '/v1/observations', { works: [a, b, likeA, likeB] }, t);
  await s.call('PUT', '/v1/library', { work: ref(a), status: 'finished' }, t);
  await s.call('PUT', '/v1/library', { work: ref(b), status: 'finished' }, t);
  await s.call('PATCH', `/v1/library/ao3/${a.siteWorkId}`, { rating: 5 }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Like A', 'Like B'], 'a 5-star read leads');

  // "Less like this" on the 5-star story beats its rating; "more like this" on the other lifts it.
  const less = await s.call('PUT', `/v1/signals/ao3/${a.siteWorkId}`, { signal: 'less' }, t);
  assert.equal(less.body.signal, 'less');
  await s.call('PUT', `/v1/signals/ao3/${b.siteWorkId}`, { signal: 'more' }, t);
  const r = await s.call('GET', '/v1/discover/recommendations', undefined, t);
  assert.deepEqual(titles(r), ['Like B']);
  assert.equal(r.body.recommendations[0].reasons[0].explicit, true);
  assert.equal((await s.call('GET', `/v1/library/ao3/${a.siteWorkId}`, undefined, t)).body.signal, 'less', 'the library entry shows the signal');

  // "Do not learn from this one": the story stays on its shelf but stops steering.
  await s.call('PUT', `/v1/signals/ao3/${b.siteWorkId}`, { signal: 'exclude' }, t);
  await s.call('PUT', `/v1/signals/ao3/${a.siteWorkId}`, { signal: null }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Like A']);
  assert.equal((await s.call('GET', `/v1/library/ao3/${b.siteWorkId}`, undefined, t)).body.status, 'finished');
});

test('recommendations: "more like this" can be narrowed to a part of the story', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const src = story('Source', { ship: 'Ada/Bea', fandom: 'Fandom One', tags: ['Time Travel'] });
  const samePair = story('Same Pair Elsewhere', { ship: 'Ada/Bea', fandom: 'Fandom One', tags: ['Coffee Shop'] });
  const sameTrope = story('Same Trope Elsewhere', { ship: 'Cy/Dee', fandom: 'Fandom Two', tags: ['Time Travel'] });
  await s.call('POST', '/v1/observations', { works: [src, samePair, sameTrope] }, t);
  await s.call('PUT', `/v1/signals/ao3/${src.siteWorkId}`, { signal: 'more', aspects: ['tropes'] }, t);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Same Trope Elsewhere'], 'only the trope was asked for');
  assert.equal((await s.call('PUT', `/v1/signals/ao3/${src.siteWorkId}`, { aspects: ['nonsense'] }, t)).status, 400);
});

test('recommendations: exclusions and "not interested" always win; nothing crosses between readers', async () => {
  const s = setup();
  const t = await s.signUp('reader');
  const liked = story('Liked', { ship: 'Ada/Bea' });
  const fine = story('Fine', { ship: 'Ada/Bea', tags: ['Fluff'] });
  const dark = story('Dark', { ship: 'Ada/Bea', tags: ['Major Character Death'] });
  await s.call('POST', '/v1/observations', { works: [liked, fine, dark] }, t);
  await s.call('PUT', '/v1/library', { work: ref(liked), status: 'finished' }, t);
  assert.equal(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)).length, 2);

  assert.deepEqual((await s.call('PUT', '/v1/exclusions', { tags: ['major character death'] }, t)).body.tags, ['major character death']);
  assert.deepEqual(titles(await s.call('GET', '/v1/discover/recommendations', undefined, t)), ['Fine'], 'an excluded tag removes the story, whatever case it is typed in');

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
