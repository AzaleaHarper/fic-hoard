import { writeFileSync } from 'node:fs';

// Which lists Fic Hoard may go through by itself, a page after a page, and where each goes on. The
// rule is kept twice: in packages/core/src (`readersList` of a site's adapter, and `onwardOf`), for
// the browser script, and in apps/app/lib/domain/reader/story_site.dart, for the app, which takes
// nothing about an address from the page it shows. Both test suites are checked against these
// rows, WRITTEN BY HAND: what is right is said here, not worked out by either of them.
//
//   at      a page's address
//   next    where the page says its next page is (null: it says none)
//   list    true when `at` is a list a reader keeps on the site
//   onward  where the list goes on by itself (null: it does not)
const A = 'https://archiveofourown.org';
const goesOn = (at: string, next: string, onward = next) => ({ at, next, list: true, onward });
const ends = (at: string, next: string | null) => ({ at, next, list: true, onward: null });
const never = (at: string, next: string | null) => ({ at, next, list: false, onward: null });
const rows = [
  // A reader's History, what they marked for later, their bookmarks (also under one of their names).
  goesOn(`${A}/users/wren/readings`, `${A}/users/wren/readings?page=2`),
  goesOn(`${A}/users/wren/readings?page=2`, `${A}/users/wren/readings?page=3`),
  goesOn(`${A}/users/wren/readings?show=to-read`, `${A}/users/wren/readings?page=2&show=to-read`),
  goesOn(`${A}/users/wren/bookmarks`, `${A}/users/wren/bookmarks?page=2`),
  goesOn(`${A}/users/wren/bookmarks/`, `${A}/users/wren/bookmarks/?page=2`),
  goesOn(`${A}/users/wren/pseuds/Wren%20the%20Small/bookmarks?page=4`, `${A}/users/wren/pseuds/Wren%20the%20Small/bookmarks?page=5`),
  // (Where on the next page does not matter.)
  goesOn(`${A}/users/wren/readings?page=2`, `${A}/users/wren/readings?page=3#main`, `${A}/users/wren/readings?page=3`),
  // Its last page.
  ends(`${A}/users/wren/readings?page=9`, null),
  ends(`${A}/users/wren/bookmarks`, null),
  // A page that leads to itself, to another list, to another reader's, off the list, off the site.
  ends(`${A}/users/wren/readings?page=2`, `${A}/users/wren/readings?page=2`),
  ends(`${A}/users/wren/readings?page=2`, `${A}/users/wren/readings?page=2#main`),
  ends(`${A}/users/wren/readings`, `${A}/users/wren/bookmarks?page=2`),
  ends(`${A}/users/wren/readings`, `${A}/users/robin/readings?page=2`),
  ends(`${A}/users/wren/bookmarks`, `${A}/users/wren/pseuds/wren/bookmarks?page=2`),
  ends(`${A}/users/wren/readings`, `${A}/tags/Fluff/works?page=2`),
  ends(`${A}/users/wren/readings`, `${A}/works/1234567`),
  ends(`${A}/users/wren/readings`, 'https://elsewhere.example/users/wren/readings?page=2'),
  ends(`${A}/users/wren/readings`, 'http://archiveofourown.org/users/wren/readings?page=2'),
  ends(`${A}/users/wren/readings`, 'https://archiveofourown.org:8443/users/wren/readings?page=2'),
  ends(`${A}/users/wren/readings`, 'https://wren@archiveofourown.org/users/wren/readings?page=2'),
  ends(`${A}/users/wren/readings`, 'not an address'),
  // Every other list has a next page for its reader to go to, and is never gone through by itself:
  // everything in a fandom, a search, a writer's works, a collection's bookmarks, everyone's.
  never(`${A}/tags/Fluff/works`, `${A}/tags/Fluff/works?page=2`),
  never(`${A}/tags/Fluff/bookmarks`, `${A}/tags/Fluff/bookmarks?page=2`),
  never(`${A}/works/search?work_search%5Bquery%5D=tea`, `${A}/works/search?page=2&work_search%5Bquery%5D=tea`),
  never(`${A}/works`, `${A}/works?page=2`),
  never(`${A}/bookmarks`, `${A}/bookmarks?page=2`),
  never(`${A}/users/wren/works`, `${A}/users/wren/works?page=2`),
  never(`${A}/users/wren/pseuds/wren/works`, `${A}/users/wren/pseuds/wren/works?page=2`),
  never(`${A}/users/wren/series`, `${A}/users/wren/series?page=2`),
  never(`${A}/users/wren/subscriptions`, `${A}/users/wren/subscriptions?page=2`),
  never(`${A}/users/wren/readings/55`, `${A}/users/wren/readings/55?page=2`),
  never(`${A}/users/wren/bookmarks/new`, null),
  never(`${A}/users/readings`, `${A}/users/readings?page=2`),
  never(`${A}/collections/Tea/bookmarks`, `${A}/collections/Tea/bookmarks?page=2`),
  never(`${A}/series/55`, `${A}/series/55?page=2`),
  never(`${A}/works/1234567`, null),
  // An address that only looks like the site's, and the other sites (none of them has such a list yet).
  never('http://archiveofourown.org/users/wren/readings', `${A}/users/wren/readings?page=2`),
  never('https://archiveofourown.org:8443/users/wren/readings', 'https://archiveofourown.org:8443/users/wren/readings?page=2'),
  never('https://wren@archiveofourown.org/users/wren/readings', `${A}/users/wren/readings?page=2`),
  never('https://archiveofourown.org.elsewhere.example/users/wren/readings', 'https://archiveofourown.org.elsewhere.example/users/wren/readings?page=2'),
  never('https://elsewhere.example/users/wren/readings', 'https://elsewhere.example/users/wren/readings?page=2'),
  never('https://www.fanfiction.net/u/123/wren', 'https://www.fanfiction.net/u/123/wren?p=2'),
  never('https://www.fanfiction.net/users/wren/readings', 'https://www.fanfiction.net/users/wren/readings?page=2'),
  never('https://forums.spacebattles.com/watched/threads', 'https://forums.spacebattles.com/watched/threads?page=2'),
  never('https://forums.sufficientvelocity.com/users/wren/bookmarks', 'https://forums.sufficientvelocity.com/users/wren/bookmarks?page=2'),
  never('not an address', null),
];
// Run from the repository's top: node packages/core/test/fixtures/make-lists.ts
const about = 'Which lists Fic Hoard goes through by itself, and where each goes on: the rule of packages/core/src (readersList, onwardOf), which the app (apps/app/lib/domain/reader/story_site.dart) keeps too. Both test suites are checked against these rows. Written by hand in make-lists.ts: change them there.';
const json = `${JSON.stringify({ about, rows }, null, 2)}\n`;
writeFileSync('packages/core/test/fixtures/lists.json', json);
// The app's tests run in a browser too, which cannot read files: the same text, as Dart.
writeFileSync(
  'apps/app/test/domain/reader/lists_fixture.dart',
  `// Made by packages/core/test/fixtures/make-lists.ts from lists.json: do not edit.\n\nconst listsFixture = '''\n${json.replace(/[\\$']/g, (c) => `\\${c}`)}''';\n`,
);
