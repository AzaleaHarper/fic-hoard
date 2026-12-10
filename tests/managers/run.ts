/**
 * The browser script inside a real userscript manager, in a real browser.
 *
 *   node tests/managers/run.ts firefox <Violentmonkey .zip or .xpi>
 *   node tests/managers/run.ts chrome  <unpacked Violentmonkey (Manifest V3) directory>
 *
 * Everything the other suites stand in for is real here: the manager reads the
 * script's header, decides where it runs, installs it from its own "confirm"
 * page, keeps its storage and makes its requests. The fic sites are the sample
 * pages, served at the sites' own addresses (sites.ts); the Fic Hoard server is
 * a real one, in memory. Needs `geckodriver` or `chromedriver`, and `openssl`.
 */
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createApp } from '../../apps/server/src/app.ts';
import { openDb } from '../../apps/server/src/db.ts';
import { listen } from '../../apps/server/src/serve.ts';
import { makeConnectionCode } from '../../packages/content/src/platform.ts';
import { listedId, listedOnEach, listPages, readersListPage, retryLaterPage } from '../env/lists.ts';
import { startSites } from './sites.ts';
import { Driver, KEY } from './webdriver.ts';

const [browser, managerPath] = process.argv.slice(2);
if ((browser !== 'firefox' && browser !== 'chrome') || !managerPath) {
  console.error('usage: node tests/managers/run.ts firefox|chrome <path to the userscript manager>');
  process.exit(2);
}
const manager = resolve(managerPath);
const here = (path: string) => fileURLToPath(new URL(path, import.meta.url));
const OUT = here(`./out/${browser}/`);
rmSync(OUT, { recursive: true, force: true });
mkdirSync(OUT, { recursive: true });

let failed = 0;
const check = (what: string, ok: unknown, detail: unknown = '') => {
  if (!ok) failed++;
  console.log(`${ok ? 'PASS' : 'FAIL'} [${browser}] ${what}${ok || detail === '' ? '' : `\n       ${typeof detail === 'string' ? detail : JSON.stringify(detail)}`}`);
};

// --- a real server, with a reader who has made a connection code -----------------

const db = openDb(':memory:');
const server = await listen(createApp({ db, signup: 'open', contact: 'the project page', admins: [] }), 0, '127.0.0.1');
const serverUrl = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
const api = async (method: string, path: string, body?: object, token?: string): Promise<any> => {
  const res = await fetch(`${serverUrl}/v1${path}`, { method, headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) }, body: body ? JSON.stringify(body) : undefined });
  return res.status === 204 ? null : res.json();
};
const session = (await api('POST', '/accounts', { username: 'tester', password: 'correct horse battery' })).token as string;
const device = (await api('POST', '/tokens', { name: 'Browser script' }, session)).token as string;
const code = makeConnectionCode({ server: serverUrl, token: device });
const entryOf = async (key: string) => api('GET', `/library/${key}`, undefined, session);

// --- the sample pages at the sites' addresses, and the built script to install ---------

const AO3 = 'https://archiveofourown.org';
/** A list its reader keeps on the site: three pages of three fics, each page leading to the next (tests/env/lists.ts). */
const HISTORY = '/users/wren/readings';
/** Another reader's, of fics of its own, whose second page takes a long while to come. */
const SLOW = '/users/slow/readings';
const SLOW_LIST = 2;
const SLOW_MS = 8000;
/** A third reader's, of fics of its own again: its third page the site answers with "asked too often" (429). */
const HALTED = '/users/halted/readings';
const HALTED_LIST = 3;
const HALTED_AT = 3;
const sites = await startSites(here('../../packages/core/test/fixtures/'), {
  'archiveofourown.org': {
    '/tags/Example/works': 'ao3-listing.html',
    '/works/1234567/chapters/333': 'ao3-work.html',
    '/works/1234567/navigate': 'ao3-navigate.html',
    [HISTORY]: (asked) => readersListPage(HISTORY, Number(asked.searchParams.get('page') ?? '1')),
    [SLOW]: async (asked) => {
      const page = Number(asked.searchParams.get('page') ?? '1');
      if (page > 1) await new Promise((done) => setTimeout(done, SLOW_MS));
      return readersListPage(SLOW, page, { list: SLOW_LIST });
    },
    [HALTED]: (asked) => {
      const page = Number(asked.searchParams.get('page') ?? '1');
      return page < HALTED_AT ? readersListPage(HALTED, page, { list: HALTED_LIST }) : { status: 429, body: retryLaterPage };
    },
  },
  'www.fanfiction.net': {},
  'm.fanfiction.net': {},
});
const script = readFileSync(here('../../packages/content/dist/fic-hoard.user.js'));
const downloads = createServer((req, res) => {
  if (req.url?.startsWith('/fic-hoard.user.js')) res.writeHead(200, { 'content-type': 'text/javascript; charset=utf-8' }).end(script);
  else res.writeHead(404).end();
});
await new Promise<void>((done) => downloads.listen(0, '127.0.0.1', done));
const scriptUrl = `http://127.0.0.1:${(downloads.address() as AddressInfo).port}/fic-hoard.user.js`;

// --- the browser, with the manager in it -----------------------------------------------

const [proxyHost, proxyPort] = sites.proxy.split(':') as [string, string];
let driver: Driver;
let loaded = '';
if (browser === 'firefox') {
  driver = await Driver.start('geckodriver', 4444, {
    acceptInsecureCerts: true,
    'moz:firefoxOptions': {
      args: ['-headless'],
      prefs: {
        'network.proxy.type': 1,
        'network.proxy.http': proxyHost, 'network.proxy.http_port': Number(proxyPort),
        'network.proxy.ssl': proxyHost, 'network.proxy.ssl_port': Number(proxyPort),
        'network.proxy.allow_hijacking_localhost': false,
        'extensions.update.enabled': false,
        'app.update.enabled': false,
      },
    },
    // The manager's install page is an extension's page. Firefox lets a test read and press there only
    // when it has been started with leave to reach the browser's own parts (this is a test browser
    // with a throwaway profile).
  }, ['--allow-system-access'], { MOZ_REMOTE_ALLOW_SYSTEM_ACCESS: '1' });
  // As about:debugging does: installed for this run, which needs no signature.
  await driver.cmd('POST', '/moz/addon/install', { path: manager, temporary: true });
} else {
  driver = await Driver.start('chromedriver', 9515, {
    acceptInsecureCerts: true,
    webSocketUrl: true,
    'goog:chromeOptions': {
      ...(process.env.CHROME_BIN ? { binary: process.env.CHROME_BIN } : {}),
      // Chrome takes an unpacked extension from a test only over its debugging pipe, and only when told it may.
      args: ['--headless=new', '--no-sandbox', '--disable-gpu', '--window-size=1280,900', `--proxy-server=${sites.proxy}`,
        '--remote-debugging-pipe', '--enable-unsafe-extension-debugging', '--no-first-run', '--disable-background-networking', '--disable-component-update', '--disable-sync'],
    },
  });
  loaded = await driver.bidi('webExtension.install', { extensionData: { type: 'path', path: manager } }).then((r) => `loaded as ${r.extension}`, (e) => String(e.message));
  check('the manager can be loaded into Chrome', loaded.startsWith('loaded as '), loaded);
  // Chrome runs userscripts only for an extension the reader has allowed to ("Allow User Scripts").
  await driver.goto('chrome://extensions/');
  const allowed = await driver.jsAsync<string>(`
    const done = arguments[arguments.length - 1];
    chrome.developerPrivate.getExtensionsInfo().then(async (all) => {
      const m = all.find((e) => /violentmonkey/i.test(e.name));
      if (!m) return done('no manager among: ' + all.map((e) => e.name).join(', '));
      await chrome.developerPrivate.updateExtensionConfiguration({ extensionId: m.id, userScriptsAccess: true });
      const now = await chrome.developerPrivate.getExtensionInfo(m.id);
      done(now.userScriptsAccess?.isActive ? 'ok' : 'still not allowed: ' + JSON.stringify(now.userScriptsAccess));
    }).catch((e) => done(String(e)));`);
  check('the manager is loaded and allowed to run userscripts', allowed === 'ok', allowed);
}

const shot = async (name: string) => driver.screenshot().then((png) => writeFileSync(`${OUT}${name}.png`, png), (e) => console.log(`  no screenshot ${name}: ${String(e.message).split(': ').slice(1).join(': ')}`));
const describeTabs = async () => {
  const out: string[] = [];
  const back = await driver.tab().catch(() => null);
  for (const t of await driver.tabs()) {
    await driver.toTab(t);
    out.push(await driver.url());
  }
  if (back) await driver.toTab(back).catch(() => {});
  return out;
};

try {
  // --- 1. install the script the way a reader does: open its address, confirm in the manager --------
  const first = await driver.tab();
  let confirm = '';
  const installPage = async () => {
    for (const t of await driver.tabs()) {
      await driver.toTab(t);
      if (/\/confirm\//.test(await driver.url())) {
        confirm = t;
        return true;
      }
    }
    return false;
  };
  // A manager that has only just been loaded may not be listening for script addresses yet, and
  // then the browser simply shows the file. Nothing outside the manager says when it is ready, so:
  // open the address, look at what that did, and open it again if it did nothing.
  let opened = false;
  let why = '';
  for (let attempt = 1; attempt <= 5 && !opened; attempt++) {
    if (attempt > 1) {
      console.log(`  the manager did not take the script's address (attempt ${attempt - 1}): opening it again`);
      await driver.toTab(first).catch(() => {});
      await driver.goto('about:blank').catch(() => {});
    }
    await driver.goto(scriptUrl).catch(() => {}); // the manager takes the navigation over
    opened = await driver.waitFor("the manager's install page", installPage, 8000).then(() => true, (e) => { why = e.message; return false; });
  }
  if (!opened) check("opening the script's address brings up the manager's install page", false, `${why}; tabs: ${(await describeTabs()).join(' | ')}`);
  if (confirm) {
    await driver.toTab(confirm);
    // The manager's own page, used as a reader uses it. Chrome lets a test read it and press its button.
    // Firefox lets a test do neither in an extension's page, so there the page is given time to read the
    // script and its own shortcut is typed ("Install (Ctrl-Enter)"); the screenshots show what happened, and
    // the checks that follow fail if the script was not installed.
    const readable = await driver.text('body').then(() => true, () => false);
    if (readable) {
      await driver.waitFor('the script to be read by the manager', async () => /Fic Hoard/.test(await driver.text('body')));
      await shot('01-manager-install-page');
      const text = await driver.text('body');
      check("the manager's install page names the script and the sites it runs on", /Fic Hoard/.test(text) && /archiveofourown\.org/.test(text), text.slice(0, 400));
      const button = await driver.waitFor('the install button', () => driver.findXpath(`//button[not(@disabled) and starts-with(normalize-space(.), 'Install')]`)).catch(() => null);
      if (button) await driver.press(button);
      const installed = await driver.waitFor('the manager to say it is installed', async () => /installed/i.test(await driver.text('body')), 15_000).catch(() => false);
      await shot('02-installed');
      check('the script can be installed from that page', button && installed, (await driver.text('body')).slice(0, 300));
    } else {
      // A page that cannot be read gives nothing to wait on, and a test that waits a set time
      // and hopes is not a test: say so. (Firefox needs --allow-system-access for these pages.)
      check("the manager's install page can be read by the test", false, 'the page gave no text');
    }
    // Some managers close their install page themselves.
    if ((await driver.tabs()).includes(confirm) && (await driver.tabs()).length > 1) await driver.closeTab().catch(() => {});
  }
  const left = await driver.tabs();
  await driver.toTab(left.includes(first) ? first : left[0]!);

  if (browser === 'chrome') {
    // What the manager itself holds, asked on one of its own pages.
    await driver.goto(`chrome-extension://${loaded.replace('loaded as ', '')}/options/index.html`).catch(() => {});
    console.log('  manager state:', await driver.jsAsync<string>(`
      const done = arguments[arguments.length - 1];
      (async () => {
        if (!chrome.userScripts) return 'no chrome.userScripts';
        const worlds = await chrome.userScripts.getScripts();
        return 'registered with the browser: ' + worlds.length + ' ' + JSON.stringify(worlds.map((w) => [w.id, w.matches, w.world, w.runAt]));
      })().then(done, (e) => done('asking failed: ' + e));`).catch((e) => String(e.message)));
  }

  // --- 2. a listing, not connected yet: the panel offers to connect -------------------------------
  await driver.goto(`${AO3}/tags/Example/works`);
  // (On the first page opened after installing, as someone installing it does: not loaded again.)
  const there = await driver.waitFor('the script to draw its panel', () => driver.js<boolean>(`return !!document.querySelector('#fichoard-panel')`), 20_000).catch(() => false);
  await shot('03-listing-not-connected');
  check('the script runs on a fic site inside the manager', there, { url: await driver.url(), title: await driver.js('return document.title'), seen: sites.seen, refused: sites.refused });
  check('the page cannot look inside the panel', await driver.js<boolean>(`return document.querySelector('#fichoard-panel')?.shadowRoot === null`));

  // The panel is closed to the page, so it is used as a reader with a keyboard uses it: Tab from the
  // last thing on the page reaches "Hide", then "Connect".
  const intoPanel = async (tabs: number) => {
    await driver.js(`const all = [...document.body.querySelectorAll('a[href], button')].filter((e) => e.getClientRects().length); all.at(-1).focus();`);
    await driver.keys(...Array<string>(tabs).fill(KEY.tab));
    return driver.js<boolean>(`return document.activeElement === document.querySelector('#fichoard-panel')`);
  };
  check('the panel can be reached with the keyboard', await intoPanel(2));
  await driver.keys(KEY.space);
  let question = await driver.waitFor('the question for the connection code', () => driver.asked(), 6_000).catch(() => null);
  check('"Connect" can be pressed with the keyboard', question !== null);
  if (question === null) {
    // With the pointer, then: "Connect" is the button at the foot of the panel, on its left.
    const at = await driver.js<{ left: number; bottom: number }>(`const r = document.querySelector('#fichoard-panel').getBoundingClientRect(); return { left: r.left, bottom: r.bottom };`);
    console.log('  the panel is at', JSON.stringify(at), await driver.js('return [...document.querySelector("#fichoard-panel").getClientRects()].length + " rects; inner " + innerWidth + "x" + innerHeight'));
    await driver.pressAt(at.left + 50, at.bottom - 30);
    question = await driver.waitFor('the question for the connection code', () => driver.asked(), 6_000).catch(() => null);
  }
  check('"Connect" asks for the connection code in the browser\'s own box', question && /connection code/i.test(question), question);
  if (question) await driver.answer(code);

  // --- 3. connected: the listing is marked, and "+ Hoard" hoards ------------------------------------
  const marks = await driver.waitFor('the listing to be marked', async () => (await driver.js<number>(`return document.querySelectorAll('.fichoard-mark').length`)) >= 2, 20_000).catch(() => false);
  await shot('04-listing-connected');
  check('once connected, every fic on the listing is marked (the manager kept the connection and made the requests)', marks, { marks: await driver.js(`return document.querySelectorAll('.fichoard-mark').length`) });
  // What a mark says is closed to the page, and so to this: by a fic not hoarded it is the "+ Hoard" button, and neither of
  // these two is hoarded. The press lands on the mark, as a reader's does.
  check('what the marks say is closed to the page', await driver.js<boolean>(`return [...document.querySelectorAll('.fichoard-mark')].every((e) => e.shadowRoot === null && e.textContent === '')`));
  await driver.click('.fichoard-mark');
  const hoarded = await driver.waitFor('the fic to reach the hoard', async () => (await entryOf('ao3/111')).status === 'to_read', 15_000).catch(() => false);
  check('"+ Hoard" on a listing adds the fic', hoarded, await entryOf('ao3/111'));

  // --- 4. the connection is kept from page to page; a chapter is marked read at its end ---------------
  await api('POST', '/progress', { work: { site: 'ao3', siteWorkId: '1234567' }, chapter: 2 }, session);
  await driver.goto(`${AO3}/works/1234567/chapters/333`);
  await driver.waitFor('the panel on the chapter', () => driver.js<boolean>(`return !!document.querySelector('#fichoard-panel')`), 20_000).catch(() => {});
  await driver.js('window.scrollTo(0, document.documentElement.scrollHeight)');
  const read = await driver.waitFor('the chapter to be marked read', async () => (await entryOf('ao3/1234567')).lastChapter === 3, 25_000).catch(() => false);
  await shot('05-chapter-marked');
  check('a chapter is marked read when its end has been on screen', read, await entryOf('ao3/1234567'));

  // --- 5. "Continue at chapter 3" lands on the fic's chapter list: the script goes on to the chapter ---
  await driver.goto(`${AO3}/works/1234567/navigate#chapter-3`);
  const onward = await driver.waitFor('the chapter to open', async () => (await driver.url()) === `${AO3}/works/1234567/chapters/333`, 20_000).catch(() => false);
  check('a chapter list opened for one chapter goes on to that chapter', onward, await driver.url());

  // --- 6. every page of a list its reader keeps on the site: what is kept from one page to the next, the manager keeps ---
  // (How far the list has come is kept with the manager only on the way from a page to the next. Whether it is still
  // there when the next page starts is the manager's doing: nothing but a real one can show it.)
  await driver.goto(`${AO3}${HISTORY}`);
  const listed = await driver.waitFor('the list to be marked', async () => (await driver.js<number>(`return document.querySelectorAll('.fichoard-mark').length`)) >= listedOnEach, 20_000).catch(() => false);
  check('a list its reader keeps on the site is marked', listed, { marks: await driver.js(`return document.querySelectorAll('.fichoard-mark').length`), url: await driver.url() });
  // With the keyboard again: "Hide", then "Hoard all 3". The question of the shelf puts the keyboard in its box to tick
  // ("Every page after this one too"): ticked, and the shelf after it ("To read") pressed.
  const settle = () => new Promise((done) => setTimeout(done, 400));
  check('the panel on the list can be reached with the keyboard', await intoPanel(2));
  await driver.keys(KEY.space);
  await settle();
  await driver.keys(KEY.space);
  await settle();
  await driver.keys(KEY.tab);
  await driver.keys(KEY.space);
  await shot('06-list-first-page');
  const lastPage = `${AO3}${HISTORY}?page=${listPages}`;
  const through = await driver.waitFor('the last page of the list', async () => (await driver.url()) === lastPage, 60_000).catch(() => false);
  const everyFic = Array.from({ length: listPages }, (_, page) => Array.from({ length: listedOnEach }, (_, place) => listedId(page + 1, place + 1))).flat();
  const shelves = async () => Promise.all(everyFic.map(async (id) => (await entryOf(`ao3/${id}`)).status ?? null));
  const hoardedAll = await driver.waitFor('every fic of the list to reach the hoard', async () => (await shelves()).every((shelf) => shelf === 'to_read'), 30_000).catch(() => false);
  await shot('07-list-last-page');
  const pagesAsked = sites.seen.flatMap((asked, at) => (asked.startsWith(`archiveofourown.org ${HISTORY}`) ? [{ asked: asked.split(' ')[1], at: sites.seenAt[at]! }] : []));
  check('ticked for every page, the list is gone through by itself to its last page: the manager kept, from page to page, how far it had come', through, { url: await driver.url(), asked: pagesAsked.map((page) => page.asked) });
  check('every fic of every page is on the shelf chosen', hoardedAll, await shelves());
  check('each page of the list was asked for once, in turn', JSON.stringify(pagesAsked.map((page) => page.asked)) === JSON.stringify(Array.from({ length: listPages }, (_, page) => (page === 0 ? HISTORY : `${HISTORY}?page=${page + 1}`))), pagesAsked.map((page) => page.asked));
  // (The script's own pace: a page stays five seconds before the next is asked for.)
  const waits = pagesAsked.slice(1).map((page, at) => page.at - pagesAsked[at]!.at);
  check('a page was not left before its while was up', waits.length === listPages - 1 && waits.every((wait) => wait >= 5000), waits);

  // --- 7. "Stop" while the next page of such a list is on its way: the page asked for is called off, and this one stays ---
  // (The browser's own "stop", asked for by a script the manager keeps apart from the page: whether that reaches the
  // browser is again the manager's doing. In Firefox only: Chrome takes no key press from a test while a page is on its
  // way, neither from its driver nor over BiDi; it is held back until that page has come. That Chrome calls a page off
  // when asked is shown without a manager, in tests/script.)
  if (browser === 'firefox') {
    await driver.goto(`${AO3}${SLOW}`);
    await driver.waitFor('the slow list to be marked', async () => (await driver.js<number>(`return document.querySelectorAll('.fichoard-mark').length`)) >= listedOnEach, 20_000).catch(() => false);
    check('the panel on the slow list can be reached with the keyboard', await intoPanel(2));
    await driver.keys(KEY.space);
    await settle();
    await driver.keys(KEY.space);
    await settle();
    await driver.keys(KEY.tab);
    await driver.keys(KEY.space);
    // (The keyboard is now on "Stop", the only thing the panel offers while the list is gone through.)
    const secondPage = `archiveofourown.org ${SLOW}?page=2`;
    const onItsWay = await driver.waitFor('the second page of the slow list to be asked for', async () => sites.seen.includes(secondPage), 30_000).catch(() => false);
    check('the next page of the slow list is asked for by itself', onItsWay, sites.seen.filter((asked) => asked.includes(SLOW)));
    await settle();
    await driver.keys(KEY.space);
    // (Pressed while that page had still to come, not after it.)
    const sinceAsked = Date.now() - (sites.seenAt[sites.seen.indexOf(secondPage)] ?? 0);
    check('"Stop" was pressed while the next page was still on its way', onItsWay && sinceAsked < SLOW_MS - 1000, { sinceAsked });
    // Longer than that page takes to come: had it not been called off, it would be showing by now.
    await new Promise((done) => setTimeout(done, SLOW_MS + 3000));
    await shot('08-list-stopped-on-its-way');
    check('"Stop" while the next page is on its way calls it off: the page stays', onItsWay && (await driver.url()) === `${AO3}${SLOW}`, { url: await driver.url(), asked: sites.seen.filter((asked) => asked.includes(SLOW)) });
    const slowShelves = await Promise.all([1, 2].map(async (page) => (await entryOf(`ao3/${listedId(page, 1, SLOW_LIST)}`)).status ?? null));
    check('what was hoarded before "Stop" stays hoarded, and nothing of the page called off is', JSON.stringify(slowShelves) === JSON.stringify(['to_read', null]), slowShelves);
  }

  // --- 8. the next page of such a list is answered with "asked too often": it stops there, and says so ---
  // (The script knows it by the number the browser tells it the page was answered with. Whether a browser tells that
  // to a script its manager keeps apart from the page, nothing but a real one can show.)
  await driver.goto(`${AO3}${HALTED}`);
  await driver.waitFor('the list that will be refused to be marked', async () => (await driver.js<number>(`return document.querySelectorAll('.fichoard-mark').length`)) >= listedOnEach, 20_000).catch(() => false);
  check('the panel on the list that will be refused can be reached with the keyboard', await intoPanel(2));
  await driver.keys(KEY.space);
  await settle();
  await driver.keys(KEY.space);
  await settle();
  await driver.keys(KEY.tab);
  await driver.keys(KEY.space);
  const refusedPage = `${AO3}${HALTED}?page=${HALTED_AT}`;
  const refusedCame = await driver.waitFor('the page the site refuses', async () => (await driver.url()) === refusedPage, 60_000).catch(() => false);
  await driver.waitFor('the panel on the page the site refused', () => driver.js<boolean>(`return !!document.querySelector('#fichoard-panel')`), 20_000).catch(() => {});
  // Longer than a page stays before the next is asked for: had it gone on, it would have asked again by now.
  await new Promise((done) => setTimeout(done, 7000));
  await shot('09-list-asked-too-often');
  const haltedAsked = sites.seen.filter((asked) => asked.startsWith(`archiveofourown.org ${HALTED}`)).map((asked) => asked.split(' ')[1]);
  check('a list whose next page the site answers with "asked too often" stops at that page', refusedCame && (await driver.url()) === refusedPage, { url: await driver.url(), asked: haltedAsked });
  check('the page the site refused is asked for once, and nothing after it', JSON.stringify(haltedAsked) === JSON.stringify([HALTED, `${HALTED}?page=2`, `${HALTED}?page=${HALTED_AT}`]), haltedAsked);
  // (Read from outside the page: the page itself still cannot look inside.)
  const said = await driver.closedText('#fichoard-panel', '.msg').catch((e) => `(not read: ${String((e as Error).message)})`);
  check('the panel says the site is being asked too often: under a manager too, the browser tells the script what the page was answered with', said === 'Stopped after 2 pages: 6 new fics. The site says it is being asked too often: open this page again in a few minutes to go on from it.', said);
  check('the page still cannot look inside the panel', await driver.js<boolean>(`return document.querySelector('#fichoard-panel')?.shadowRoot === null`));
  const haltedFics = [1, 2].flatMap((page) => Array.from({ length: listedOnEach }, (_, place) => listedId(page, place + 1, HALTED_LIST)));
  const haltedShelves = await Promise.all(haltedFics.map(async (id) => (await entryOf(`ao3/${id}`)).status ?? null));
  check('what was hoarded before the site refused stays hoarded', haltedShelves.every((shelf) => shelf === 'to_read'), haltedShelves);

  check('the sample pages were served at the sites\' own addresses', sites.seen.some((s) => s.startsWith('archiveofourown.org /tags/')), sites.seen);
} catch (e) {
  check('the run finished', false, (e as Error).stack ?? String(e));
  await shot('99-where-it-stopped').catch(() => {});
} finally {
  await driver.quit();
  sites.close();
  downloads.close();
  server.close();
  server.closeAllConnections();
}

console.log(failed ? `\n${failed} check(s) failed. Screenshots: ${OUT}` : `\nAll checks passed in ${browser}. Screenshots: ${OUT}`);
process.exit(failed ? 1 : 0);
