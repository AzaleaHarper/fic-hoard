// The browser script on the fic sites' pages, in a real browser, against a real server: the panel
// it puts on a fic's page and on a list of fics, what it tells the reader's hoard, and what it
// refuses. Then what the app's reader runs in a site's page: the same reading of the page, but
// the page is only ever asked.
//
// The sites' pages are the hand-written samples (packages/core/test/fixtures: a site's markup,
// every title, name and word invented), served here and read as if they were at the sites' own
// addresses. No test asks a real site for anything.
//
// One reader, one hoard, one browser tab: each test stands on the one before it, as someone
// reading goes from page to page.
import { mkdirSync, readFileSync } from 'node:fs';
import { createServer, type Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import { expect, test, type Page } from '@playwright/test';
import { makeConnectionCode } from '../../packages/content/src/platform.ts';
import { startHoard, type Hoard } from '../env/hoard.ts';
import { listedId, listedOnEach, listPages, readersListPage, retryLaterPage } from '../env/lists.ts';
import { contentScript, pageReader } from './built.ts';

test.describe.configure({ mode: 'serial' });

const fixtures = fileURLToPath(new URL('../../packages/core/test/fixtures/', import.meta.url));
/** Pictures of the panel, for the look of it to be reviewed (the UI and UX check). */
const pictures = fileURLToPath(new URL('./pictures/', import.meta.url));
const CONTENT = readFileSync(contentScript, 'utf8');
const PAGE_READER = readFileSync(pageReader, 'utf8');

/** A reader's History on Archive of Our Own, and the address of each of its pages. */
const HISTORY_PATH = '/users/wren/readings';
const historyAt = (page: number) => `https://archiveofourown.org${HISTORY_PATH}${page > 1 ? `?page=${page}` : ''}`;
/** What the script keeps while such a list is gone through by itself (packages/content/src/platform.ts). */
interface Turning {
  shelf: string;
  next: string;
  fics: number;
  pages: number;
  at: number;
}

let hoard: Hoard;
let pages: Server;
let pagesAt: string;
let site: Page;
/** The connection code a reader copies from their Account screen. */
let code: string;
let deviceToken: string;
const errors: string[] = [];

test.beforeAll(async ({ browser }) => {
  mkdirSync(pictures, { recursive: true });
  hoard = await startHoard();
  pages = createServer((request, response) => {
    const name = new URL(request.url ?? '/', 'http://x').pathname.slice(1);
    // A list a reader keeps on Archive of Our Own, three pages long ("-bare": that page of it with no fic on it), and the
    // page the site gives when it is asked too often: as "retry-later.html" with nothing but its words to know it by, as
    // "too-often.html" with the number the site answers it with.
    if (name === 'too-often.html') {
      response.writeHead(429, { 'content-type': 'text/html; charset=utf-8', 'retry-after': '300' }).end(retryLaterPage);
      return;
    }
    const list = /^readings-([1-9])(-bare)?\.html$/.exec(name);
    const made = name === 'retry-later.html' ? retryLaterPage : list ? readersListPage(HISTORY_PATH, Number(list[1]), { listed: list[2] ? 0 : listedOnEach }) : null;
    if (made !== null) {
      response.writeHead(200, { 'content-type': 'text/html; charset=utf-8' }).end(made);
      return;
    }
    if (!/^[a-z0-9-]+\.html$/.test(name)) {
      response.writeHead(404).end('not found');
      return;
    }
    response.writeHead(200, { 'content-type': 'text/html; charset=utf-8' }).end(readFileSync(fixtures + name));
  });
  await new Promise<void>((resolve) => pages.listen(0, '127.0.0.1', resolve));
  pagesAt = `http://127.0.0.1:${(pages.address() as AddressInfo).port}`;
  deviceToken = (await hoard.api('POST', '/tokens', { name: 'Browser script' })).token as string;
  code = makeConnectionCode({ server: hoard.origin, token: deviceToken });
  site = await browser.newPage();
  site.on('pageerror', (error) => errors.push(String(error)));
});

test.afterAll(async () => {
  await site?.close();
  if (pages) {
    await new Promise((done) => {
      pages.close(done);
      pages.closeAllConnections();
    });
  }
  await hoard?.close();
});

// --- acting through the page ---------------------------------------------------------

/** Runs the script on the page showing, as if the page were at `pretend`. */
async function inject(pretend: string, connected: boolean | { token: string }, pace = '{ dwellMs: 300, retryMs: 600, stillMs: 200, open: true }', turning: Turning | null = null): Promise<void> {
  const config = connected === false ? null : { server: hoard.origin, token: connected === true ? deviceToken : connected.token };
  await site.evaluate(CONTENT);
  await site.evaluate(`(() => {
    window.__cfg = ${JSON.stringify(config)};
    window.__left = undefined;
    window.__stayed = 0;
    // What the script keeps of a list being gone through: in use where the page cannot write, here where a test can look.
    window.__turning = ${JSON.stringify(turning)};
    return FicHoardContent.start({
      getConfig: async () => window.__cfg,
      setConfig: async (c) => { window.__cfg = c; },
      pageUrl: () => ${JSON.stringify(pretend)},
      askCode: async () => window.__code ?? null,
      leave: (to) => { window.__left = to; window.__leftAt = Date.now(); },
      stay: () => { window.__stayed += 1; },
      // (As the script itself reads it: from this browser, of this page.)
      pageStatus: () => FicHoardContent.statusOfPage(),
      getTurning: async () => window.__turning,
      setTurning: async (kept) => { window.__turning = kept; },
      request: async (method, url, token, body) => {
        const r = await fetch(url, { method, headers: { ...(body === undefined ? {} : { 'content-type': 'application/json' }), ...(token ? { authorization: 'Bearer ' + token } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) });
        const t = await r.text();
        return { status: r.status, body: t ? JSON.parse(t) : null };
      },
    }, document, ${pace});
  })()`);
}

/** What this browser tells the page showing of the answer it came with, read as the script reads it. */
const answeredWith = async (): Promise<number | null> => {
  await site.evaluate(CONTENT);
  return site.evaluate(`FicHoardContent.statusOfPage()`) as Promise<number | null>;
};

const panel = <T>(body: string): Promise<T | null> =>
  site.evaluate(`(() => { const root = document.querySelector('#fichoard-panel')?.shadowRoot; if (!root) return null; ${body} })()`) as Promise<T | null>;
const panelText = async (): Promise<string> => (await panel<string>(`return root.querySelector('.box').innerText;`)) ?? '';
/** Waits until the panel says `words`. */
const says = (words: string) => expect.poll(panelText, { message: `the panel to say "${words}"` }).toContain(words);

/** Presses a button of the panel for real, where it is: the panel takes no notice of a click a script made up. */
async function press(label: string): Promise<void> {
  await expect.poll(() => panel<boolean>(`return [...root.querySelectorAll('button')].some((b) => b.textContent === ${JSON.stringify(label)});`), { message: `a "${label}" button in the panel` }).toBe(true);
  const at = await panel<{ x: number; y: number }>(`const b = [...root.querySelectorAll('button')].find((b) => b.textContent === ${JSON.stringify(label)}); const r = b.getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2 };`);
  await site.mouse.click(at!.x, at!.y);
}

/**
 * What stands beside each fic of a list: `BUTTON:+ Hoard`, or `SPAN:` and the shelf it is on. Each mark keeps what it says in
 * a shadow root of its own: looked into here because these tests have them made open (in use they are closed to the page).
 */
const marks = (): Promise<string[]> =>
  site.evaluate(`[...document.querySelectorAll('.fichoard-mark')].map((e) => { const said = e.shadowRoot.querySelector('.mark'); return said.tagName + ':' + said.textContent; })`) as Promise<string[]>;
/** A press on the first "+ Hoard" that a script on the page makes up: not the reader's. */
const MADE_UP_PRESS = `[...document.querySelectorAll('.fichoard-mark')].map((e) => e.shadowRoot.querySelector('button')).find((b) => b).click()`;
/** The "+ Hoard" buttons, for a real press. */
const hoardButtons = () => site.locator('.fichoard-mark button');
/**
 * Makes every shadow root on the page an open one, before the app's page reader is put in: that script runs as part of the
 * page, with no say in how it is started, and its marks are looked into here the way a page set on it could.
 */
const OPEN_ROOTS = `(() => { const real = Element.prototype.attachShadow; Element.prototype.attachShadow = function (init) { return real.call(this, { ...init, mode: 'open' }); }; })()`;
const left = (): Promise<string | undefined> => site.evaluate(`window.__left`) as Promise<string | undefined>;
/** How often the script called off a page it had asked for. */
const stayed = (): Promise<number> => site.evaluate(`window.__stayed`) as Promise<number>;
/** What the script keeps of a list being gone through by itself, at this moment. */
const kept = (): Promise<Turning | null> => site.evaluate(`window.__turning`) as Promise<Turning | null>;
/** The panel's box to tick: what it says and whether it is ticked, or null when the panel shows none. */
const tick = () => panel<{ label: string; on: boolean }>(`const t = root.querySelector('.tick'); return !t || t.hidden ? null : { label: t.innerText.trim(), on: t.querySelector('input').checked };`);
/** Ticks the panel's box for real, where it is. */
async function pressTick(): Promise<void> {
  const at = await panel<{ x: number; y: number }>(`const r = root.querySelector('.tick input').getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2 };`);
  await site.mouse.click(at!.x, at!.y);
}
const buttons = () => panel<string[]>(`return [...root.querySelectorAll('.row button')].map((b) => b.textContent);`);

/**
 * Lets whatever the page was just made to do be done: its own turns taken, nothing still being
 * fetched. For showing that something did NOT happen, which has no sign of its own to wait for.
 */
async function quiet(): Promise<void> {
  await site.evaluate(`new Promise((done) => { const turn = new MessageChannel(); let turns = 0; turn.port1.onmessage = () => (++turns < 2 ? turn.port2.postMessage(0) : done(0)); turn.port2.postMessage(0); })`);
  await site.waitForLoadState('networkidle');
}

const held = (site_: string, id: string) => hoard.api('GET', `/library/${site_}/${id}`);
const open = async (name: string) => {
  await site.goto(`${pagesAt}/${name}`);
};
/** The chapter's own text on an AO3 page, and how far through it the screen is. */
const TEXT = `document.querySelector('#chapters div.userstuff[role="article"]')`;
const throughText = `(() => { const r = ${TEXT}.getBoundingClientRect(); return -r.top / (r.height - innerHeight); })()`;
const toTheEnd = () => site.evaluate(`window.scrollTo(0, document.documentElement.scrollHeight)`);

// --- a fic's page ------------------------------------------------------------------------

test('on a fic page, a browser that is not connected is invited to connect, and only the reader can', async () => {
  await open('ao3-work.html');
  // The chapter is made long, whatever fonts this browser has, so that its end starts off below the screen.
  await site.evaluate(`document.querySelector('#chapters .userstuff').style.minHeight = '2400px'`);
  await inject('https://archiveofourown.org/works/1234567/chapters/333', false);
  await says('Track your reading here');

  // A click made up by a script on the page does nothing: only the reader can press the panel.
  await panel(`[...root.querySelectorAll('button')].find((b) => b.textContent === 'Connect').click();`);
  await quiet();
  expect(await panelText()).toContain('Track your reading here');
});

test('the connection code is asked for outside the page: a wrong one is explained, the real one connects', async () => {
  await site.evaluate(`window.__code = 'not a code'`);
  await press('Connect');
  await says('not a connection code');
  expect(await panelText()).not.toContain('Connect a browser');

  await site.evaluate(`window.__code = ${JSON.stringify(code)}`);
  await press('Try again');
  await says('not in your hoard');
  // The code was never in the page: the panel has no field to type into.
  expect(await panel<number>(`return root.querySelectorAll('input, textarea').length;`)).toBe(0);
  await site.screenshot({ path: `${pictures}fic-not-tracked.png` });
});

test('"Hoard it" starts tracking just before this chapter; reaching its end marks it read; "Undo" takes that back', async () => {
  await press('Hoard it');
  await says('chapter 2 of 3');
  // By the clock, on purpose: showing that something does NOT happen needs time for it not to
  // happen in (three times as long as the script here waits before it would mark a chapter whose
  // end is on screen).
  await site.waitForTimeout(900);
  expect((await held('ao3', '1234567')).lastChapter).toBe(2);
  expect(await panelText()).toContain('chapter 2 of 3');

  await toTheEnd();
  await says('marked read');
  let tracked = await held('ao3', '1234567');
  expect([tracked.status, tracked.lastChapter, tracked.work.title]).toEqual(['reading', 3, 'An Invented Title']);
  await site.screenshot({ path: `${pictures}chapter-marked.png` });

  await press('Undo');
  await says('Undone');
  tracked = await held('ao3', '1234567');
  expect(tracked.lastChapter).toBe(2);
});

test('where the page comes to rest inside a chapter is remembered, and the chapter opens there the next time', async () => {
  // (The chapter's text itself is made long: its place is measured through the text, not through the page.)
  await site.evaluate(`(() => { ${TEXT}.style.minHeight = '2400px'; const r = ${TEXT}.getBoundingClientRect(); window.scrollTo(0, scrollY + r.top + 0.4 * (r.height - innerHeight)); })()`);
  await expect
    .poll(async () => {
      const place = (await held('ao3', '1234567')).place;
      return place?.chapter === 3 && Math.abs(place.fraction - 0.4) < 0.02;
    }, { message: 'the place in chapter 3 to reach the hoard' })
    .toBe(true);
  // It marks nothing read.
  expect((await held('ao3', '1234567')).lastChapter).toBe(2);

  await open('ao3-work.html');
  await site.evaluate(`${TEXT}.style.minHeight = '2400px'`);
  await inject('https://archiveofourown.org/works/1234567/chapters/333', true);
  await says('Back where you stopped: 40% through chapter 3');
  expect(Math.abs(((await site.evaluate(throughText)) as number) - 0.4)).toBeLessThan(0.02);
  await site.screenshot({ path: `${pictures}chapter-came-back.png` });

  await press('Start chapter again');
  await says('Hoarded');
  await expect.poll(() => site.evaluate(throughText) as Promise<number>, { message: 'the top of the chapter' }).toBeLessThanOrEqual(0);
});

// --- a list of fics ---------------------------------------------------------------------

test('a listing offers "+ Hoard" on each fic not in the hoard; pressed by the reader, and only then, it hoards', async () => {
  await open('ao3-listing.html');
  await inject('https://archiveofourown.org/tags/Example/works', true);
  await expect.poll(marks).toEqual(['BUTTON:+ Hoard', 'BUTTON:+ Hoard']);
  await says('0 of the 2 fics');

  // Pressed by a script on the page, not by the reader: nothing is added.
  await site.evaluate(MADE_UP_PRESS);
  await quiet();
  expect(await marks()).toEqual(['BUTTON:+ Hoard', 'BUTTON:+ Hoard']);
  expect((await hoard.api('GET', '/library')).entries.map((e: any) => e.work.siteWorkId)).not.toContain('111');

  await hoardButtons().first().click();
  await expect.poll(marks).toEqual(['SPAN:To read', 'BUTTON:+ Hoard']);
  await says('1 of the 2 fics');
  // The fic arrives with its details from the listing.
  const added = await held('ao3', '111');
  expect([added.status, added.work.title, added.work.chaptersPosted]).toEqual(['to_read', 'First Listed', 20]);
  // And listings teach the catalogue about fics nobody has added.
  const seen = await hoard.api('PUT', '/library', { work: { site: 'ao3', siteWorkId: '222' } });
  expect([seen.work.title, seen.work.complete]).toEqual(['Second Listed', true]);
  await hoard.api('DELETE', '/library/ao3/222');
  await site.screenshot({ path: `${pictures}listing.png` });
});

test('the rest of a listing is hoarded at once, onto a shelf the reader chooses first', async () => {
  // (The page was read before fic 222 was taken out of the hoard again: read afresh.)
  await open('ao3-listing.html');
  await inject('https://archiveofourown.org/tags/Example/works', true);
  await says('1 of the 2 fics');

  await press('Hoard the other one');
  await says('Put this fic on which shelf?');
  expect((await hoard.api('GET', '/library')).entries.map((e: any) => e.work.siteWorkId)).not.toContain('222');
  // Everything in a fandom is a list with no end worth reaching: only this page is offered.
  expect(await tick()).toBeNull();
  await site.screenshot({ path: `${pictures}listing-which-shelf.png` });

  await press('Finished');
  await says('2 of the 2 fics');
  expect((await held('ao3', '222')).status).toBe('finished');
  await expect.poll(marks).toEqual(['SPAN:To read', 'SPAN:Finished · ch 2/2']);
  // The fic hoarded before stays where it was.
  expect((await held('ao3', '111')).status).toBe('to_read');
  expect(await panelText()).not.toContain('Hoard the other');
  await hoard.api('DELETE', '/library/ao3/222');
});

test('with a keyboard, what the panel offers next takes the keyboard: it is not dropped back to the top of the page', async () => {
  await open('ao3-listing.html');
  await inject('https://archiveofourown.org/tags/Example/works', true);
  await says('1 of the 2 fics');
  const focused = () => panel<string>(`return root.activeElement?.textContent ?? '';`);

  await panel(`[...root.querySelectorAll('button')].find((b) => b.textContent === 'Hoard the other one').focus();`);
  expect(await focused()).toBe('Hoard the other one');
  await site.keyboard.press('Enter');
  await says('Put this fic on which shelf?');
  await expect.poll(focused).toBe('To read');

  await site.keyboard.press('Tab');
  await site.keyboard.press('Tab');
  await site.keyboard.press('Tab');
  await site.keyboard.press('Tab');
  expect(await focused()).toBe('Cancel');
  await site.keyboard.press('Enter');
  await says('1 of the 2 fics');
  await expect.poll(focused).toBe('Hoard the other one');
  expect((await hoard.api('GET', '/library')).entries.map((e: any) => e.work.siteWorkId)).not.toContain('222');
});

test('"Go to next page" follows the site\'s own pager', async () => {
  await press('Go to next page');
  await expect.poll(left).toBe('https://archiveofourown.org/tags/Example/works?page=2');
});

// --- a list its reader keeps on the site, gone through by itself --------------------------------

/** The site's ids of the fics on a page of the History. */
const listedOn = (page: number) => Array.from({ length: listedOnEach }, (_, at) => listedId(page, at + 1));
const shelfOf = async (id: string): Promise<string | null> => {
  const entries = (await hoard.api('GET', '/library')).entries as { work: { site: string; siteWorkId: string }; status: string }[];
  return entries.find((e) => e.work.site === 'ao3' && e.work.siteWorkId === id)?.status ?? null;
};
const shelvesOf = (page: number) => Promise.all(listedOn(page).map(shelfOf));
const unhoard = async (page: number) => {
  for (const id of listedOn(page)) if ((await shelfOf(id)) !== null) await hoard.api('DELETE', `/library/ao3/${id}`);
};
/** Quick enough for a test, slow enough to see that a page is not left at once. */
const TURN_MS = 500;
const turningPace = (turnMs: number) => `{ dwellMs: 300, retryMs: 600, stillMs: 200, turnMs: ${turnMs}, open: true }`;

test('on a list its reader keeps on the site, the shelf question offers every page after this one too: a box only the reader can tick', async () => {
  expect(listPages).toBe(3);
  await open('readings-1.html');
  await inject(historyAt(1), true, turningPace(TURN_MS));
  await says('0 of the 3 fics');
  await press('Hoard all 3');
  await says('Put these 3 fics on which shelf?');
  expect(await tick()).toEqual({ label: 'Every page after this one too', on: false });
  await site.screenshot({ path: `${pictures}listing-every-page.png` });

  // Ticked by a script on the page, not by the reader: it is not ticked, and only this page is hoarded.
  await panel(`root.querySelector('.tick input').click();`);
  await panel(`root.querySelector('.tick').click();`);
  expect((await tick())!.on).toBe(false);
  await press('Finished');
  await says('3 of the 3 fics');
  expect(await shelvesOf(1)).toEqual(['finished', 'finished', 'finished']);
  await site.waitForTimeout(TURN_MS * 2);
  await quiet();
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();
  expect(await shelvesOf(2)).toEqual([null, null, null]);
  await unhoard(1);
});

test('ticked by the reader, each page after it is gone to by itself, after a while, and hoarded on the same shelf; the last page says all are', async () => {
  await open('readings-1.html');
  await inject(historyAt(1), true, turningPace(TURN_MS));
  await says('0 of the 3 fics');
  await press('Hoard all 3');
  await says('Put these 3 fics on which shelf?');
  await pressTick();
  expect((await tick())!.on).toBe(true);
  await site.screenshot({ path: `${pictures}listing-every-page-ticked.png` });
  const pressed = (await site.evaluate(`Date.now()`)) as number;
  await press('Reading');

  // This page first: said as it goes, with the way to stop it; and only after a while the next page is gone to.
  await says('Hoarding every page: 3 new fics from 1 page so far.');
  expect(await buttons()).toEqual(['Stop']);
  expect(await tick()).toBeNull();
  await site.screenshot({ path: `${pictures}listing-turning.png` });
  expect(await shelvesOf(1)).toEqual(['reading', 'reading', 'reading']);
  await expect.poll(left).toBe(historyAt(2));
  expect(((await site.evaluate(`window.__leftAt`)) as number) - pressed).toBeGreaterThanOrEqual(TURN_MS);
  const first = (await kept())!;
  expect([first.shelf, first.next, first.fics, first.pages]).toEqual(['reading', historyAt(2), 3, 1]);
  expect(Math.abs(Date.now() - first.at)).toBeLessThan(60_000);

  // The next page, as the browser comes to it: it goes on from what was kept, which is kept no longer.
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), first);
  await says('Hoarding every page: 6 new fics from 2 pages so far.');
  expect(await buttons()).toEqual(['Stop']);
  await expect.poll(left).toBe(historyAt(3));
  expect(await shelvesOf(2)).toEqual(['reading', 'reading', 'reading']);
  const second = (await kept())!;
  expect([second.shelf, second.next, second.fics, second.pages]).toEqual(['reading', historyAt(3), 6, 2]);

  // The last page: hoarded, said, and nowhere to go.
  await open('readings-3.html');
  await inject(historyAt(3), true, turningPace(TURN_MS), second);
  await says('Every page is hoarded: 9 new fics from 3 pages.');
  expect(await buttons()).toEqual([]);
  expect(await shelvesOf(3)).toEqual(['reading', 'reading', 'reading']);
  await site.screenshot({ path: `${pictures}listing-every-page-done.png` });
  await site.waitForTimeout(TURN_MS * 2);
  await quiet();
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();
});

test('"Stop" stops it: the page stays, says how far it came, and offers what a list page offers', async () => {
  await unhoard(2);
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS * 6), { shelf: 'waiting', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Hoarding every page: 6 new fics from 2 pages so far.');
  await press('Stop');
  await says('Stopped after 2 pages: 6 new fics. Hoarded: 3 of the 3 fics on this page.');
  expect(await buttons()).toEqual(['Go to next page']);
  await site.screenshot({ path: `${pictures}listing-turning-stopped.png` });
  // (What it had hoarded stays hoarded.)
  expect(await shelvesOf(2)).toEqual(['waiting', 'waiting', 'waiting']);
  await site.waitForTimeout(TURN_MS * 7);
  await quiet();
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();
  // (No page was on its way: nothing was called off.)
  expect(await stayed()).toBe(0);
});

test('"Stop" while the page is being hoarded: what the server was asked for is done and said, and nothing after it', async () => {
  // (The last page of the list, come to by itself: hoarded to its end, the list would be said to be done.)
  await unhoard(3);
  await open('readings-3.html');
  let release!: () => void;
  const held_ = new Promise<void>((done) => { release = done; });
  await site.route('**/library/import', async (route) => {
    await held_;
    await route.continue();
  });
  const started = inject(historyAt(3), true, turningPace(TURN_MS), { shelf: 'waiting', next: historyAt(3), fics: 6, pages: 2, at: Date.now() });
  await says('Hoarding every page: 6 new fics from 2 pages so far.');
  // (The page is drawn, and the server is being asked to hoard its fics.)
  await expect.poll(marks).toEqual(['BUTTON:+ Hoard', 'BUTTON:+ Hoard', 'BUTTON:+ Hoard']);
  await press('Stop');
  await says('Stopped after 2 pages: 6 new fics.');
  expect(await buttons()).toEqual([]);
  release();
  await started;
  await says('Stopped after 2 pages: 6 new fics. Hoarded: 3 of the 3 fics on this page.');
  await site.unroute('**/library/import');
  expect(await buttons()).toEqual([]);
  expect(await marks()).toEqual(['SPAN:Waiting', 'SPAN:Waiting', 'SPAN:Waiting']);
  expect(await shelvesOf(3)).toEqual(['waiting', 'waiting', 'waiting']);
  expect(await panelText()).not.toContain('Every page is hoarded');
  expect(await kept()).toBeNull();
});

test('"Stop" while the next page is on its way: it is called off, the page stays and says how far the list came, and nothing is kept', async () => {
  await unhoard(2);
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'waiting', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Hoarding every page: 6 new fics from 2 pages so far.');
  // (Told to go to the next page: in a browser the page stays until that one has begun to come.)
  await expect.poll(left).toBe(historyAt(3));
  expect((await kept())?.next).toBe(historyAt(3));
  expect(await stayed()).toBe(0);
  await press('Stop');
  await says('Stopped after 2 pages: 6 new fics. Hoarded: 3 of the 3 fics on this page.');
  expect(await buttons()).toEqual(['Go to next page']);
  expect(await stayed()).toBe(1);
  expect(await kept()).toBeNull();
});

test('a page asked for and called off does not come: what "Stop" relies on while the next page is on its way', async () => {
  // (As the script leaves a page and calls that off in use: `leave` and `stay` in src/userscript.ts.)
  await open('readings-1.html');
  const here = site.url();
  let asked = 0;
  await site.route('**/readings-2.html', async (route) => {
    asked += 1;
    await new Promise((done) => setTimeout(done, 1500));
    // (Called off meanwhile: there is nothing left to answer.)
    await route.continue().catch(() => {});
  });
  await site.evaluate(`(() => { location.replace('readings-2.html'); setTimeout(() => window.stop(), 300); })()`);
  await site.waitForTimeout(2500);
  await site.unroute('**/readings-2.html');
  expect(asked).toBe(1);
  expect(site.url()).toBe(here);
  expect(await site.evaluate(`document.title`)).not.toBe('');
});

test('"Stop" pressed before the page was hoarded leaves the page as it was', async () => {
  await unhoard(2);
  await open('readings-2.html');
  // (The server is not answered until Stop has been pressed.)
  let release!: () => void;
  const held_ = new Promise<void>((done) => { release = done; });
  await site.route('**/v1/**', async (route) => {
    await held_;
    await route.continue();
  });
  const started = inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'waiting', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Hoarding every page: 3 new fics from 1 page so far.');
  await press('Stop');
  await says('Stopped after 1 page: 3 new fics.');
  release();
  await started;
  await says('Stopped after 1 page: 3 new fics. Hoarded: 0 of the 3 fics on this page.');
  await site.unroute('**/v1/**');
  expect(await buttons()).toEqual(['Hoard all 3', 'Go to next page']);
  await site.waitForTimeout(TURN_MS * 2);
  await quiet();
  expect(await shelvesOf(2)).toEqual([null, null, null]);
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();
});

test('a page that comes too late, or is not the one the list was on its way to, is a page like any other', async () => {
  // Too late: what was kept is forgotten.
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'reading', next: historyAt(2), fics: 3, pages: 1, at: Date.now() - 10 * 60_000 });
  await says('Hoarded: 0 of the 3 fics on this page.');
  expect(await buttons()).toEqual(['Hoard all 3', 'Go to next page']);
  expect(await kept()).toBeNull();

  // Another page than the one it was on its way to (another tab, say): nothing is done here, and what was kept is left alone.
  const elsewhere = { shelf: 'reading', next: historyAt(3), fics: 3, pages: 1, at: Date.now() };
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), elsewhere);
  await says('Hoarded: 0 of the 3 fics on this page.');
  expect(await kept()).toEqual(elsewhere);
  await site.waitForTimeout(TURN_MS * 2);
  await quiet();
  expect(await shelvesOf(2)).toEqual([null, null, null]);
  expect(await left()).toBeUndefined();
});

test('where the next page of the list should be and is not, that is said, and it ends there', async () => {
  await open('retry-later.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'reading', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Stopped after 1 page: 3 new fics. The next page of the list did not come: open it again to go on from it.');
  expect(await buttons()).toEqual([]);
  expect(await kept()).toBeNull();
  await site.screenshot({ path: `${pictures}listing-turning-did-not-come.png` });

  // The same page with nothing on its way to it: the script has nothing to say there, as before.
  await open('retry-later.html');
  await inject(historyAt(2), true, turningPace(TURN_MS));
  await quiet();
  expect(await panel<boolean>(`return true;`)).toBeNull();
});

test('where the site answers the next page with "asked too often", that is what is said: known by the answer\'s number, as the browser tells it', async () => {
  // The same words on the page as above, answered with 429 this time.
  await open('too-often.html');
  expect(await answeredWith()).toBe(429);
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'reading', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Stopped after 1 page: 3 new fics. The site says it is being asked too often: open this page again in a few minutes to go on from it.');
  expect(await panelText()).not.toContain('did not come');
  expect(await buttons()).toEqual([]);
  expect(await kept()).toBeNull();
  await site.screenshot({ path: `${pictures}listing-turning-asked-too-often.png` });

  // With nothing on its way to it, nothing is said there either.
  await open('too-often.html');
  await inject(historyAt(2), true, turningPace(TURN_MS));
  await quiet();
  expect(await panel<boolean>(`return true;`)).toBeNull();

  // A page that came as pages do is not taken for it, whatever it shows.
  await open('retry-later.html');
  expect(await answeredWith()).toBe(200);
});

test('a browser that does not tell a page what it was answered with: nothing is known, and nothing is made up', async () => {
  await open('retry-later.html');
  await site.evaluate(CONTENT);
  const told = (entries: string) => site.evaluate(`FicHoardContent.statusOfPage({ getEntriesByType: (kind) => (kind === 'navigation' ? ${entries} : [{ responseStatus: 429 }]) })`);
  // (Safari's entry has no such thing; 0 is "not told"; a page with no entry of its own.)
  expect(await told(`[{ name: 'https://archiveofourown.org/users/wren/readings?page=2' }]`)).toBeNull();
  expect(await told(`[{ responseStatus: 0 }]`)).toBeNull();
  expect(await told(`[{ responseStatus: '429' }]`)).toBeNull();
  expect(await told(`[]`)).toBeNull();
  expect(await site.evaluate(`FicHoardContent.statusOfPage({ getEntriesByType: () => { throw new Error('not here'); } })`)).toBeNull();
  expect(await told(`[{ responseStatus: 429 }]`)).toBe(429);
  expect(await told(`[{ responseStatus: 503 }]`)).toBe(503);
});

test('a list that never ended is not followed for ever: after a thousand pages it stops and says so', async () => {
  await unhoard(2);
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'waiting', next: historyAt(2), fics: 2997, pages: 999, at: Date.now() });
  await says('Stopped after 1000 pages: 3000 new fics. Hoarded: 3 of the 3 fics on this page.');
  expect(await buttons()).toEqual(['Go to next page']);
  await site.waitForTimeout(TURN_MS * 2);
  await quiet();
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();

  // One page short of that, it goes on.
  await unhoard(2);
  await open('readings-2.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'waiting', next: historyAt(2), fics: 2994, pages: 998, at: Date.now() });
  await says('Hoarding every page: 2997 new fics from 999 pages so far.');
  await expect.poll(left).toBe(historyAt(3));
});

test('a page of the list with no fic on it is passed over, and the last page with none ends it', async () => {
  // (A page of bookmarks that holds only series, say.)
  await open('readings-2-bare.html');
  await inject(historyAt(2), true, turningPace(TURN_MS), { shelf: 'reading', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Hoarding every page: 3 new fics from 2 pages so far.');
  expect(await buttons()).toEqual(['Stop']);
  await expect.poll(left).toBe(historyAt(3));
  const on = (await kept())!;
  expect([on.shelf, on.next, on.fics, on.pages]).toEqual(['reading', historyAt(3), 3, 2]);

  await open('readings-3-bare.html');
  await inject(historyAt(3), true, turningPace(TURN_MS), on);
  await says('Every page is hoarded: 3 new fics from 3 pages.');
  expect(await buttons()).toEqual([]);
  await site.waitForTimeout(TURN_MS * 2);
  await quiet();
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();
});

test('a page of such a list with no fic on it says so, and offers the way to the next page: stopped there too', async () => {
  await open('readings-2-bare.html');
  await inject(historyAt(2), true, turningPace(TURN_MS));
  await says('There is no fic on this page.');
  expect(await panelText()).not.toContain('Hoarded:');
  expect(await buttons()).toEqual(['Go to next page']);
  expect(await tick()).toBeNull();

  await open('readings-2-bare.html');
  await inject(historyAt(2), true, turningPace(TURN_MS * 6), { shelf: 'reading', next: historyAt(2), fics: 3, pages: 1, at: Date.now() });
  await says('Hoarding every page: 3 new fics from 2 pages so far.');
  await press('Stop');
  await says('Stopped after 2 pages: 3 new fics. There is no fic on this page.');
  expect(await buttons()).toEqual(['Go to next page']);
  await site.waitForTimeout(TURN_MS * 8);
  await quiet();
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();

  // The last page of a list, with none: nothing to go on to.
  await open('readings-3-bare.html');
  await inject(historyAt(3), true, turningPace(TURN_MS));
  await says('There is no fic on this page.');
  expect(await buttons()).toEqual([]);

  // At an address that is no list a reader keeps, a page with no fic on it is no page for the script, as before.
  await open('readings-3-bare.html');
  await inject('https://archiveofourown.org/tags/Example/works?page=3', true, turningPace(TURN_MS));
  await quiet();
  expect(await panel<boolean>(`return true;`)).toBeNull();
});

test('with a keyboard, the box to tick takes the keyboard first, Space ticks it, and the shelves come after it', async () => {
  await unhoard(2);
  await open('readings-2.html');
  // (Stopped by hand here, long before it would go on.)
  await inject(historyAt(2), true, turningPace(60_000));
  await says('Hoarded: 0 of the 3 fics on this page.');
  const focused = () => panel<string>(`const on = root.activeElement; return on ? (on.type === 'checkbox' ? 'box:' + on.closest('label').innerText.trim() : on.textContent) : '';`);

  await panel(`[...root.querySelectorAll('button')].find((b) => b.textContent === 'Hoard all 3').focus();`);
  await site.keyboard.press('Enter');
  await says('Put these 3 fics on which shelf?');
  await expect.poll(focused).toBe('box:Every page after this one too');
  await site.keyboard.press('Space');
  expect((await tick())!.on).toBe(true);
  await site.keyboard.press('Tab');
  expect(await focused()).toBe('To read');
  await site.keyboard.press('Enter');
  await says('Hoarding every page: 3 new fics from 1 page so far.');
  // The keyboard stays in the panel, on what there is to press now.
  await expect.poll(focused).toBe('Stop');
  await site.keyboard.press('Enter');
  await says('Stopped after 1 page: 3 new fics. Hoarded: 3 of the 3 fics on this page.');
  await expect.poll(focused).toBe('Go to next page');
  expect(await left()).toBeUndefined();
  expect(await kept()).toBeNull();
  for (const page of [1, 2, 3]) await unhoard(page);
});

// --- the same on FanFiction.Net ------------------------------------------------------------

test('FanFiction.Net: a fic opened at chapter 4 of 12 is tracked from there, with its details', async () => {
  await open('ffn-work.html');
  await site.evaluate(`document.querySelector('#storytext').style.minHeight = '2400px'`);
  await inject('https://www.fanfiction.net/s/9876543/4/An-Invented-Story', true);
  await says('not in your hoard');

  await press('Hoard it');
  await says('chapter 3 of 12');
  // By the clock, on purpose, as above: time for a mark that must not come.
  await site.waitForTimeout(900);
  expect((await held('ffn', '9876543')).lastChapter).toBe(3);

  await toTheEnd();
  await says('marked read');
  const story = await held('ffn', '9876543');
  expect([story.lastChapter, story.work.title, story.work.meta.summary, story.work.readUrl]).toEqual([4, 'An Invented Story', 'An invented story summary.', 'https://www.fanfiction.net/s/9876543/5/']);
});

test('re-opening an earlier chapter does not move progress back', async () => {
  await open('ffn-work.html');
  await inject('https://www.fanfiction.net/s/9876543/2/An-Invented-Story', true);
  await says('chapter 4 of 12');
  await toTheEnd();
  // By the clock again: time for a mark that must not come.
  await site.waitForTimeout(1800);
  expect((await held('ffn', '9876543')).lastChapter).toBe(4);
  expect(await panelText()).toContain('chapter 4 of 12');
});

test('a chapter that could not be marked read says so, and is tried again by itself once the server answers', async () => {
  await open('ffn-work.html');
  await site.evaluate(`document.querySelector('#storytext').style.minHeight = '2400px'`);
  await inject('https://www.fanfiction.net/s/9876543/5/An-Invented-Story', true);
  await says('chapter 4 of 12');

  await site.context().setOffline(true);
  await toTheEnd();
  await says('Chapter 5 could not be marked read');
  expect(await panelText()).toContain('Try now');

  await site.context().setOffline(false);
  await expect.poll(panelText, { message: 'the mark to be tried again by itself', timeout: 10_000 }).toContain('Chapter 5 marked read');
  expect((await held('ffn', '9876543')).lastChapter).toBe(5);
});

test('FanFiction.Net: a listing shows the shelf of a fic already hoarded, gives it its details, and adds the rest', async () => {
  // Hoarded earlier by its link alone (shared to the app): the hoard knows nothing of it but that.
  await hoard.api('PUT', '/library', { work: { site: 'ffn', siteWorkId: '555' } });
  await open('ffn-listing.html');
  await inject('https://www.fanfiction.net/u/1/someone', true);
  await expect.poll(marks).toEqual(['SPAN:To read', 'BUTTON:+ Hoard']);
  await expect.poll(async () => (await held('ffn', '555')).work.title, { message: 'the fic to gain its details from the listing' }).toBe('A Favourite');
  // Here the title is a link. A mark stands after it, not inside it: inside, a screen reader reads the mark out as part of the
  // title, and a button there is a thing to press inside another. The button is named for its fic.
  const where = () => site.evaluate(`[...document.querySelectorAll('.fichoard-mark')].map((e) => [e.closest('a') === null, e.previousElementSibling?.className])`);
  expect(await where()).toEqual([[true, 'stitle'], [true, 'stitle']]);
  expect(await site.evaluate(`[...document.querySelectorAll('a.stitle')].map((a) => a.textContent)`)).toEqual(['A Favourite', 'Single']);
  expect(await hoardButtons().getAttribute('aria-label')).toBe('+ Hoard: Single');

  await hoardButtons().first().click();
  await expect.poll(marks).toEqual(['SPAN:To read', 'SPAN:To read']);
  expect(await where()).toEqual([[true, 'stitle'], [true, 'stitle']]);
  const added = await held('ffn', '666');
  expect([added.work.title, added.work.language, added.work.meta.language]).toEqual(['Single', undefined, 'Spanish']);
});

test('in use, what a mark says is closed to the page: a hoarded fic and one that is not look the same to the site\'s scripts, and a press still hoards', async () => {
  // (One of the two listed is hoarded and being read; the other, hoarded by the test before this one, is not any more.)
  await hoard.api('PUT', '/library', { work: { site: 'ffn', siteWorkId: '555' } });
  await hoard.api('POST', '/progress', { work: { site: 'ffn', siteWorkId: '555' }, chapter: 3 });
  await hoard.api('DELETE', '/library/ffn/666');
  const hoarded = async () => (await hoard.api('GET', '/library')).entries.map((e: any) => `${e.work.site}/${e.work.siteWorkId}`);
  expect(await hoarded()).not.toContain('ffn/666');
  await open('ffn-listing.html');
  // (Started as the script starts itself: nothing made open for a test.)
  await inject('https://www.fanfiction.net/u/1/someone', true, '{ dwellMs: 300, retryMs: 600, stillMs: 200 }');
  const seen = () => site.evaluate(`[...document.querySelectorAll('.fichoard-mark')].map((e) => [e.outerHTML, e.shadowRoot === null, e.textContent, e.innerText])`);
  await expect.poll(async () => ((await seen()) as unknown[]).length, { message: 'both fics to be marked' }).toBe(2);
  const mark = ['<span class="fichoard-mark"></span>', true, '', ''];
  expect(await seen()).toEqual([mark, mark]);
  // Nothing of it is written into the page beside the marks either: no shelf, no chapter, no style sheet naming them.
  expect(await site.evaluate(`[document.body.innerText.includes('Hoard'), /Reading|To read|ch 3/.test(document.body.innerText), document.getElementById('fichoard-mark-style')]`)).toEqual([false, false, null]);

  // The reader's own press, where the second mark is, hoards that fic.
  const at = (await site.evaluate(`(() => { const r = document.querySelectorAll('.fichoard-mark')[1].getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2 }; })()`)) as { x: number; y: number };
  await site.mouse.click(at.x, at.y);
  await expect.poll(hoarded, { message: 'the second fic to be hoarded' }).toContain('ffn/666');
  expect(await seen()).toEqual([mark, mark]);
});

test('the panel is a named part of the page that tells only its message as it changes, and it never covers most of the window', async () => {
  await open('ao3-listing.html');
  await inject('https://archiveofourown.org/tags/Example/works', true);
  await says('of the 2 fics');
  const box = await panel<Record<string, string | null>>(`const box = root.querySelector('.box'); const msg = root.querySelector('.msg');
    return { role: box.getAttribute('role'), name: box.getAttribute('aria-label'), lang: box.lang, told: msg.getAttribute('role'), scrolls: getComputedStyle(box).overflowY };`);
  expect(box).toEqual({ role: 'region', name: 'Fic Hoard', lang: 'en', told: 'status', scrolls: 'auto' });
  // In a window made very short (a page magnified four times over), the panel takes two fifths of it at most, and what does not
  // fit is scrolled to inside it.
  const before = site.viewportSize()!;
  await site.setViewportSize({ width: 320, height: 256 });
  const tall = await panel<{ box: number; window: number }>(`return { box: root.querySelector('.box').getBoundingClientRect().height, window: innerHeight };`);
  expect(tall!.box).toBeLessThanOrEqual(tall!.window * 0.4 + 1);
  await site.setViewportSize(before);
});

// --- AO3's chapter list -------------------------------------------------------------------

test('a chapter list opened for one chapter goes straight to that chapter; opened by hand, it is left alone', async () => {
  // AO3 cannot be asked for "chapter 3" by number: its chapter list, opened for chapter 3, leads on.
  await open('ao3-navigate.html');
  await inject('https://archiveofourown.org/works/1234567/navigate#chapter-3', true);
  await expect.poll(left).toBe('https://archiveofourown.org/works/1234567/chapters/333');
  expect(await site.evaluate(`Boolean(document.querySelector('#fichoard-panel'))`)).toBe(false);

  await open('ao3-navigate.html');
  await inject('https://archiveofourown.org/works/1234567/navigate', true);
  await quiet();
  expect(await left()).toBeUndefined();
});

// --- a connection that is no more -----------------------------------------------------------

test('a browser whose connection has been withdrawn says so, and forgets it', async () => {
  await open('ao3-listing.html');
  await inject('https://archiveofourown.org/tags/Example/works', { token: 'fh_this-token-was-removed-000000' }, '{ open: true }');
  await says('no longer connected');
  expect(await site.evaluate(`window.__cfg`)).toBeNull();
});

// --- what the app's reader runs in a site's page ---------------------------------------------
// The same reading of the page, but the page is only ever ASKED: it is given no address and no
// token, and has nothing to call.

const ask = async (as: string): Promise<any> => JSON.parse((await site.evaluate(`FicHoardPage.read(${JSON.stringify(as)})`)) as string);

test('the app\'s page reader says what fic page this is, where the screen is in the chapter, and hands over the chapter', async () => {
  const at = 'https://archiveofourown.org/works/1234567/chapters/333';
  await open('ao3-work.html');
  await site.evaluate(`document.querySelector('#chapters').style.minHeight = '2400px'`);
  await site.evaluate(PAGE_READER);
  let shown = await ask(at);
  expect([shown.kind, shown.site, shown.work.title, shown.here, shown.end]).toEqual(['story', 'ao3', 'An Invented Title', 3, false]);
  expect(shown.work.summary).toMatch(/^An invented summary/);

  await site.evaluate(`(() => { ${TEXT}.style.minHeight = '2400px'; FicHoardPage.goTo(0.5); })()`);
  shown = await ask(at);
  expect(Math.abs(shown.at - 0.5)).toBeLessThan(0.02);
  expect([shown.whole, shown.end]).toEqual([false, false]);

  await toTheEnd();
  expect((await ask(at)).end).toBe(true);

  // The chapter for the reader view: title, authors, the text as plain formatting, the chapter summary as a note.
  const chapter = JSON.parse((await site.evaluate(`FicHoardPage.chapter(${JSON.stringify(at)})`)) as string);
  expect([chapter.title, chapter.authors.join(), chapter.here, chapter.parts.length]).toEqual(['An Invented Title', 'someone', 3, 1]);
  expect(chapter.parts[0].html).toBe('<p>placeholder</p>');
  expect(chapter.parts[0].before[0].label).toBe('Summary');
  expect(JSON.stringify(chapter)).not.toContain('<script');

  // It adds nothing to the page a site script could use: no address, no token, only its three
  // questions and "go to this place".
  expect(await site.evaluate(`Object.keys(FicHoardPage).sort().join()`)).toBe('chapter,goTo,mark,read');
  expect(await site.evaluate(`document.documentElement.outerHTML.includes('fh_')`)).toBe(false);
  expect(await site.evaluate(`Boolean(document.querySelector('#fichoard-panel'))`)).toBe(false);
});

test('on a listing it reports every fic, and a "+ Hoard" pressed by the reader only leaves a note for the app, once', async () => {
  const at = 'https://archiveofourown.org/tags/Example/works';
  await open('ao3-listing.html');
  await site.evaluate(OPEN_ROOTS);
  await site.evaluate(PAGE_READER);
  let shown = await ask(at);
  expect([shown.kind, shown.works.length, shown.wanted.length]).toEqual(['listing', 2, 0]);

  await site.evaluate(`FicHoardPage.mark('{}')`);
  expect(await marks()).toEqual(['BUTTON:+ Hoard', 'BUTTON:+ Hoard']);

  // Pressed by a script on the page: no note.
  await site.evaluate(MADE_UP_PRESS);
  expect((await ask(at)).wanted).toEqual([]);

  await hoardButtons().first().click();
  shown = await ask(at);
  expect(shown.wanted).toEqual(['111']);
  expect((await ask(at)).wanted).toEqual([]);
  expect((await marks())[0]).toBe('BUTTON:Hoarding…');

  // Told the fic is now hoarded, it shows the shelf instead.
  await site.evaluate(`FicHoardPage.mark(${JSON.stringify(JSON.stringify({ 111: { status: 'to_read', lastChapter: 0, chaptersPosted: 5, newChapters: 0 } }))})`);
  expect(await marks()).toEqual(['SPAN:To read', 'BUTTON:+ Hoard']);

  // A page that is neither a fic nor a listing is left alone.
  expect(JSON.parse((await site.evaluate(`FicHoardPage.read('https://example.org/somewhere-else')`)) as string).kind).toBe('other');
});

test('of a list its reader keeps on the site, the app\'s page reader says where it goes on and whether it ends here; a page of it with no fic on it is a list all the same', async () => {
  const shown = async (file: string, as: string) => {
    await open(file);
    await site.evaluate(PAGE_READER);
    const said = await ask(as);
    return [said.kind, said.works?.length, said.next, said.end];
  };
  expect(await shown('readings-1.html', historyAt(1))).toEqual(['listing', 3, historyAt(2), false]);
  expect(await shown('readings-3.html', historyAt(3))).toEqual(['listing', 3, null, true]);
  expect(await shown('readings-2-bare.html', historyAt(2))).toEqual(['listing', 0, historyAt(3), false]);
  expect(await shown('readings-3-bare.html', historyAt(3))).toEqual(['listing', 0, null, true]);
  // A list with no way on drawn at all (one page long) does not say it ends: there is nothing to say it with.
  expect((await shown('ao3-listing.html', 'https://archiveofourown.org/tags/Example/works'))[3]).toBe(false);

  // What makes such a page a list is where it is, and the site's own way on: the same page somewhere else is none,
  // and neither is what the site shows there instead of the list.
  expect(await shown('readings-3-bare.html', 'https://archiveofourown.org/tags/Example/works?page=3')).toEqual(['other', undefined, undefined, undefined]);
  expect(await shown('retry-later.html', historyAt(2))).toEqual(['other', undefined, undefined, undefined]);
});

test('a page that had put its own answers under the reader\'s name is not believed; a chapter list names the chapter to go on to', async () => {
  await open('ao3-navigate.html');
  await site.evaluate(`window.FicHoardPage = { read: () => '{"kind":"story","site":"ao3","work":{"siteWorkId":"1"},"here":99,"end":true}', chapter: () => '', mark: () => 0 }`);
  await site.evaluate(PAGE_READER);
  const onward = await ask('https://archiveofourown.org/works/1234567/navigate#chapter-2');
  expect(onward.kind).toBe('other');
  expect(onward.forward).toBe('https://archiveofourown.org/works/1234567/chapters/222');
  expect((await ask('https://archiveofourown.org/works/1234567/navigate')).forward).toBeNull();
});

test('nothing either script ran threw an error in the page', () => {
  expect(errors).toEqual([]);
});
