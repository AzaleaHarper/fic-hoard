// Invented pages standing in for the fic sites, for the app's tests on a device. The app's
// reader shows a site's own page in a web view and reads it; no test may ask a real site for
// anything. So a test build of the app is told to fetch each site's pages from here instead
// (apps/app/lib/infrastructure/reader/stand_ins.dart), and is otherwise the app as it is.
//
// The pages are the hand-written ones the page script's own tests read
// (packages/core/test/fixtures): a site's markup, with every title, name and word invented.
import { readFileSync } from 'node:fs';
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import { listPages, readersListPage } from './lists.ts';

const fixtures = fileURLToPath(new URL('../../packages/core/test/fixtures', import.meta.url));
const fixture = (name: string): string => readFileSync(`${fixtures}/${name}`, 'utf8');

/** How many paragraphs the sample chapter has: enough that its end is some screens down. */
export const paragraphs = 40;

/** The sample chapter's text (the fixture has one word): invented, and long enough to read through. */
const chapterText = Array.from(
  { length: paragraphs },
  (_, at) => `<p>Invented paragraph ${at + 1} of a sample chapter, long enough to wrap across a few lines of a phone screen, so that the end of the chapter is well below the first screen.</p>`,
).join('');

type Route = [RegExp, (url: URL) => string];

/**
 * A listing, as Archive of Our Own's tags and search give one: its first page from the fixture,
 * which says there is a next; the next lists nothing, as the end of a real search does. (A
 * second page that was the first again would never end: the app would wait for ever on a site
 * that still had something to give.)
 */
const ao3Listing = (url: URL): string =>
  Number(url.searchParams.get('page') ?? '1') > 1
    ? '<!doctype html><html><head><meta charset="utf-8"><title>Works | Archive of Our Own</title></head><body><div id="main" class="works-index"><h3 class="heading">No results found. You may want to edit your search to make it less specific.</h3></div></body></html>'
    : fixture('ao3-listing.html');

/**
 * The words Archive of Our Own's stand-in refuses a search for, as the site answers what it is asked too often: by its
 * published code (otwarchive, `config/initializers/rack_attack.rb`) "429 Too Many Requests", with how many seconds to wait
 * and the words "Retry later". How the app tells that answer from a page is a matter between it and the phone's web view.
 */
export const refusedWords = 'asked too often';
/** The fic whose page FanFiction.Net's stand-ins refuse in the same way, and for how many seconds they say to wait. */
export const refusedFic = '99000429';
export const refusedFicWait = 50_000;
/** How many seconds a stand-in says to wait, where it refuses what is asked. */
const refuses = (name: string, url: URL): number | null => {
  if (name === 'archiveofourown.org' && [...url.searchParams.values()].some((value) => value.toLowerCase() === refusedWords)) return 300;
  return name.endsWith('fanfiction.net') && url.pathname.startsWith(`/s/${refusedFic}/`) ? refusedFicWait : null;
};

/** What a stand-in gives a browser that has signed in there, to know it by on its next visits. */
export const signInCookie = 'stand_in_reader';
/** Where on a stand-in someone is signed in (by opening it: there is no one to check). */
export const signInPath = '/users/login';

/**
 * Where on a stand-in there is a page made for a wide screen and nothing else, as the pages of
 * FanFiction.Net for a computer are: it does not say how wide a phone should lay it out.
 */
export const widePath = '/made-for-a-wide-screen';
const widePage = '<!doctype html><html><head><meta charset="utf-8"><title>Made for a wide screen</title></head><body><div style="width:900px">An invented page, 900 wide whatever shows it.</div></body></html>';

/** The reader whose list on the stand-in leads, from its second page, to a page the site refuses to show. */
export const haltedReader = 'halted';

/** Which list's fics the list of {@link haltedReader} holds (tests/env/lists.ts, `listedId`): none of anyone else's. */
export const haltedList = 1;

/**
 * A list a reader keeps there (their History, their bookmarks): three pages (tests/env/lists.ts),
 * and nothing after them. The list of {@link haltedReader}, of fics of its own, leads from its
 * second page to an address the site answers "Retry later" at (see `refuses`).
 */
const ao3ReadersList = (url: URL): string => {
  const page = Number(url.searchParams.get('page') ?? '1');
  if (!Number.isInteger(page) || page < 1 || page > listPages) return ao3Listing(new URL('?page=2', url));
  const halted = url.pathname.startsWith(`/users/${haltedReader}/`);
  // (What else the address asks, "show=to-read" for Marked for Later, is kept from page to page, as the site keeps it.)
  const kept = new URLSearchParams(url.searchParams);
  kept.delete('page');
  return readersListPage(url.pathname, page, {
    next: halted && page === 2 ? `${url.pathname}?page=3&show=${encodeURIComponent(refusedWords)}` : undefined,
    list: halted ? haltedList : 0,
    kept: kept.toString(),
  });
};

const ao3: Route[] = [
  // A chapter list opened for one chapter ("Continue at chapter 3").
  [/^\/works\/\d+\/navigate$/, () => fixture('ao3-navigate.html')],
  [/^\/works\/\d+(\/chapters\/\d+)?\/?$/, () => fixture('ao3-work.html').replace('<p>placeholder</p>', chapterText)],
  [/^\/tags\/[^/]+\/works$/, ao3Listing],
  // (Its search lists as a tag does.)
  [/^\/works\/search$/, ao3Listing],
  [/^\/users\/[^/]+\/(readings|bookmarks)$/, ao3ReadersList],
];

/** How many threadmarks the stand-in forum's one story has: a reader page of 10, and one of 4. */
export const forumChapters = 14;

/**
 * A page of the story forum's reader mode (`/threads/<id>/reader/page-P`): its threadmarks
 * 10(P-1)+1 to 10P, each a post as the forum draws one, from the invented fixture; a "Next" to
 * the page after, where there is one. The first page has the box that says how many there are.
 */
const forumReader = (url: URL): string => {
  const page = Number(/\/reader\/page-(\d+)/.exec(url.pathname)?.[1] ?? '1');
  const html = fixture('sb-reader.html');
  const post = /<article class="message message--post hasThreadmark[\s\S]*?<\/article>\n?/.exec(html)![0];
  const first = (page - 1) * 10 + 1;
  const last = Math.min(page * 10, forumChapters);
  const posts = Array.from({ length: Math.max(0, last - first + 1) }, (_, at) => {
    const n = first + at;
    return post.replaceAll('Chapter 11', `Chapter ${n}`).replaceAll('post-9011', `post-90${n}`).replace('Invented text of chapter 11.', `Invented text of chapter ${n}.${chapterText}`);
  }).join('');
  const box = page === 1 ? '<div class="block threadmarkListingHeader"><dl><dt>Status</dt><dd>Ongoing</dd></dl><dl><dt>Threadmarks</dt><dd>14</dd></dl></div>' : '';
  const next = last < forumChapters ? `<a class="pageNav-jump pageNav-jump--next" href="/threads/the-lantern-keeper-original-fantasy.4242/reader/page-${page + 1}">Next</a>` : '';
  const start = html.indexOf('<ul class="pageNav-main">');
  const end = html.lastIndexOf('</article>') + '</article>'.length;
  return html.slice(0, start) + box + next + posts + html.slice(end);
};

const sb: Route[] = [
  [/^\/threads\/[^/]+\/reader\/?(page-\d+\/?)?$/, forumReader],
  [/^\/threads\/[^/]+\/?$/, () => fixture('sb-thread.html')],
  [/^\/library\/stories\/?$/, () => fixture('sb-listing.html')],
];

const ffn: Route[] = [
  [/^\/s\/\d+(\/\d+(\/[^/]*)?)?\/?$/, () => fixture('ffn-work.html')],
  [/^\/search\/?$/, () => fixture('ffn-listing.html')],
  // "Just In": the fics updated last, of every fandom (what Browse lists with nothing typed).
  [/^\/j\/\d+\/\d+\/\d+\/?$/, () => fixture('ffn-listing.html')],
  // A section's list of its fandoms (`/cartoon/`), where Browse finds a fandom's own page.
  [/^\/(anime|book|cartoon|comic|game|misc|movie|play|tv)\/$/, () => fixture('ffn-section.html')],
  [/^\/[^/]+\/[^/]+\/?$/, () => fixture('ffn-listing.html')],
];

export interface Sites {
  /** Where each site's stand-in listens on this machine, by the site's host. */
  origins: Record<string, string>;
  /** What the app is built with (`--dart-define=STAND_INS=…`), for a device that reaches this machine at `host`. */
  standIns(host?: string): string;
  /** Every page asked for so far, as `host path`. */
  asked: string[];
  /** Those of them asked for by a browser that had signed in on that site ({@link signInPath}). */
  signedIn: string[];
  close(): Promise<void>;
}

export interface SitesOptions {
  /** The address to listen at: this machine only unless said (an emulator needs 0.0.0.0). */
  host?: string;
  /** The first of the ports to listen at, one a site; any free ones when left out. */
  port?: number;
}

export async function startSites({ host = '127.0.0.1', port = 0 }: SitesOptions = {}): Promise<Sites> {
  const asked: string[] = [];
  const signedIn: string[] = [];
  const serve = (name: string, routes: Route[], at: number): Promise<Server> =>
    new Promise((started, failed) => {
      const server = createServer((request, answer) => {
        const url = new URL(request.url ?? '/', 'http://site');
        const path = url.pathname;
        asked.push(`${name} ${path}`);
        // A site knows a browser that signed in by the cookie it gave it then. Whether the app's
        // web view still has one it was given, a test sees here.
        if ((request.headers.cookie ?? '').split(/;\s*/).some((cookie) => cookie.startsWith(`${signInCookie}=`))) signedIn.push(`${name} ${path}`);
        if (path === signInPath && request.method === 'GET') {
          answer
            .writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store', 'set-cookie': `${signInCookie}=someone; Max-Age=31536000; Path=/; HttpOnly` })
            .end('<!doctype html><title>Signed in</title><p>Signed in, as far as an invented page goes.</p>');
          return;
        }
        const wait = refuses(name, url);
        if (wait !== null) {
          answer.writeHead(429, { 'content-type': 'text/plain; charset=utf-8', 'retry-after': `${wait}`, 'cache-control': 'no-store' }).end('Retry later\n');
          return;
        }
        const page = path === widePath ? () => widePage : routes.find(([pattern]) => pattern.test(path))?.[1];
        if (!page || (request.method !== 'GET' && request.method !== 'HEAD')) {
          answer.writeHead(404, { 'content-type': 'text/html; charset=utf-8' }).end('<!doctype html><title>Not here</title><p>No such invented page.</p>');
          return;
        }
        answer.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' }).end(request.method === 'HEAD' ? undefined : page(url));
      });
      server.once('error', failed).listen(at, host, () => started(server));
    });
  const sites: [string, Route[]][] = [
    ['archiveofourown.org', ao3],
    ['www.fanfiction.net', ffn],
    ['m.fanfiction.net', ffn],
    ['forums.spacebattles.com', sb],
  ];
  const servers: [string, Server][] = [];
  for (const [index, [name, routes]] of sites.entries()) servers.push([name, await serve(name, routes, port === 0 ? 0 : port + index)]);
  const portOf = (server: Server) => (server.address() as AddressInfo).port;
  const here = host === '0.0.0.0' ? '127.0.0.1' : host;
  return {
    origins: Object.fromEntries(servers.map(([name, server]) => [name, `http://${here}:${portOf(server)}`])),
    standIns: (device = here) => servers.map(([name, server]) => `${name}=http://${device}:${portOf(server)}`).join(','),
    asked,
    signedIn,
    close: async () => {
      await Promise.all(
        servers.map(([, server]) => {
          const closed = new Promise((done) => server.close(done));
          server.closeAllConnections();
          return closed;
        }),
      );
    },
  };
}
