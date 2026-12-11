import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { parseHTML } from 'linkedom';
import { adapterFor, resolve, sb, siteOf, sv } from '../src/index.ts';
import { forumCount } from '../src/adapters/xenforo.ts';

function doc(name: string): Document {
  const html = readFileSync(new URL(`./fixtures/${name}`, import.meta.url), 'utf8');
  return parseHTML(html).document as unknown as Document;
}

const THREAD = 'https://forums.spacebattles.com/threads/the-lantern-keeper-original-fantasy.4242/';

test('forums: a thread is a fic, whatever its address says around the number', () => {
  for (const url of [
    THREAD,
    'https://forums.spacebattles.com/threads/4242/',
    'https://forum.spacebattles.com/threads/the-lantern-keeper-original-fantasy.4242/page-7#post-9002',
    `${THREAD}reader/page-2#chapter-14`,
    `${THREAD}threadmarks?threadmark_category=16`,
  ]) {
    assert.deepEqual(resolve(url)?.ref, { site: 'sb', siteWorkId: '4242', url: 'https://forums.spacebattles.com/threads/4242/' }, url);
  }
  assert.equal(resolve('https://forums.sufficientvelocity.com/threads/a-quest.99/')?.ref.site, 'sv');
  assert.equal(resolve('https://forums.spacebattles.com/posts/9002/'), null, 'a post alone does not say its thread');
  assert.equal(resolve('https://forums.spacebattles.com/forums/creative-writing.18/'), null);
  assert.equal(resolve('https://spacebattles.com.example.org/threads/x.1/'), null);
  assert.equal(siteOf('https://forums.spacebattles.com/search/1/?q=x')?.site, 'sb');
  assert.equal(adapterFor('sv'), sv);
});

test('forums: chapter N is on reader page ceil(N/10), named after the "#"', () => {
  assert.equal(sb.readUrl('4242', 1), 'https://forums.spacebattles.com/threads/4242/reader/#chapter-1');
  assert.equal(sb.readUrl('4242', 10), 'https://forums.spacebattles.com/threads/4242/reader/#chapter-10');
  assert.equal(sb.readUrl('4242', 14), 'https://forums.spacebattles.com/threads/4242/reader/page-2#chapter-14');
  assert.equal(sb.readUrl('nope', 3), null);
  assert.equal(sb.workUrl('4242'), 'https://forums.spacebattles.com/threads/4242/');
  assert.equal(sb.workUrl('42x'), null);
});

test('forums: the thread page gives the fic, its kinds of tag, and how far it has got', () => {
  const read = sb.parseWorkPage(doc('sb-thread.html'), THREAD);
  assert.ok(read);
  const w = read.work;
  assert.equal(w.title, 'The Lantern Keeper (Original/Fantasy)', 'the forum\'s "Complete" label is not part of the title');
  assert.deepEqual(w.authors, [{ name: 'Quillfeather', url: 'https://forums.spacebattles.com/members/quillfeather.777/' }]);
  assert.deepEqual(w.fandoms, ['lighthouse world'], 'a fandom typed in a post is the writer\'s, not the thread\'s');
  assert.deepEqual(w.characters, ['mira vell']);
  assert.deepEqual(w.tags, ['adventure', 'slow burn']);
  assert.equal(w.chaptersPosted, 12);
  assert.equal(w.chaptersPlanned, 12);
  assert.equal(w.complete, true, 'the status box says Complete; a writer\'s own "Incomplete" in a post changes nothing');
  assert.equal(w.publishedAt, '2023-04-01');
  assert.equal(w.updatedAt, undefined, 'the thread page does not say when its newest threadmark was');
  assert.equal(read.chapterIndex, undefined, 'a thread page is not one chapter');
  assert.equal(read.entireWork, false);
});

test('forums: a reader page is read one chapter at a time', () => {
  const d = doc('sb-reader.html');
  const at = (hash: string) => `${THREAD}reader/page-2${hash}`;
  const read = sb.parseWorkPage(d, at('#chapter-12'));
  assert.equal(read?.chapterIndex, 12);
  assert.equal(read?.work.chaptersPosted, undefined, 'a later reader page does not say how many');
  assert.equal(read?.work.chaptersPlanned, undefined, '... nor whether it is complete: nothing is said');
  assert.equal(read?.work.updatedAt, undefined, 'a reader page with a page after it does not have the newest threadmark');
  const lastPage = readFileSync(new URL('./fixtures/sb-reader.html', import.meta.url), 'utf8').replace(/<a class="pageNav-jump pageNav-jump--next"[^>]*>Next<\/a>/, '');
  const last = parseHTML(lastPage).document as unknown as Document;
  assert.equal(sb.parseWorkPage(last, at('#chapter-12'))?.work.updatedAt, '2024-01-10', 'the last reader page: the day its newest threadmarked post was posted, not last edited (2024-02-01)');
  assert.equal(sb.parseWorkPage(d, at(''))?.chapterIndex, 11, 'no chapter named: the first on the page');
  assert.equal(sb.parseWorkPage(d, at('#chapter-40'))?.chapterIndex, 11, 'a chapter not on this page: the first on it');

  const ch = sb.readChapters(d, at('#chapter-12'));
  assert.ok(ch);
  assert.equal(ch.parts.length, 1);
  assert.equal(ch.parts[0]!.title, 'Chapter 12');
  assert.match(ch.parts[0]!.text.textContent ?? '', /chapter 12\./);
  assert.equal(ch.prev, 'https://forums.spacebattles.com/threads/4242/reader/page-2#chapter-11', 'the one before is on this page: no load');
  assert.equal(ch.next, 'https://forums.spacebattles.com/threads/4242/reader/page-2#chapter-13');
  assert.equal(sb.readChapters(d, at('#chapter-11'))?.prev, 'https://forums.spacebattles.com/threads/4242/reader/#chapter-10', 'the one before is on the page before');
  assert.equal(sb.readChapters(d, at('#chapter-20'))?.next, 'https://forums.spacebattles.com/threads/4242/reader/page-3#chapter-21', 'there is a next page');
  assert.ok(ch.skip && ch.parts[0]!.text.querySelector(ch.skip), 'the forum\'s "Click to expand" bar is not the writer\'s');
  assert.equal(sb.readChapters(doc('sb-thread.html'), THREAD), null, 'a thread page (comments and all) is no chapter');
});

test('forums: the last chapter of the last reader page has nothing after it', () => {
  const html = readFileSync(new URL('./fixtures/sb-reader.html', import.meta.url), 'utf8').replace(/<a class="pageNav-jump pageNav-jump--next"[^>]*>Next<\/a>/, '');
  const d = parseHTML(html).document as unknown as Document;
  assert.equal(sb.readChapters(d, `${THREAD}reader/page-2#chapter-20`)?.next, undefined);
  assert.equal(sb.nextPage!(d, `${THREAD}reader/page-2`), null);
});

test('forums: a forum list and a search are listings; the pinned rules are not fics', () => {
  const d = doc('sb-listing.html');
  const works = sb.parseListing(d, 'https://forums.spacebattles.com/forums/creative-writing.18/');
  assert.deepEqual(works.map((w) => w.siteWorkId), ['4242', '5151']);
  const [first, second] = works;
  assert.equal(first!.title, 'The Lantern Keeper (Original/Fantasy)');
  assert.deepEqual(first!.authors.map((a) => a.name), ['Quillfeather']);
  assert.deepEqual(first!.fandoms, ['lighthouse world']);
  assert.deepEqual(first!.tags, ['adventure']);
  assert.equal(first!.updatedAt, '2024-02-01', 'the newest threadmark, not the latest reply (2024-12-03)');
  assert.equal(first!.words, 130_000);
  assert.equal(first!.wordsRounded, true, '"130k" is a rounded count');
  assert.equal(first!.chaptersPosted, 14);
  assert.equal(first!.summary, 'A keeper of a lighthouse at the edge of the invented world finds that the light calls ships no map has drawn.', 'the whole summary, not the snippet');
  assert.equal(first!.chaptersPlanned, undefined, 'a list does not say whether a fic is complete');
  // Likes, watchers, replies and views, by the names every site's counts are kept under.
  assert.deepEqual([first!.likes, first!.follows, first!.comments, first!.hits], [166, 21, 40, 2000]);
  assert.equal(second!.likes, undefined);
  assert.deepEqual(second!.authors.map((a) => a.name), ['Plumtree']);
  assert.deepEqual(sb.listingAnchors(d).map((a) => a.siteWorkId), ['1', '4242', '5151'], 'every row is marked, the rules too: marks say only what is hoarded');
  assert.equal(sb.nextPage!(d, 'https://forums.spacebattles.com/forums/creative-writing.18/'), 'https://forums.spacebattles.com/forums/creative-writing.18/page-2?order=last_threadmark&direction=desc');
});

test('forums: a moment written as data-time (Sufficient Velocity) is read as one written as data-timestamp (SpaceBattles)', () => {
  // The same pages as Sufficient Velocity writes them: each moment as data-time.
  const asSv = (name: string, change = (html: string) => html) => {
    const html = change(readFileSync(new URL(`./fixtures/${name}`, import.meta.url), 'utf8')).replaceAll(' data-timestamp=', ' data-time=');
    assert.ok(html.includes(' data-time=') && !html.includes('data-timestamp'), name);
    return parseHTML(html).document as unknown as Document;
  };
  const [first] = sb.parseListing(asSv('sb-listing.html'), 'https://forums.spacebattles.com/forums/creative-writing.18/');
  assert.equal(first!.updatedAt, '2024-02-01', 'the newest threadmark, not the latest reply (2024-12-03)');
  assert.equal(sb.parseWorkPage(asSv('sb-thread.html'), THREAD)?.work.publishedAt, '2023-04-01');
  const last = asSv('sb-reader.html', (html) => html.replace(/<a class="pageNav-jump pageNav-jump--next"[^>]*>Next<\/a>/, ''));
  assert.equal(sb.parseWorkPage(last, `${THREAD}reader/page-2#chapter-12`)?.work.updatedAt, '2024-01-10', 'the last reader page: the day its newest threadmarked post was posted, not last edited (2024-02-01)');
});

test('forums: counts as the forum writes them', () => {
  assert.deepEqual(forumCount('1,063'), { n: 1063, rounded: false });
  assert.deepEqual(forumCount('130k'), { n: 130_000, rounded: true });
  assert.deepEqual(forumCount('9.1K'), { n: 9_100, rounded: true });
  assert.deepEqual(forumCount('1.2m'), { n: 1_200_000, rounded: true });
  assert.deepEqual(forumCount('lots'), { rounded: false });
  assert.deepEqual(forumCount(undefined), { rounded: false });
});
