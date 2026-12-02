import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { parseHTML } from 'linkedom';
import { adapterFor, ao3, ffn, resolve, safeHtml, siteOf, summariseUpdate } from '../src/index.ts';
import { parseInfoLine } from '../src/adapters/ffn.ts';

function doc(name: string): Document {
  const html = readFileSync(new URL(`./fixtures/${name}`, import.meta.url), 'utf8');
  return parseHTML(html).document as unknown as Document;
}

test('resolve: recognises work URLs and ignores the rest', () => {
  assert.deepEqual(resolve('https://archiveofourown.org/works/1234567/chapters/89?view_adult=true')?.ref, {
    site: 'ao3', siteWorkId: '1234567', url: 'https://archiveofourown.org/works/1234567',
  });
  assert.equal(resolve('https://archiveofourown.org/collections/x/works/55')?.ref.siteWorkId, '55');
  assert.equal(resolve('https://m.fanfiction.net/s/9876543/4/Some-Title')?.ref.url, 'https://www.fanfiction.net/s/9876543/1/');
  assert.equal(resolve('https://archiveofourown.org/tags/Fluff/works'), null);
  assert.equal(resolve('https://example.org/works/1'), null);
  assert.equal(resolve('not a url'), null);
});

test('workUrl: canonical URLs, and ids that cannot be real are refused', () => {
  assert.equal(adapterFor('ao3')?.workUrl('42'), 'https://archiveofourown.org/works/42');
  assert.equal(adapterFor('ffn')?.workUrl('7'), 'https://www.fanfiction.net/s/7/1/');
  assert.equal(ao3.workUrl('42/../x'), null);
  assert.equal(adapterFor('nope'), null);
});

test('readUrl: the best place to open a fic at a chapter', () => {
  assert.equal(ffn.readUrl('7', 12), 'https://www.fanfiction.net/s/7/12/');
  assert.equal(ao3.readUrl('42', 1), 'https://archiveofourown.org/works/42');
  assert.equal(ao3.readUrl('42', 8), 'https://archiveofourown.org/works/42/navigate', 'AO3 chapters cannot be addressed by number');
  assert.equal(ao3.readUrl('x', 2), null);
});

test('ao3: chapter page of a work in progress', () => {
  const r = ao3.parseWorkPage(doc('ao3-work.html'), 'https://archiveofourown.org/works/1234567/chapters/333');
  assert.ok(r);
  assert.equal(r.chapterIndex, 3);
  assert.equal(r.entireWork, false);
  assert.deepEqual(r.work, {
    site: 'ao3', siteWorkId: '1234567', url: 'https://archiveofourown.org/works/1234567',
    title: 'An Invented Title',
    authors: [{ name: 'someone', url: 'https://archiveofourown.org/users/someone/pseuds/someone' }],
    fandoms: ['Example Fandom'],
    relationships: ['Ada Example/Bea Sample'],
    characters: ['Ada Example', 'Bea Sample'],
    tags: ['Slow Burn', 'Hurt/Comfort'],
    warnings: ['No Archive Warnings Apply'],
    categories: ['F/F', 'Gen'],
    rating: 'Teen And Up Audiences',
    language: 'English',
    summary: 'An invented summary, in two paragraphs.\n\nSecond paragraph,\nwith a line break.',
    words: 12345,
    chaptersPosted: 3,
    chaptersPlanned: null,
    complete: false,
    publishedAt: '2024-01-02',
    updatedAt: '2024-03-04',
    series: [{ name: 'Example Series', url: 'https://archiveofourown.org/series/777', position: 2 }],
  });
});

test('ao3: work id comes from the page when the URL is /chapters/N', () => {
  const r = ao3.parseWorkPage(doc('ao3-work.html'), 'https://archiveofourown.org/chapters/333');
  assert.equal(r?.work.siteWorkId, '1234567');
});

test('ao3: anonymous single-chapter work', () => {
  const r = ao3.parseWorkPage(doc('ao3-oneshot.html'), 'https://archiveofourown.org/works/42');
  assert.ok(r);
  assert.equal(r.chapterIndex, 1);
  assert.equal(r.work.complete, true);
  assert.deepEqual(r.work.authors, []);
  assert.deepEqual(r.work.fandoms, ['Example Fandom', 'Second Fandom']);
  assert.equal(r.work.updatedAt, '2023-12-25');
  assert.equal(r.work.chaptersPlanned, 1);
});

test('ao3: a page without work metadata is not a work', () => {
  assert.equal(ao3.parseWorkPage(doc('ao3-listing.html'), 'https://archiveofourown.org/works/1'), null);
});

test('ao3: listing page', () => {
  const works = ao3.parseListing(doc('ao3-listing.html'), 'https://archiveofourown.org/tags/x/works');
  assert.equal(works.length, 2, 'series bookmarks are skipped');
  const [a, b] = works;
  assert.equal(a!.siteWorkId, '111');
  assert.deepEqual(a!.authors.map((x) => x.name), ['aa', 'bb']);
  assert.equal(a!.rating, 'Mature');
  assert.deepEqual(a!.categories, ['F/M', 'Gen']);
  assert.deepEqual(a!.tags, ['Angst', 'Fluff']);
  assert.deepEqual(a!.relationships, ['Ada Example/Cy Other']);
  assert.equal(a!.words, 88001);
  assert.equal(a!.chaptersPosted, 20);
  assert.equal(a!.chaptersPlanned, 25);
  assert.equal(a!.complete, false);
  assert.equal(a!.updatedAt, '2024-03-04');
  assert.deepEqual(a!.series, [{ name: 'Listed Series', url: 'https://archiveofourown.org/series/42', position: 3 }]);
  assert.equal(b!.complete, true);
  assert.deepEqual(b!.authors, []);
  assert.equal(b!.updatedAt, '2023-12-31');
});

test('ffn: info line variants', () => {
  assert.deepEqual(parseInfoLine('Rated: Fiction K - English - Chapters: 2 - Words: 10 - Status: Complete - id: 1'), {
    rating: 'K', language: 'English', genres: [], characters: [], relationships: [], chapters: 2, words: 10, complete: true,
  });
  // No genre: the third field is characters, not a genre.
  assert.deepEqual(parseInfoLine('Rated: Fiction M - French - Ada E., Bea S. - Words: 500').characters, ['Ada E.', 'Bea S.']);
  assert.deepEqual(parseInfoLine('Rated: T - English - Hurt/Comfort - Words: 5').genres, ['Hurt/Comfort']);
  assert.deepEqual(parseInfoLine('Rated: T - English - Romance/Hurt/Comfort - Words: 5').genres, ['Romance', 'Hurt/Comfort']);
});

test('ffn: story page', () => {
  const r = ffn.parseWorkPage(doc('ffn-work.html'), 'https://www.fanfiction.net/s/9876543/4/An-Invented-Story');
  assert.ok(r);
  assert.equal(r.chapterIndex, 4);
  assert.deepEqual(r.work, {
    site: 'ffn', siteWorkId: '9876543', url: 'https://www.fanfiction.net/s/9876543/1/',
    title: 'An Invented Story',
    authors: [{ name: 'penname', url: 'https://www.fanfiction.net/u/4242/penname' }],
    fandoms: ['Example Fandom'],
    relationships: ['Ada E./Bea S.'],
    characters: ['Ada E.', 'Bea S.', 'Cy O.'],
    tags: ['Hurt/Comfort', 'Romance'],
    warnings: [],
    categories: [],
    rating: 'T',
    language: 'English',
    words: 34567,
    chaptersPosted: 12,
    chaptersPlanned: null,
    complete: false,
    summary: 'An invented story summary.',
    updatedAt: '2024-03-04',
    publishedAt: '2023-01-02',
    series: [],
  });
});

test('ffn: listing page', () => {
  const works = ffn.parseListing(doc('ffn-listing.html'), 'https://www.fanfiction.net/u/1/x');
  assert.equal(works.length, 2);
  const [a, b] = works;
  assert.equal(a!.siteWorkId, '555');
  assert.deepEqual(a!.fandoms, ['Example Fandom']);
  assert.equal(a!.rating, 'K+');
  assert.equal(a!.language, 'English');
  assert.deepEqual(a!.tags, ['Adventure']);
  assert.deepEqual(a!.characters, ['Ada E.']);
  assert.equal(a!.chaptersPosted, 9);
  assert.equal(a!.chaptersPlanned, 9);
  assert.equal(a!.complete, true);
  assert.equal(a!.words, 20100);
  assert.equal(b!.language, 'Spanish');
  assert.equal(b!.chaptersPosted, 1);
  assert.equal(b!.complete, false);
  assert.equal(b!.publishedAt, b!.updatedAt);
});

test('summariseUpdate: what a reader is told', () => {
  assert.deepEqual(
    summariseUpdate({ chaptersPosted: 14, words: 50000, complete: false }, { chaptersPosted: 20, words: 81000, complete: true }, 14),
    { newChapters: 6, unreadChapters: 6, wordsAdded: 31000, becameComplete: true },
  );
  assert.deepEqual(
    summariseUpdate({ chaptersPosted: 3, complete: false }, { chaptersPosted: 3, complete: false }, 1),
    { newChapters: 0, unreadChapters: 2, wordsAdded: undefined, becameComplete: false },
  );
});

test('listingAnchors and chapterEnd: where a client can attach to the page', () => {
  assert.deepEqual(ao3.listingAnchors(doc('ao3-listing.html')).map((a) => [a.siteWorkId, a.anchor.tagName]), [['111', 'H4'], ['222', 'H4']]);
  assert.deepEqual(ffn.listingAnchors(doc('ffn-listing.html')).map((a) => a.siteWorkId), ['555', '666']);
  const end = ao3.chapterEnd(doc('ao3-work.html'));
  assert.deepEqual([end?.element.id, end?.edge], ['chapters', 'bottom'], 'without the comments block, the end is the bottom of the text');
  const ffnEnd = ffn.chapterEnd(doc('ffn-work.html'));
  assert.deepEqual([ffnEnd?.element.id, ffnEnd?.edge], ['storytext', 'bottom']);
  assert.equal(ffn.chapterEnd(doc('ffn-listing.html')), null, 'a listing has no chapter to finish');
});

test('siteOf: any page of a supported site', () => {
  assert.equal(siteOf('https://archiveofourown.org/tags/Fluff/works')?.site, 'ao3');
  assert.equal(siteOf('https://m.fanfiction.net/book/')?.site, 'ffn');
  assert.equal(siteOf('https://example.org/works/1'), null);
  assert.equal(siteOf('nonsense'), null);
});

test('summaries: the fic\'s own, as plain text with its paragraphs', () => {
  const page = ao3.parseWorkPage(doc('ao3-work.html'), 'https://archiveofourown.org/works/1234567/chapters/333');
  assert.equal(page?.work.summary, 'An invented summary, in two paragraphs.\n\nSecond paragraph,\nwith a line break.', 'the work\'s summary, not the chapter\'s');
  assert.equal(ao3.parseWorkPage(doc('ao3-oneshot.html'), 'https://archiveofourown.org/works/7654321')?.work.summary, undefined, 'no summary is not an empty one');
  assert.deepEqual(ao3.parseListing(doc('ao3-listing.html'), 'https://archiveofourown.org/tags/x/works').map((w) => w.summary), ['An invented listing summary.', undefined]);
  assert.equal(ffn.parseWorkPage(doc('ffn-work.html'), 'https://www.fanfiction.net/s/9876543/4/An-Invented-Story')?.work.summary, 'An invented story summary.');
  assert.deepEqual(ffn.parseListing(doc('ffn-listing.html'), 'https://www.fanfiction.net/u/1/x').map((w) => w.summary), ['First invented summary.', 'Second invented summary.']);
});

test('ffn: the phone site, story page', () => {
  const r = ffn.parseWorkPage(doc('ffn-m-work.html'), 'https://m.fanfiction.net/s/9876543/4/');
  assert.ok(r);
  assert.equal(r.chapterIndex, 4);
  assert.deepEqual(r.work, {
    site: 'ffn', siteWorkId: '9876543', url: 'https://www.fanfiction.net/s/9876543/1/',
    title: 'An Invented Phone Story',
    authors: [{ name: 'penname', url: 'https://www.fanfiction.net/u/4242/' }],
    fandoms: ['Example Fandom'],
    relationships: ['Ada E./Bea S.'],
    characters: ['Ada E.', 'Bea S.', 'Cy O.'],
    tags: ['Hurt/Comfort', 'Romance'],
    warnings: [], categories: [],
    rating: 'T', language: 'English',
    words: 34000, wordsRounded: true,
    chaptersPosted: 12, chaptersPlanned: 12, complete: true,
    series: [],
    publishedAt: '2023-01-02', updatedAt: '2024-03-04',
  });
  const end = ffn.chapterEnd(doc('ffn-m-work.html'));
  assert.deepEqual([end?.element.id, end?.edge], ['storycontent', 'bottom']);
});

test('ffn: the phone site, a story with one chapter', () => {
  const w = ffn.parseWorkPage(doc('ffn-m-oneshot.html'), 'https://m.fanfiction.net/s/4444/1/')?.work;
  assert.ok(w);
  assert.deepEqual(
    [w.title, w.chaptersPosted, w.chaptersPlanned, w.complete, w.words, w.wordsRounded, w.tags, w.characters, w.publishedAt, w.updatedAt],
    ['An Invented Short', 1, null, false, 397, undefined, ['Humor'], ['Ada E.'], '2023-01-02', '2023-01-02'],
  );
});

test('ffn: the phone site, listing page', () => {
  const page = doc('ffn-m-listing.html');
  const works = ffn.parseListing(page, 'https://m.fanfiction.net/book/Example-Fandom/');
  assert.deepEqual(works.map((w) => [w.siteWorkId, w.title, w.authors[0]?.name, w.fandoms, w.rating, w.language, w.tags, w.chaptersPosted, w.words, w.wordsRounded, w.complete, w.summary, w.updatedAt, w.publishedAt]), [
    ['555', 'First Phone Story', 'pen one', ['Example Fandom'], 'T', 'English', ['Adventure', 'Family'], 7, 39000, true, false, 'First invented phone summary.', '2024-03-04', '2023-01-02'],
    ['666', 'Second Phone Story', 'pen two', ['Example Fandom'], 'K+', 'English', [], 1, 950, undefined, true, 'Second invented phone summary.', '2023-01-02', '2023-01-02'],
  ]);
  assert.deepEqual(works[0]!.relationships, ['Ada E./Bea S.']);
  assert.deepEqual(works[0]!.characters, ['Ada E.', 'Bea S.', 'Cy O.']);
  assert.deepEqual(ffn.listingAnchors(page).map((a) => [a.siteWorkId, a.anchor.textContent]), [['555', 'First Phone Story'], ['666', 'Second Phone Story']]);
  assert.equal(ffn.chapterEnd(page), null);
});

test('reader view: chapter text comes out as formatting only', () => {
  const page = doc('reader-unsafe.html');
  const html = safeHtml(page.querySelector('#text'), 'https://archiveofourown.org/works/1/chapters/2', { skip: '.landmark' });
  assert.equal(html, [
    '<p style="color:red">Plain &amp; <em>stressed</em> and <strong>strong</strong>.</p>',
    '<p class="ta-center">* * *</p>',
    '<div class="ta-center">centred the old way</div>',
    '<p>A <a href="https://archiveofourown.org/works/9">relative link</a>, a bad link, <img src="https://example.org/a.png" alt="a picture" loading="lazy">, <img src="https://example.org/lazy.jpg" alt="lazy" loading="lazy"> and a plain picture name.</p>',
    '<p class="embed"><a href="https://www.example.org/embed/1">example.org</a></p>',
    '<h3>A heading</h3>',
    '<blockquote><p>quoted</p></blockquote>',
    '<span style="color:#00aa00;font-size:1.5em"><p>shown text</p></span>',
    '<p><span style="font-size:1.5em;text-decoration:underline;font-weight:bold">big underlined</span> <span title="a translation">mot</span> <u>u</u> <s>s</s></p>',
  ].join(''));
  for (const bad of ['googlesyndication', 'script', 'onclick', 'onerror', 'javascript:', 'iframe', 'class="x"', 'Chapter Text', '<form', '<input', 'position', 'url(', 'expression', 'data:']) assert.equal(html.includes(bad), false, bad);
});

test('ao3: the chapter on a page, for a reader view', () => {
  const page = doc('ao3-work.html');
  const r = ao3.readChapters(page, 'https://archiveofourown.org/works/1234567/chapters/333');
  assert.ok(r);
  assert.equal(r.parts.length, 1);
  assert.deepEqual(r.parts[0]!.before.map((n) => [n.label, n.content.textContent?.trim()]), [['Summary', "a chapter's own summary, which is not the story's"]]);
  assert.equal(safeHtml(r.parts[0]!.text, 'https://archiveofourown.org/', { skip: r.skip }), '<p>placeholder</p>');
  assert.equal(ao3.readChapters(doc('ao3-listing.html'), 'https://archiveofourown.org/works'), null);
  const one = ao3.readChapters(doc('ao3-oneshot.html'), 'https://archiveofourown.org/works/42');
  assert.equal(one?.parts.length, 1);
  assert.deepEqual([one?.prev, one?.next], [undefined, undefined]);
});

test('ffn: the chapter on a page, for a reader view, on both layouts', () => {
  const wide = ffn.readChapters(doc('ffn-work.html'), 'https://www.fanfiction.net/s/9876543/4/An-Invented-Story');
  assert.deepEqual([wide?.parts[0]!.text.id, wide?.parts[0]!.title, wide?.prev, wide?.next],
    ['storytext', 'Chapter 4', 'https://www.fanfiction.net/s/9876543/3/', 'https://www.fanfiction.net/s/9876543/5/']);
  const phone = ffn.readChapters(doc('ffn-m-work.html'), 'https://m.fanfiction.net/s/9876543/4/');
  assert.deepEqual([phone?.parts[0]!.text.id, phone?.parts[0]!.title, phone?.prev, phone?.next],
    ['storycontent', 'Chapter 4: An Invented Chapter', 'https://www.fanfiction.net/s/9876543/3/', 'https://www.fanfiction.net/s/9876543/5/']);
  // The advertisement the site puts between two paragraphs is no part of the chapter.
  assert.equal(safeHtml(phone!.parts[0]!.text, 'https://m.fanfiction.net/s/9876543/4/', { skip: phone!.skip }), '<p>placeholder</p><p>second placeholder</p>');
  const short = ffn.readChapters(doc('ffn-m-oneshot.html'), 'https://m.fanfiction.net/s/4444/1/');
  assert.deepEqual([short?.parts[0]!.title, short?.prev, short?.next], [undefined, undefined, undefined]);
  assert.equal(ffn.readChapters(doc('ffn-m-listing.html'), 'https://m.fanfiction.net/book/Example-Fandom/'), null);
});
