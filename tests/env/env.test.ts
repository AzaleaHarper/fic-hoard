// The test environment itself: that it starts empty, that its invented hoard is what it says,
// and that nothing of it is left when it is closed.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { startHoard } from './hoard.ts';
import { catalogue, hoarded, sampleFic, seed, seedSample } from './seed.ts';
import { paragraphs, startSites } from './sites.ts';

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
    assert.equal((await page('archiveofourown.org', '/users/someone')).status, 404);
    assert.equal((await page('www.fanfiction.net', '/works/1234567/chapters/333')).status, 404);
    assert.deepEqual(sites.asked.slice(0, 2), ['archiveofourown.org /works/1234567/chapters/333', 'archiveofourown.org /works/1234567/navigate']);

    // What a test build of the app is given, for a device that reaches this machine by another name.
    const pairs = sites.standIns('10.0.2.2').split(',');
    assert.deepEqual(pairs.map((pair) => pair.split('=')[0]), ['archiveofourown.org', 'www.fanfiction.net', 'm.fanfiction.net']);
    for (const pair of pairs) assert.match(pair, /=http:\/\/10\.0\.2\.2:\d+$/);
  } finally {
    await sites.close();
  }
  await assert.rejects(fetch(`${sites.origins['archiveofourown.org']}/works/1`));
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
