// The test environment itself: that it starts empty, that its invented hoard is what it says,
// and that nothing of it is left when it is closed.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { startHoard } from './hoard.ts';
import { catalogue, hoarded, seed } from './seed.ts';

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
