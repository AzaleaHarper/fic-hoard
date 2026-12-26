// The test environment itself: that it starts empty, that its invented hoard is what it says,
// and that nothing of it is left when it is closed.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { parseHTML } from 'linkedom';
import { ao3, ofReadersList, onward } from '../../packages/core/src/index.ts';
import { asked, startHand } from './device.ts';
import { startHoard } from './hoard.ts';
import { listedId, listedOnEach, listPages } from './lists.ts';
import { catalogue, hoarded, sampleFic, seed, seedBehind, seedSample } from './seed.ts';
import { haltedList, haltedReader, paragraphs, refusedFic, refusedFicWait, refusedWords, signInCookie, signInPath, startSites, widePath } from './sites.ts';

test('an environment starts with one account and nothing else, and is gone when closed', async () => {
  const hoard = await startHoard();
  try {
    assert.deepEqual((await hoard.api('GET', '/library')).entries, []);
    assert.equal((await hoard.api('GET', '/account')).username, 'reader');
  } finally {
    await hoard.close();
  }
  await assert.rejects(fetch(`${hoard.origin}/v1/health`));
});

test('two environments share nothing', async () => {
  const [one, other] = await Promise.all([startHoard(), startHoard()]);
  try {
    await one.api('PUT', '/library', { work: { url: 'https://archiveofourown.org/works/1' } });
    assert.equal((await one.api('GET', '/library')).entries.length, 1);
    assert.deepEqual((await other.api('GET', '/library')).entries, []);
  } finally {
    await Promise.all([one.close(), other.close()]);
  }
});

test('the invented hoard: every fic on the shelf it is meant for, and others left to discover', async () => {
  const hoard = await startHoard();
  try {
    await seed(hoard);
    const entries: any[] = (await hoard.api('GET', '/library')).entries;
    const shelf = (id: string) => entries.find((entry) => entry.work.siteWorkId === id)?.status;
    assert.deepEqual(
      hoarded.map(({ fic }) => [fic.title, shelf(fic.siteWorkId)]),
      hoarded.map(({ fic, status }) => [fic.title, status]),
    );
    const found: any[] = (await hoard.api('GET', '/discover/search?limit=50')).works;
    assert.deepEqual(
      found.filter((work) => !work.shelf).map((work) => work.title).sort(),
      catalogue.map((fic) => fic.title as string).sort(),
    );
    assert.equal(found.filter((work) => work.shelf).length, hoarded.length);
  } finally {
    await hoard.close();
  }
});

test("the invented fic pages: each site's stand-in gives that site's pages by the site's own paths, and nothing else", async () => {
  const sites = await startSites();
  try {
    const page = async (host: string, path: string) => {
      const answer = await fetch(`${sites.origins[host]}${path}`);
      return { status: answer.status, text: await answer.text() };
    };
    const chapter = await page('archiveofourown.org', '/works/1234567/chapters/333');
    assert.equal(chapter.status, 200);
    assert.match(chapter.text, /An Invented Title/);
    assert.equal(chapter.text.match(/Invented paragraph \d+ of a sample chapter/g)?.length, paragraphs);
    assert.match((await page('archiveofourown.org', '/works/1234567/navigate')).text, /Chapter Index for/);
    assert.equal((await page('archiveofourown.org', '/tags/Example/works')).status, 200);
    assert.equal((await page('www.fanfiction.net', '/s/808/2/Some-Title')).status, 200);
    assert.equal((await page('m.fanfiction.net', '/s/808/2')).status, 200);
    assert.match((await page('www.fanfiction.net', '/j/0/0/0/')).text, /z-list/);
    assert.match((await page('www.fanfiction.net', '/cartoon/')).text, /list_output/);
    assert.equal((await page('archiveofourown.org', '/users/someone')).status, 404);
    assert.equal((await page('www.fanfiction.net', '/works/1234567/chapters/333')).status, 404);
    assert.deepEqual(sites.asked.slice(0, 2), ['archiveofourown.org /works/1234567/chapters/333', 'archiveofourown.org /works/1234567/navigate']);

    // A search for the words that are refused: answered as Archive of Our Own answers what it is asked too often (its own
    // answer, by its published code: "429 Too Many Requests", how long to wait, and two words), by that stand-in alone.
    const search = `/works/search?work_search%5Bquery%5D=${refusedWords.replaceAll(' ', '+')}`;
    const refused = await fetch(`${sites.origins['archiveofourown.org']}${search}`);
    assert.equal(refused.status, 429);
    assert.equal(refused.headers.get('retry-after'), '300');
    assert.match(refused.headers.get('content-type') ?? '', /^text\/plain/);
    assert.equal(await refused.text(), 'Retry later\n');
    assert.equal((await page('archiveofourown.org', '/works/search?work_search%5Bquery%5D=listed')).status, 200);
    assert.equal((await page('www.fanfiction.net', `/search/?keywords=${refusedWords.replaceAll(' ', '+')}`)).status, 200);

    // A page made for a wide screen says nothing of how wide a phone should lay it out.
    const wide = await (await fetch(`${sites.origins['www.fanfiction.net']}${widePath}`)).text();
    assert.match(wide, /width:900px/);
    assert.doesNotMatch(wide, /viewport/);
    // A browser that signs in on a stand-in is given a cookie to keep, and is known by it after.
    assert.deepEqual(sites.signedIn, []);
    const signIn = await fetch(`${sites.origins['archiveofourown.org']}${signInPath}`);
    const cookie = signIn.headers.get('set-cookie') ?? '';
    assert.match(cookie, new RegExp(`^${signInCookie}=[a-z]+; Max-Age=\\d+; Path=/`));
    await fetch(`${sites.origins['archiveofourown.org']}/works/1234567`, { headers: { cookie: `other=1; ${cookie.split(';')[0]}` } });
    await fetch(`${sites.origins['archiveofourown.org']}/works/1234567`, { headers: { cookie: 'other=1' } });
    assert.deepEqual(sites.signedIn, ['archiveofourown.org /works/1234567']);
    // What a test on a device is told of it, through the hand.
    const hand = await startHand({ sites, run: async () => '' });
    try {
      const told = (host: string) => fetch(`${hand.origin}/signed-in`, { method: 'POST', body: host }).then((answer) => answer.json());
      assert.deepEqual(await told('archiveofourown.org'), ['/works/1234567']);
      assert.deepEqual(await told('www.fanfiction.net'), []);
    } finally {
      await hand.close();
    }

    // What a test build of the app is given, for a device that reaches this machine by another name.
    const pairs = sites.standIns('10.0.2.2').split(',');
    assert.deepEqual(pairs.map((pair) => pair.split('=')[0]), ['archiveofourown.org', 'www.fanfiction.net', 'm.fanfiction.net', 'forums.spacebattles.com']);
    for (const pair of pairs) assert.match(pair, /=http:\/\/10\.0\.2\.2:\d+$/);
  } finally {
    await sites.close();
  }
  await assert.rejects(fetch(`${sites.origins['archiveofourown.org']}/works/1`));
});

test('the invented lists a reader keeps on Archive of Our Own are lists as the site draws them: each page leads to the next and the last ends; one reader\'s, of fics of its own, runs into "Retry later"', async () => {
  const sites = await startSites();
  try {
    const origin = sites.origins['archiveofourown.org'];
    // Read as the app and the browser script read a page there: by the site's adapter, at the site's own address.
    const read = async (path: string) => {
      const at = `https://archiveofourown.org${path}`;
      const answer = await fetch(`${origin}${path}`);
      const doc = parseHTML(await answer.text()).document as unknown as Document;
      return { status: answer.status, ids: ao3.parseListing(doc, at).map((work) => work.siteWorkId), onward: onward(ao3, doc, at), end: ao3.listEnd!(doc), ofList: ofReadersList(ao3, doc, at) };
    };
    const places = Array.from({ length: listedOnEach }, (_, at) => at + 1);
    for (const list of ['/users/wren/readings', '/users/wren/bookmarks', '/users/wren/readings?show=to-read']) {
      const all: string[] = [];
      let path: string | null = list;
      for (let page = 1; page <= listPages; page++) {
        const seen = await read(path!);
        assert.equal(seen.status, 200, path!);
        assert.deepEqual(seen.ids, places.map((place) => listedId(page, place)), path!);
        assert.equal(seen.ofList, true, path!);
        assert.equal(seen.end, page === listPages, path!);
        all.push(...seen.ids);
        // (On to the next page of the same list: Marked for Later stays Marked for Later.)
        if (page < listPages) assert.equal(seen.onward, `https://archiveofourown.org${list}${list.includes('?') ? '&' : '?'}page=${page + 1}`.replace(/\?(show=[^&]+)&(page=\d+)$/, '?$2&$1'));
        else assert.equal(seen.onward, null, `${path} is the last`);
        path = seen.onward && new URL(seen.onward).pathname + new URL(seen.onward).search;
      }
      assert.equal(new Set(all).size, listPages * listedOnEach, list);
    }
    // After the last page: a page that lists nothing, and is no page of a list.
    const beyond = await read(`/users/wren/readings?page=${listPages + 1}`);
    assert.deepEqual([beyond.status, beyond.ids, beyond.ofList], [200, [], false]);

    // The list that does not come to its end: fics of its own, and from its second page the way on leads to what the
    // site refuses to show.
    const first = await read(`/users/${haltedReader}/readings`);
    assert.deepEqual(first.ids, places.map((place) => listedId(1, place, haltedList)));
    assert.ok(!first.ids.some((id) => id === listedId(1, 1)));
    const second = await read(new URL(first.onward!).pathname + new URL(first.onward!).search);
    assert.deepEqual(second.ids, places.map((place) => listedId(2, place, haltedList)));
    const refusedAt = new URL(second.onward!);
    assert.equal(refusedAt.pathname, `/users/${haltedReader}/readings`);
    assert.ok([...refusedAt.searchParams.values()].includes(refusedWords));
    const refused = await fetch(`${origin}${refusedAt.pathname}${refusedAt.search}`);
    assert.equal(refused.status, 429);
    assert.equal(await refused.text(), 'Retry later\n');
  } finally {
    await sites.close();
  }
});

test('the fic in the hoard and its invented page give one number of chapters: what the app says of the fic does not depend on which of the two it asked', async () => {
  const sites = await startSites();
  try {
    const answer = await fetch(`${sites.origins['archiveofourown.org']}/works/${sampleFic.siteWorkId}/chapters/333`);
    const { document } = parseHTML(await answer.text());
    const page = ao3.parseWorkPage(document, `https://archiveofourown.org/works/${sampleFic.siteWorkId}/chapters/333`);
    assert.ok(page, 'the invented page is a fic\'s');
    assert.deepEqual(
      { posted: page.work.chaptersPosted, planned: page.work.chaptersPlanned ?? null, complete: page.work.complete },
      { posted: sampleFic.chaptersPosted, planned: sampleFic.chaptersPlanned, complete: sampleFic.complete },
    );
  } finally {
    await sites.close();
  }
});

test('the fic the invented pages are of can be put in the hoard, two chapters read', async () => {
  const hoard = await startHoard();
  try {
    await seedSample(hoard);
    const [entry]: any[] = (await hoard.api('GET', '/library')).entries;
    assert.equal(entry.work.title, sampleFic.title);
    assert.equal(entry.work.siteWorkId, '1234567');
    assert.equal(entry.lastChapter, 2);
    assert.equal(entry.status, 'reading');
  } finally {
    await hoard.close();
  }
});

test('a server behind the invented pages: a chapter read there is news, once; and a fic whose page is refused, with how long to wait', async () => {
  const sites = await startSites();
  const week = 8 * 86_400_000;
  let back = week;
  const hoard = await startHoard({ now: () => new Date(Date.now() - back) });
  try {
    await seedBehind(hoard);
    back = 0;
    const entries = async (): Promise<any[]> => (await hoard.api('GET', '/library')).entries;
    const before = await entries();
    assert.equal(before.length, 2);
    for (const entry of before) {
      assert.equal(entry.newChapters, 0);
      assert.ok(Date.now() - Date.parse(entry.work.observedAt) >= week);
    }
    const answer = await fetch(`${sites.origins['archiveofourown.org']}/works/${sampleFic.siteWorkId}`);
    const page = ao3.parseWorkPage(parseHTML(await answer.text()).document, `https://archiveofourown.org/works/${sampleFic.siteWorkId}`);
    await hoard.api('POST', '/observations', { works: [page!.work] });
    const told = (await entries()).find((entry) => entry.work.siteWorkId === sampleFic.siteWorkId);
    assert.equal(told.newChapters, 1);

    for (const host of ['www.fanfiction.net', 'm.fanfiction.net']) {
      const refused = await fetch(`${sites.origins[host]}/s/${refusedFic}/1/`);
      assert.equal(refused.status, 429);
      assert.equal(refused.headers.get('retry-after'), `${refusedFicWait}`);
      assert.equal((await fetch(`${sites.origins[host]}/s/9876543/1/`)).status, 200);
    }
  } finally {
    await hoard.close();
    await sites.close();
  }
});

test('what a test on a device asks for from outside the app: a share and an opened link, and nothing else', async () => {
  const ran: string[][] = [];
  const hand = await startHand({ run: async (args) => (ran.push(args), 'Status: ok') });
  const ask = (what: string, said: string, method = 'POST') => fetch(`${hand.origin}/${what}`, { method, body: method === 'POST' ? said : undefined }).then((answer) => answer.status);
  try {
    assert.equal(await ask('share', "A Fic - Chapter 1 https://archiveofourown.org/works/7654321 it's"), 200);
    assert.equal(await ask('open', 'https://archiveofourown.org/works/1234567/chapters/333'), 200);
    assert.deepEqual(ran, [
      ['shell', 'am', 'start', '-W', '-n', 'app.fichoard/.MainActivity', '-a', 'android.intent.action.SEND', '-t', 'text/plain', '--es', 'android.intent.extra.TEXT', String.raw`'A Fic - Chapter 1 https://archiveofourown.org/works/7654321 it'\''s'`],
      ['shell', 'am', 'start', '-W', '-n', 'app.fichoard/.MainActivity', '-a', 'android.intent.action.VIEW', '-d', `'https://archiveofourown.org/works/1234567/chapters/333'`],
    ]);
    // Not a link, not over https, with a gap in it, more than a line, nothing, another thing to do.
    for (const [what, said] of [['open', 'archiveofourown.org/works/1'], ['open', 'http://archiveofourown.org/works/1'], ['open', 'https://a b'], ['share', 'one\ntwo'], ['share', ''], ['install', 'x']] as const) {
      assert.equal(await ask(what, said), 400, `${what} ${JSON.stringify(said)}`);
    }
    assert.equal(await ask('share', 'x', 'GET'), 400);
    assert.equal(ran.length, 2);
    // A file of the app's own settings, by its name, and no other file.
    assert.deepEqual(asked('kept', 'fichoard'), ['shell', 'run-as', 'app.fichoard', 'cat', 'shared_prefs/fichoard.xml']);
    assert.equal(asked('kept', '../databases/x'), null);
    assert.equal(asked('kept', 'a b'), null);
    // What is said is one word to the device's shell, whatever is in it.
    assert.equal(asked('open', "https://archiveofourown.org/works/1';reboot;'")?.at(-1), String.raw`'https://archiveofourown.org/works/1'\'';reboot;'\'''`);
  } finally {
    await hand.close();
  }
});
