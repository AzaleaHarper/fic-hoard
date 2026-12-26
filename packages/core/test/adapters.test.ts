import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { parseHTML } from 'linkedom';
import { adapterFor, adapters, ao3, ffn, ofReadersList, onward, onwardOf, resolve, safeHtml, siteOf, summariseUpdate } from '../src/index.ts';
import { parseInfoLine, parseMobileInfo } from '../src/adapters/ffn.ts';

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
  assert.equal(ao3.readUrl('42', 8), 'https://archiveofourown.org/works/42/navigate#chapter-8', 'AO3 chapters cannot be addressed by number: the chapter list, with the chapter named');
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
    // Kudos and hits; the page shows no bookmarks or comments yet.
    likes: 40,
    hits: 1000,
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
  // Kudos, bookmarks, comments and hits, by the names every site's counts are kept under.
  assert.deepEqual([a!.likes, a!.follows, a!.comments, a!.hits], [300, 45, 1204, 12345]);
  assert.equal(b!.complete, true);
  assert.deepEqual([b!.likes, b!.follows, b!.comments, b!.hits], [undefined, undefined, undefined, undefined]);
  assert.deepEqual(b!.authors, []);
  assert.equal(b!.updatedAt, '2023-12-31');
});

// (A series' page is one more list of fics, in a list that is itself called "series".)
test('ao3: the page of a series: its fics, each with its place in that series and no more', () => {
  const page = doc('ao3-listing.html');
  page.querySelector('ol.work.index')!.setAttribute('class', 'series work index group');
  page.querySelector('ol.work.index')!.outerHTML = page.querySelector('ol.work.index')!.outerHTML.replace(/^<ol/, '<ul').replace(/<\/ol>$/, '</ul>');
  assert.ok(page.querySelector('ul.series.work > li.blurb'), 'the page is as a series has it');
  const works = ao3.parseListing(page, 'https://archiveofourown.org/series/42');
  assert.deepEqual(works.map((w) => [w.siteWorkId, w.series]), ao3.parseListing(doc('ao3-listing.html'), 'https://archiveofourown.org/tags/x/works').map((w) => [w.siteWorkId, w.series]));
  assert.deepEqual(works[0]!.series, [{ name: 'Listed Series', url: 'https://archiveofourown.org/series/42', position: 3 }]);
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
    // Favs, Follows and Reviews.
    likes: 80,
    follows: 70,
    comments: 90,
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
  // Favs, Follows and Reviews.
  assert.deepEqual([a!.likes, a!.follows, a!.comments], [6, 7, 5]);
  assert.equal(b!.language, 'Spanish');
  assert.equal(b!.likes, undefined);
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

test('nextPage: a listing that goes on says where; the last page, a page without a pager and a pager in a summary do not', () => {
  const page = (pager: string): Document => parseHTML(`<html><body><ol class="work index group"></ol>${pager}</body></html>`).document as unknown as Document;
  assert.equal(ao3.nextPage!(doc('ao3-listing.html'), 'https://archiveofourown.org/tags/x/works'), 'https://archiveofourown.org/tags/Example/works?page=2');
  assert.equal(ao3.nextPage!(page('<ol class="pagination actions pagy"><li class="next"><a href="/users/someone/readings?page=3&amp;show=to-read">Next</a></li></ol>'), 'https://archiveofourown.org/users/someone/readings?page=2&show=to-read'), 'https://archiveofourown.org/users/someone/readings?page=3&show=to-read');
  assert.equal(ao3.nextPage!(page('<ol class="pagination actions pagy"><li class="next"><span class="disabled">Next</span></li></ol>'), 'https://archiveofourown.org/tags/x/works?page=9'), null);
  assert.equal(ao3.nextPage!(page(''), 'https://archiveofourown.org/tags/x/works'), null);
  assert.equal(ao3.nextPage!(page('<blockquote class="userstuff summary"><ol class="pagination"><li class="next"><a href="/works/999">Next</a></li></ol></blockquote>'), 'https://archiveofourown.org/tags/x/works'), null);
  assert.equal(ao3.nextPage!(page('<ol class="pagination"><li class="next"><a href="https://elsewhere.example/page">Next</a></li></ol>'), 'https://archiveofourown.org/tags/x/works'), null);
});

test('readersList and onwardOf: which lists are gone through by themselves, and where each goes on: the cases the app is checked against too (fixtures/lists.json)', () => {
  const { rows } = JSON.parse(readFileSync(new URL('./fixtures/lists.json', import.meta.url), 'utf8')) as {
    rows: { at: string; next: string | null; list: boolean; onward: string | null }[];
  };
  assert.ok(rows.some((r) => r.onward) && rows.some((r) => r.list && !r.onward) && rows.some((r) => !r.list));
  for (const row of rows) {
    // Whichever site the address is on (or none): no adapter takes such a list for its own but the one it belongs to.
    assert.equal(adapters.some((a) => a.readersList?.(row.at) === true), row.list, `list: ${row.at}`);
    assert.equal(ao3.readersList!(row.at), row.list, `ao3 list: ${row.at}`);
    for (const adapter of adapters) {
      assert.equal(onwardOf(adapter, row.at, row.next), adapter === ao3 ? row.onward : null, `${adapter.site} onward: ${row.at} -> ${row.next}`);
    }
  }
});

test('onward: a reader\'s list goes on to what its own pager says is next; a fandom\'s list with the same pager does not', () => {
  const page = (pager: string): Document => parseHTML(`<html><body><ol class="reading work index group"></ol>${pager}</body></html>`).document as unknown as Document;
  const pager = (href: string) => `<ol class="pagination actions pagy"><li class="next"><a href="${href}">Next</a></li></ol>`;
  assert.equal(onward(ao3, page(pager('/users/someone/readings?page=3&amp;show=to-read')), 'https://archiveofourown.org/users/someone/readings?page=2&show=to-read'), 'https://archiveofourown.org/users/someone/readings?page=3&show=to-read');
  assert.equal(onward(ao3, page('<ol class="pagination actions pagy"><li class="next"><span class="disabled">Next</span></li></ol>'), 'https://archiveofourown.org/users/someone/readings?page=9'), null);
  assert.equal(onward(ao3, page(''), 'https://archiveofourown.org/users/someone/readings'), null);
  // (A pager that leads off the list, which a page's own script could have put there.)
  assert.equal(onward(ao3, page(pager('/tags/Example/works?page=2')), 'https://archiveofourown.org/users/someone/readings'), null);
  assert.equal(onward(ao3, doc('ao3-listing.html'), 'https://archiveofourown.org/tags/Example/works'), null);
  assert.equal(ao3.nextPage!(doc('ao3-listing.html'), 'https://archiveofourown.org/tags/Example/works'), 'https://archiveofourown.org/tags/Example/works?page=2');
});

test('readersList: only Archive of Our Own\'s lists are gone through by themselves', () => {
  assert.deepEqual(adapters.filter((a) => a.readersList).map((a) => a.site), ['ao3']);
});

test('onwardOf: the next page of a list is on the same site as this one, whatever a site takes for a list its reader keeps', () => {
  // (Archive of Our Own's own rule names its site, so a way on to another site never passes it. The rule of going on holds
  // for a site whose own rule would not.)
  const anywhere = { ...ao3, readersList: (url: string) => /^\/users\/[^/]+\/readings$/.test(new URL(url).pathname) };
  const here = 'https://archiveofourown.org/users/wren/readings';
  assert.equal(onwardOf(anywhere, here, `${here}?page=2`), `${here}?page=2`);
  assert.equal(onwardOf(anywhere, here, 'https://elsewhere.example/users/wren/readings?page=2'), null);
  assert.equal(onwardOf(anywhere, here, 'http://archiveofourown.org/users/wren/readings?page=2'), null);
});

test('listEnd: the last page of a listing says so with the site\'s own way on, which leads no further; a page with a way on, with none drawn, or with one in a summary only does not', () => {
  const page = (pager: string): Document => parseHTML(`<html><body><ol class="reading work index group"></ol>${pager}</body></html>`).document as unknown as Document;
  const last = '<ol class="pagination actions pagy"><li class="next"><span class="disabled">Next</span></li></ol>';
  assert.equal(ao3.listEnd!(page(last)), true);
  assert.equal(ao3.listEnd!(page('<ol class="pagination actions pagy"><li class="next"><a href="/users/someone/readings?page=3">Next</a></li></ol>')), false);
  assert.equal(ao3.listEnd!(page('')), false);
  // (What a writer put in a summary is not the site's way on.)
  assert.equal(ao3.listEnd!(page(`<blockquote class="userstuff summary">${last}</blockquote>`)), false);
  assert.equal(ao3.listEnd!(doc('ao3-listing.html')), false);
  assert.deepEqual(adapters.filter((a) => a.listEnd).map((a) => a.site), ['ao3']);
});

test('ofReadersList: a page of a list its reader keeps is where that list goes on or ends, at such a list\'s address and nowhere else', () => {
  const page = (pager: string): Document => parseHTML(`<html><body><ol class="bookmark index group"></ol>${pager}</body></html>`).document as unknown as Document;
  const pager = (next: string) => `<ol class="pagination actions pagy"><li class="next">${next}</li></ol>`;
  const on = pager('<a href="/users/someone/bookmarks?page=3">Next</a>');
  const last = pager('<span class="disabled">Next</span>');
  const list = 'https://archiveofourown.org/users/someone/bookmarks?page=2';
  assert.equal(ofReadersList(ao3, page(on), list), true);
  assert.equal(ofReadersList(ao3, page(last), list), true);
  // No way on drawn at all: what the site shows there instead of the list, when it asks to wait or to sign in.
  assert.equal(ofReadersList(ao3, page(''), list), false);
  // A way on that leads off the list is neither its next page nor its end.
  assert.equal(ofReadersList(ao3, page(pager('<a href="/tags/Example/works?page=3">Next</a>')), list), false);
  // Elsewhere on the site, a fandom's list, the same pages are none of a reader's list.
  for (const drawn of [on, last]) assert.equal(ofReadersList(ao3, page(drawn), 'https://archiveofourown.org/tags/Example/works?page=2'), false);
  // And no other site has such a list.
  for (const adapter of adapters) if (adapter !== ao3) for (const drawn of [on, last]) assert.equal(ofReadersList(adapter, page(drawn), list), false, adapter.site);
});

test('nextPage on FanFiction.Net: its "Next »", read from where the page is; none on the last page, and none in a summary', () => {
  const page = (body: string): Document => parseHTML(`<html><body>${body}</body></html>`).document as unknown as Document;
  const search = 'https://www.fanfiction.net/search/?keywords=slow+burn&ready=1&type=story&sort=dateupdate';
  assert.equal(
    ffn.nextPage!(page('<center><b>1</b> <a href="?ready=1&amp;keywords=slow+burn&amp;type=story&amp;sort=dateupdate&amp;ppage=2">2</a> <a href="?ready=1&amp;keywords=slow+burn&amp;type=story&amp;sort=dateupdate&amp;ppage=2">Next &#187;</a></center>'), search),
    'https://www.fanfiction.net/search/?ready=1&keywords=slow+burn&type=story&sort=dateupdate&ppage=2',
  );
  assert.equal(ffn.nextPage!(page("<center><a href='/book/Harry-Potter/224/?&amp;srt=1&amp;r=10&amp;p=3'>Next &#187;</a></center>"), 'https://www.fanfiction.net/book/Harry-Potter/224/?&srt=1&r=10&p=2'), 'https://www.fanfiction.net/book/Harry-Potter/224/?&srt=1&r=10&p=3');
  assert.equal(ffn.nextPage!(page('<center><a href="?ppage=8">&#171; Prev</a> <b>9</b></center>'), search), null);
  assert.equal(ffn.nextPage!(page('<div class="z-list"><div class="z-indent"><a href="/s/1/1/">Next &#187;</a></div></div>'), search), null);
  assert.equal(ffn.nextPage!(page('<a href="https://elsewhere.example/?ppage=2">Next &#187;</a>'), search), null);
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
    likes: 80, follows: 70,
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

test('ffn: a section\'s list of its fandoms, each by its whole name, with where its fics are listed', () => {
  const page = doc('ffn-section.html');
  assert.deepEqual(ffn.parseFandomIndex!(page, 'https://www.fanfiction.net/cartoon/'), [
    { name: 'Example Toon', url: 'https://www.fanfiction.net/cartoon/Example-Toon/' },
    { name: 'Invented: Tales of Lanterns & Kites', url: 'https://www.fanfiction.net/cartoon/Invented-Tales-of-Lanterns-Kites/' },
    { name: 'Lantern House', url: 'https://www.fanfiction.net/cartoon/Lantern-House/' },
    // (Written "Wren\'s \"Kite\"" there.)
    { name: 'Wren\'s "Kite"', url: 'https://www.fanfiction.net/cartoon/Wren-s-Kite/' },
  ]);
  // Anywhere but a section's own page, there is no such list.
  assert.deepEqual(ffn.parseFandomIndex!(page, 'https://www.fanfiction.net/cartoon/Lantern-House/'), []);
  assert.deepEqual(ffn.parseListing(page, 'https://www.fanfiction.net/cartoon/'), []);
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

test("ffn: a fandom's own page on the full site: its fics are of the fandom it names once at the top", () => {
  const page = doc('ffn-fandom.html');
  const works = ffn.parseListing(page, 'https://www.fanfiction.net/book/Example-Fandom/?&srt=1&r=10');
  assert.deepEqual(works.map((w) => [w.siteWorkId, w.title, w.fandoms, w.rating, w.language, w.tags, w.relationships, w.characters, w.complete]), [
    ['777', 'First Desk Story', ['Example Fandom'], 'T', 'English', ['Romance', 'Hurt/Comfort'], ['Ada E./Bea S.'], ['Ada E.', 'Bea S.', 'Cy O.'], false],
    ['778', 'Second Desk Story', ['Example Fandom'], 'K', 'Spanish', [], [], [], true],
  ]);
  // A page that names no fandom at its top: the arrow drawn in a fic's way to its last chapter names nothing.
  const url = 'https://www.fanfiction.net/book/Example-Fandom/';
  const bare = (top: string) => parseHTML(`<html><body>${top}<div class="z-list"><a class="stitle" href="/s/779/1/T">T</a> <a href="/s/779/2/T"><span class="icon-chevron-right xicon-section-arrow"></span></a> by <a href="/u/5/p">p</a><div class="z-indent">S<div class="z-padtop2 xgray">Rated: K - English - Words: 5 - Published: <span data-xutime="1672617600">1/2/2023</span></div></div></div></body></html>`).document as unknown as Document;
  assert.deepEqual(ffn.parseListing(bare(''), url).map((w) => w.fandoms), [[]]);
  // Nor one whose section's arrow is followed by nothing, or that follows no section's link.
  assert.deepEqual(ffn.parseListing(bare('<div><a href="/book/">Books</a><span class="xicon-section-arrow"></span></div>'), url).map((w) => w.fandoms), [[]]);
  assert.deepEqual(ffn.parseListing(bare('<div><a href="/u/5/p">p</a><span class="xicon-section-arrow"></span>Not One</div>'), url).map((w) => w.fandoms), [[]]);
  assert.deepEqual(ffn.parseListing(bare('<div><a href="/anime/">Anime/Manga</a><span class="xicon-section-arrow"></span>Example Anime</div>'), url).map((w) => w.fandoms), [['Example Anime']]);
  assert.equal(ffn.nextPage!(page, 'https://www.fanfiction.net/book/Example-Fandom/?&srt=1&r=10'), 'https://www.fanfiction.net/book/Example-Fandom/?&srt=1&r=10&p=2');
});

test("ffn: a fandom's own page says what its form narrows it by that is its own: its languages and characters, with their codes", () => {
  // The full site: `languageid`, `characterid1` (and the same characters again in the other lists).
  assert.deepEqual(ffn.listChoices!(doc('ffn-fandom.html')), {
    languages: [{ name: 'English', code: '1' }, { name: 'Español', code: '2' }],
    characters: [{ name: 'Ada E.', code: '101' }, { name: 'Bea S.', code: '102' }, { name: 'Cy O.', code: '103' }],
  });
  // The phone site: `lan`, `c1`.
  assert.deepEqual(ffn.listChoices!(doc('ffn-m-listing.html')), {
    languages: [{ name: 'English', code: '1' }, { name: 'Français', code: '3' }],
    characters: [{ name: 'Ada E.', code: '101' }, { name: 'Bea S.', code: '102' }],
  });
  // Only a name with a code: not "All", nor what has no code, a code that is not one, or no name.
  const odd = parseHTML('<html><body><select name="languageid"><option value="0">Language</option><option value="1">English</option><option>No code</option><option value="12a">Letters after</option><option value="a12">Letters before</option><option value="1234567890123">Too long</option><option value="3"> </option></select></body></html>').document as unknown as Document;
  assert.deepEqual(ffn.listChoices!(odd), { languages: [{ name: 'English', code: '1' }], characters: [] });
  // A page without the form has none.
  assert.equal(ffn.listChoices!(doc('ffn-listing.html')), null);
  assert.equal(ffn.listChoices!(doc('ffn-m-search.html')), null);
});

test('ffn: the phone site, a list of more than one fandom (a search, Just In)', () => {
  // Each fic names its fandom first there; a fandom's own page (above) does not.
  const works = ffn.parseListing(doc('ffn-m-search.html'), 'https://m.fanfiction.net/search/?keywords=phone+story&type=story');
  assert.deepEqual(works.map((w) => [w.siteWorkId, w.title, w.fandoms, w.rating, w.language, w.tags, w.characters, w.chaptersPosted, w.words, w.complete]), [
    ['701', 'Phone Story the First', ['Example Fandom'], 'K+', 'English', ['Friendship', 'Drama'], ['Ada E.', 'Bea S.'], 4, 2000, false],
    // A crossover carries the mark, and names two. (A character can be named like a rating.)
    ['702', 'Two Worlds', ['Example Fandom', 'Other Example'], 'M', 'English', ['Adventure', 'Supernatural'], ['Cy O.', 'M'], 9, 19000, false],
    // A fandom can be named like a rating too: the rating is the one the language follows.
    ['703', 'A Letter', ['K'], 'T', 'Spanish', ['Humor'], [], 1, 950, false],
    // A name with a comma and an "&" in it, on a fic that is no crossover, is one fandom.
    ['704', 'A Long Name', ['Salt, Smoke & Example'], 'K', 'English', [], [], 2, 1000, true],
  ]);
  assert.equal(works[0]!.summary, 'First invented search summary.');
  assert.deepEqual([works[0]!.updatedAt, works[0]!.publishedAt, works[0]!.likes, works[0]!.follows], ['2024-03-04', '2023-01-02', 17, 13]);
  // The line by itself.
  assert.deepEqual(parseMobileInfo('Example Fandom, K+, English, Friendship & Drama, chapters: 4, words: 2k+'), { ...parseMobileInfo('K+, English, Friendship & Drama, chapters: 4, words: 2k+'), fandom: 'Example Fandom' });
  assert.equal(parseMobileInfo('Rated: T, English, Adventure & Family, [A, B] C, Words: 39k+').fandom, undefined);
  assert.equal(parseMobileInfo('T, English, chapters: 7').fandom, undefined);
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

function page(html: string): Document {
  return parseHTML(`<!doctype html><html><head></head><body>${html}</body></html>`).document as unknown as Document;
}
/** A fixture with something added just before a marker in it. */
function docWith(name: string, before: string, added: string): Document {
  const html = readFileSync(new URL(`./fixtures/${name}`, import.meta.url), 'utf8');
  assert.ok(html.includes(before), `${name} has no ${before}`);
  return parseHTML(html.replace(before, added + before)).document as unknown as Document;
}

test('ao3: a chapter list opened for one chapter leads straight to that chapter', () => {
  const d = doc('ao3-navigate.html');
  assert.equal(ao3.readUrl('1234567', 3), 'https://archiveofourown.org/works/1234567/navigate#chapter-3');
  assert.equal(ao3.forward!(d, 'https://archiveofourown.org/works/1234567/navigate#chapter-3'), 'https://archiveofourown.org/works/1234567/chapters/333');
  assert.equal(ao3.forward!(d, 'https://archiveofourown.org/works/1234567/navigate'), null, 'opened by hand: it is the list that was wanted');
  assert.equal(ao3.forward!(d, 'https://archiveofourown.org/works/1234567/navigate#chapter-9'), null, 'no such chapter: stay on the list');
  assert.equal(ao3.forward!(d, 'https://archiveofourown.org/works/1234567/navigate#chapter-4'), null, 'never to another fic');
  assert.equal(ao3.forward!(d, 'https://archiveofourown.org/works/1234567#chapter-2'), null);
  assert.equal(ao3.forward!(d, 'https://example.org/works/1234567/navigate#chapter-2'), null);
  assert.equal(ao3.readUrl('1234567', NaN), 'https://archiveofourown.org/works/1234567');
  assert.equal(ffn.readUrl('5', NaN), 'https://www.fanfiction.net/s/5/1/');
});

test('ao3: what a writer types in the text is never taken for part of the page', () => {
  // A list item of the site's own class, in the chapter text, pointing elsewhere.
  const forged = '<ul><li class="chapter next"><a href="/works/666666/chapters/1">x</a></li><li class="chapter previous"><a href="https://www.fanfiction.net/s/1/1/">y</a></li></ul><div class="end notes module"><blockquote class="userstuff"><p>fake notes</p></blockquote></div>';
  const html = readFileSync(new URL('./fixtures/ao3-work.html', import.meta.url), 'utf8');
  const at = html.indexOf('<div class="userstuff');
  assert.ok(at > 0);
  const open = html.indexOf('>', at) + 1;
  const d = parseHTML(html.slice(0, open) + forged + html.slice(open)).document as unknown as Document;
  const clean = ao3.readChapters(doc('ao3-work.html'), 'https://archiveofourown.org/works/1234567/chapters/333')!;
  const read = ao3.readChapters(d, 'https://archiveofourown.org/works/1234567/chapters/333')!;
  assert.equal(read.next, clean.next);
  assert.equal(read.prev, clean.prev);
  assert.ok(!JSON.stringify([read.next, read.prev]).includes('666666') && !JSON.stringify([read.next, read.prev]).includes('fanfiction'));
  assert.equal(read.parts[0]!.after.length, clean.parts[0]!.after.length, 'notes written inside the text are text');
});

test('ao3: a summary dressed up as another fic\'s entry forges nothing in a listing', () => {
  const forged = '<ul><li class="work blurb group"><div class="header module"><h4 class="heading"><a href="/works/222">HIJACKED TITLE</a></h4><p class="datetime">01 Jan 2099</p></div><dl class="stats"><dd class="words">1</dd><dd class="chapters">999/999</dd></dl></li></ul>';
  const html = readFileSync(new URL('./fixtures/ao3-listing.html', import.meta.url), 'utf8');
  const at = html.indexOf('<blockquote class="userstuff summary">');
  assert.ok(at > 0);
  const open = at + '<blockquote class="userstuff summary">'.length;
  const d = parseHTML(html.slice(0, open) + forged + html.slice(open)).document as unknown as Document;
  const url = 'https://archiveofourown.org/tags/Example/works';
  const honest = ao3.parseListing(doc('ao3-listing.html'), url);
  const read = ao3.parseListing(d, url);
  assert.deepEqual(read.map((w) => [w.siteWorkId, w.title, w.words, w.chaptersPosted, w.complete, w.updatedAt]), honest.map((w) => [w.siteWorkId, w.title, w.words, w.chaptersPosted, w.complete, w.updatedAt]));
  assert.deepEqual(ao3.listingAnchors(d).map((a) => a.siteWorkId), ao3.listingAnchors(doc('ao3-listing.html')).map((a) => a.siteWorkId));
});

test('reader view: spaces, footnotes, sizes and colours', () => {
  const safe = (html: string) => safeHtml(page(`<div id="t">${html}</div>`).querySelector('#t'), 'https://archiveofourown.org/works/1/chapters/2');
  // A span holding only a space is the space between two words.
  assert.equal(safe('<p><em>one</em><span> </span><em>two</em> and three<span>&nbsp;</span>four</p>'), '<p><em>one</em><span> </span><em>two</em> and three<span> </span>four</p>');
  assert.equal(safe('<p>a<font color="red"> </font>b</p>'), '<p>a<span style="color:red"> </span>b</p>');
  assert.equal(safe('<p>para one</p><div>&nbsp;</div><p>para two</p>'), '<p>para one</p><div> </div><p>para two</p>');
  assert.equal(safe('<p>one</p><div>\n  <iframe src="https://googleads.g.doubleclick.net/x"></iframe>\n</div><p>two</p>'), '<p>one</p><p>two</p>', 'the box an advertisement sat in leaves no gap');
  // A link to a place in the same chapter has nowhere to go here.
  assert.equal(safe('<p>word<a href="#note1" name="ret1">[1]</a></p>'), '<p>word[1]</p>');
  // Sizes do not multiply; nothing can be made see-through.
  const nested = safe('<span style="font-size:3em">'.repeat(8) + 'big' + '</span>'.repeat(8));
  assert.equal(nested.split('font-size').length - 1, 1);
  for (const unseen of ['#0000', '#00000000', 'rgba(0,0,0,0)', 'hsla(0,0%,0%,0)', 'rgb(0 0 0 / 0)', 'transparent', 'canvas']) assert.equal(safe(`<span style="color:${unseen}">x</span>`), '<span>x</span>', unseen);
  assert.equal(safe('<span style="color:#ABC">x</span><span style="color:rgb(1, 2, 3)">y</span>'), '<span style="color:#abc">x</span><span style="color:rgb(1, 2, 3)">y</span>');
  assert.equal(safe('<font size="+2">a</font><font size="-1">b</font><font size="7">c</font>'), '<span style="font-size:1.5em">a</span><span style="font-size:0.82em">b</span><span style="font-size:3em">c</span>');
  // A picture whose first address is no address still shows from its second.
  assert.equal(safe('<img data-src="DATA:image/png;base64,AAAA" src="/real.png" alt="real">'), '<img src="https://archiveofourown.org/real.png" alt="real" loading="lazy">');
  assert.equal(safe('<ol start="4"><li>d</li></ol><table><tr><td colspan="2" rowspan="x">c</td></tr></table><acronym title="for your information">FYI</acronym>'),
    '<ol start="4"><li>d</li></ol><table><tr><td colspan="2">c</td></tr></table><abbr title="for your information">FYI</abbr>');
  for (const bad of ['fichoard://chapter/next', 'intent://x#Intent;end', 'data:text/html,x', 'file:///etc/passwd', 'javascript:alert(1)']) assert.equal(safe(`<a href="${bad}">t</a>`), 't', bad);
  assert.equal(safe('<svg onload="x"><text>s</text></svg><math><mi>m</mi></math><base href="https://evil.example/"><meta http-equiv="refresh" content="0"><template><p>t</p></template><p>kept</p>'), '<p>kept</p>');
});

test('ffn: numbers, names and titles that used to be misread', () => {
  // A fandom with "&" in its name is one fandom; "Crossover - X & Y" is two.
  const listing = (lead: string) => page(`<div class="z-list"><a class="stitle" href="/s/777/1/A-Title">A Title<span class="fichoard-mark">Reading · ch 3/7</span></a> by <a href="/u/1/x">x</a><div class="z-indent">Summary.<div class="z-padtop2 xgray">${lead} - Rated: K+ - English - Humor - Chapters: 2 - Words: 1,234 - Published: <span data-xutime="1700000000">x</span></div></div></div>`);
  const url = 'https://www.fanfiction.net/u/1/x';
  assert.deepEqual(ffn.parseListing(listing('Rizzoli & Isles'), url)[0]!.fandoms, ['Rizzoli & Isles']);
  assert.deepEqual(ffn.parseListing(listing('Crossover - Harry Potter & Naruto'), url)[0]!.fandoms, ['Harry Potter', 'Naruto']);
  assert.equal(ffn.parseListing(listing('Some Fandom'), url)[0]!.title, 'A Title', 'a mark drawn inside the title link is not part of the title');
  // Dates that are not dates.
  const odd = page('<div class="z-list"><a class="stitle" href="/s/778/1/T">T</a><div class="z-indent">S<div class="z-padtop2 xgray">Rated: K - English - Words: 5 - Published: <span data-xutime="100000000000000000000">x</span></div></div></div>');
  assert.equal(ffn.parseListing(odd, url)[0]!.publishedAt, undefined);
  // The phone site: thousands, millions, and a title that looks like a chapter count.
  const m = doc('ffn-m-listing.html');
  assert.ok(ffn.parseListing(m, 'https://m.fanfiction.net/u/1/').length > 0);
  const oneshot = docWith('ffn-m-oneshot.html', '<div align="center"><br>', '<div align="center">Ch 1 of 50</div>');
  const read = ffn.parseWorkPage(oneshot, 'https://m.fanfiction.net/s/4444/1/')!;
  assert.equal(read.work.chaptersPosted, 1, 'a centred line that only looks like the chapter count');
  assert.equal(ffn.readChapters(oneshot, 'https://m.fanfiction.net/s/4444/1/')!.next, undefined);
});

test('ffn: the phone site reads counts with thousands in them', async () => {
  const { parseMobileInfo } = await import('../src/adapters/ffn.ts');
  const info = parseMobileInfo('T, English, Adventure & Family, chapters: 1,024, words: 1m+, favs: 1,234, follows: 2,001, A, B');
  assert.equal(info.chapters, 1024);
  assert.equal(info.words, 1_000_000);
  assert.deepEqual(info.characters, ['A', 'B']);
});

test('dates: only days the calendar has', async () => {
  const { toIsoDate, unixToIsoDate } = await import('../src/util.ts');
  assert.equal(toIsoDate('2024-13-45'), undefined);
  assert.equal(toIsoDate('31 Feb 2024'), undefined);
  assert.equal(toIsoDate('04 Mar 2024'), '2024-03-04');
  assert.equal(unixToIsoDate(1e20), undefined);
  assert.equal(unixToIsoDate(1_700_000_000_000), undefined, 'milliseconds given as seconds');
  assert.equal(unixToIsoDate(1_700_000_000), '2023-11-14');
});
