/**
 * The UI and UX check. Required for every UI change and every release
 * (docs/RELEASING.md).
 *
 * It starts a real server with an empty in-memory database, drives the web app
 * in a real browser the way a reader would, and on every screen runs the UX
 * audit (tests/ui/audit.ts) and saves a screenshot for a person to look at.
 * Screens are checked at phone size in light and dark, and at desktop size.
 *
 *   npm run test:ui
 *
 * Needs a Chromium with remote debugging on CDP_URL (default
 * http://127.0.0.1:9222), for example:
 *   chromium --headless=new --remote-debugging-port=9222
 * The browser must be able to reach this machine's 127.0.0.1.
 */
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import { createApp } from '../../apps/server/src/app.ts';
import type { SignupMode } from '../../apps/server/src/app.ts';
import { createInvite } from '../../apps/server/src/auth.ts';
import { openDb } from '../../apps/server/src/db.ts';
import { listen } from '../../apps/server/src/serve.ts';
import { loadWeb } from '../../apps/server/src/static.ts';
import { AUDIT } from './audit.ts';
import { Browser } from './cdp.ts';
import type { Page } from './cdp.ts';

const CDP_URL = process.env.CDP_URL ?? 'http://127.0.0.1:9222';
const OUT = fileURLToPath(new URL('./out/', import.meta.url));
rmSync(OUT, { recursive: true, force: true });
mkdirSync(OUT, { recursive: true });

// --- results -------------------------------------------------------------------

const results: { name: string; ok: boolean; detail?: string }[] = [];
function check(name: string, ok: boolean, detail?: unknown): void {
  const text = ok || detail === undefined ? undefined : typeof detail === 'string' ? detail : JSON.stringify(detail);
  results.push({ name, ok, detail: text });
  console.log(`${ok ? 'PASS' : 'FAIL'} ${name}${text ? `\n       ${text.slice(0, 1500)}` : ''}`);
}

let mode = 'phone-light';
/** Run the UX audit on the current screen and keep a screenshot of it. */
async function audit(page: Page, screen: string): Promise<void> {
  await page.settle();
  const issues = await page.eval<string[]>(AUDIT);
  // A phone browser widens its whole layout when one thing refuses to fit, which shrinks or
  // hides everything fixed to the screen. Measured against the screen we asked for, not the
  // one the page ended up with.
  const laidOut = await page.eval<number>('window.innerWidth');
  if (laidOut !== page.size.width) issues.push(`the page laid itself out ${laidOut}px wide on a ${page.size.width}px screen: something does not fit`);
  const nav = await page.eval<{ top: number; bottom: number } | null>(`(() => { const n = document.querySelector('nav.main'); if (!n) return null; const r = n.getBoundingClientRect(); return { top: r.top, bottom: r.bottom }; })()`);
  if (nav && (nav.top < 0 || nav.bottom > page.size.height + 1)) issues.push(`the navigation bar is off the screen (at ${Math.round(nav.top)}-${Math.round(nav.bottom)} of ${page.size.height})`);
  check(`UX audit [${mode}] ${screen}`, issues.length === 0, issues.join('\n       '));
  writeFileSync(`${OUT}${mode}--${screen.replace(/[^a-z0-9]+/gi, '-').toLowerCase()}.png`, await page.screenshot());
}

// --- a real server ---------------------------------------------------------------

const web = loadWeb(fileURLToPath(new URL('../../apps/web', import.meta.url)), fileURLToPath(new URL('../../assets', import.meta.url)));
async function startServer(signup: SignupMode) {
  const db = openDb(':memory:');
  const server = await listen(createApp({ db, signup, web, contact: 'the project page', admins: ['tester'] }), 0, '127.0.0.1');
  return { db, server, url: `http://127.0.0.1:${(server.address() as AddressInfo).port}` };
}

// Sample fic-site pages (invented content) for the content script to run on.
const FIXTURES = fileURLToPath(new URL('../../packages/core/test/fixtures/', import.meta.url));
const fixtureServer = await listen({
  handle: async (req) => {
    const name = new URL(req.url).pathname.slice(1);
    if (!/^[a-z0-9-]+\.html$/.test(name)) return new Response('not found', { status: 404 });
    return new Response(readFileSync(FIXTURES + name), { headers: { 'content-type': 'text/html; charset=utf-8' } });
  },
}, 0, '127.0.0.1');
const fixtureUrl = `http://127.0.0.1:${(fixtureServer.address() as AddressInfo).port}`;
const CONTENT = readFileSync(fileURLToPath(new URL('../../packages/content/dist/content.test.js', import.meta.url)), 'utf8');
/** The script the Android app's reader runs inside a fic site's page. */
const PAGE_READER = readFileSync(fileURLToPath(new URL('../../apps/android/app/src/main/assets/reader-page.js', import.meta.url)), 'utf8');

const main = await startServer('invite');
const closed = await startServer('closed');
const inviteCode = createInvite(main.db, 'ui test', new Date().toISOString());

// --- helpers that act through the page ---------------------------------------------

const api = (page: Page, method: string, path: string, body?: unknown) =>
  page.eval<any>(
    `fetch('/v1${path}', { method: ${JSON.stringify(method)}, headers: { 'content-type': 'application/json', authorization: 'Bearer ' + localStorage.getItem('fichoard.token') }, body: ${body === undefined ? 'undefined' : JSON.stringify(JSON.stringify(body))} }).then((r) => r.text()).then((t) => (t ? JSON.parse(t) : null))`,
  );
const titles = (page: Page) => page.eval<string[]>(`[...document.querySelectorAll('article h3')].map((e) => e.textContent)`);
const daysAgo = (n: number) => new Date(Date.now() - n * 86_400_000).toISOString().slice(0, 10);
// Real catalogues hold names like these; a layout that only works with short ones is broken.
const LONG_FANDOM = 'A Very Long Fandom Name (Animated Series 2005) - All Media Types & Related Fandoms';
const LONG_TAG = 'Alternate_Universe_Canon_Divergence_After_The_Finale_But_Everyone_Lives_And_Nobody_Dies';
const work = (id: number, title: string, fandom: string, complete: boolean, updatedAt: string, words: number, chapters = 4) => ({
  site: 'ao3', siteWorkId: String(id), title, authors: [{ name: 'someone' }], fandoms: [fandom], relationships: ['Ada Example/Bea Sample'], tags: ['Slow Burn', 'Found Family'],
  words, chaptersPosted: chapters, chaptersPlanned: complete ? chapters : null, complete, updatedAt,
});

// --- the flow ------------------------------------------------------------------------

const browser = await Browser.connect(CDP_URL);
const page = await browser.newPage();
const closedPage = await browser.newPage();
const PHONE = [390, 844, true] as const;
const DESKTOP = [1280, 800, false] as const;
await page.viewport(...PHONE);
await closedPage.viewport(...PHONE);

try {
  // Sign-in screen on a server that takes no new accounts.
  await closedPage.goto(closed.url);
  const closedText = await closedPage.text();
  check('closed server: sign-in shows without a create-account link', closedText.includes('Sign in') && !closedText.includes('New here'), closedText);
  await audit(closedPage, 'sign-in (closed server)');

  // Privacy is readable before signing in, and leads back.
  await page.goto(main.url);
  check('sign-in screen shows', (await page.text()).includes('Keep track of the fics'));
  await audit(page, 'sign-in');
  await page.click('Privacy', 'a');
  check('privacy can be read before signing in', (await page.text()).includes('What is never kept') && (await page.path()) === '/privacy');
  await page.click('Back to sign in');
  check('and it leads back to sign-in', (await page.text()).includes('Keep track of the fics'));

  // Sign-up by invite, including a refused code.
  await page.click('New here?');
  check('an invite-only server asks for a code', await page.eval(`Boolean(document.querySelector('input[name=invite]'))`));
  await page.type('input[name=username]', 'tester');
  await page.type('input[name=password]', 'correct horse battery');
  await page.type('input[name=invite]', 'hoard-wrong');
  await page.click('Create account');
  let text = await page.text();
  check('a wrong invite code is refused in plain words, and what was typed is kept', text.includes('not valid') && (await page.eval(`document.querySelector('input[name=username]').value`)) === 'tester', text);
  await audit(page, 'sign-up refused');
  await page.type('input[name=invite]', inviteCode);
  await page.click('Create account');
  await page.waitFor(`document.querySelector('nav.main')`, 'the app after sign-up');

  // A new reader lands on a screen that says what to do first.
  text = await page.text();
  check('a new reader is told how to start', text.includes('Your hoard is empty') && text.includes('Hoard your first fic'), text);
  check('the four destinations and Add are always visible', ['Home', 'Discover', 'Hoard', 'Account', 'Hoard a fic'].every((s) => text.includes(s)), text);
  await audit(page, 'home (empty)');

  // Add a fic by link, from the dialog.
  await page.click('Hoard your first fic');
  check('adding opens a dialog with a labelled link field', await page.eval(`Boolean(document.querySelector('dialog[open] label[for=add-link]'))`));
  await audit(page, 'add dialog');
  await page.type('#add-link', 'https://example.org/not-a-fic');
  await page.clickSelector('dialog button.primary');
  check('a link that is not a fic is refused inside the dialog', (await page.eval<string>(`document.querySelector('dialog [role=alert]').textContent`)).includes('not a work on a supported site'));
  const URL_1 = 'https://archiveofourown.org/works/700001';
  await page.type('#add-link', `${URL_1}/chapters/123`);
  await page.clickSelector('dialog button.primary');
  text = await page.text();
  check('adding confirms where the fic went', text.includes('Hoarded: To read') && !(await page.eval(`Boolean(document.querySelector('dialog[open]'))`)), text);
  await page.click('Hoard', 'a');
  text = await page.text();
  check('the fic is in the library under its canonical link', (await page.path()) === '/hoard' && text.includes(URL_1) && text.includes('details will appear once'), text);
  await audit(page, 'library (fic with no details yet)');

  // What the extension does: report progress together with what the page shows.
  const first = work(700001, 'An Invented Title', 'Example Fandom', false, daysAgo(3), 12_000, 5);
  const reported = await api(page, 'POST', '/progress', { work: { url: URL_1 }, chapter: 1, client: 'extension', meta: first });
  check('progress report is accepted', reported.moved === true && reported.status === 'reading', reported);
  await page.goto(main.url);
  text = await page.text();
  check('Home offers the fic under "Continue reading" with position and last update',
    text.includes('Continue reading') && ['An Invented Title', 'Chapter 1 of 5 · 4 chapters to read', 'In progress · updated 3 days ago'].every((s) => text.includes(s)), text);
  check('the prominent action opens the fic where the reader left off', (await page.eval<string>(`(() => { const a = document.querySelector('article a.button.primary'); return a.textContent + ' -> ' + a.getAttribute('href'); })()`)) === 'Continue at chapter 2 -> https://archiveofourown.org/works/700001/navigate');
  await page.click('Mark chapter 2 read');
  check('one button marks the next chapter read', (await page.text()).includes('Chapter 2 of 5 · 3 chapters to read'), await page.text());
  await audit(page, 'home (continue reading)');

  // A new chapter is posted: Home leads with it, and the navigation shows a count.
  await api(page, 'POST', '/observations', { works: [{ ...first, chaptersPosted: 6, words: 14_500, updatedAt: daysAgo(0) }] });
  await page.goto(main.url);
  text = await page.text();
  check('Home leads with what is new, with the size of the update', text.indexOf('New since you last looked') < text.indexOf('1 new chapter · 2,500 words') && text.indexOf('1 new chapter') < text.indexOf('Continue reading'), text);
  check('the Home tab shows how many fics have news', (await page.eval<string>(`document.querySelector('nav.main .dot')?.textContent ?? ''`)) === '1');
  await audit(page, 'home (something new)');
  await page.click('Dismiss');
  text = await page.text();
  check('dismissing clears the news but keeps the fic under "Continue reading"', text.includes('Nothing new') && text.includes('An Invented Title') && !(await page.eval(`Boolean(document.querySelector('nav.main .dot'))`)), text);

  // Moving a fic to another shelf, from its card.
  await page.clickSelector('article summary');
  await page.choose('Shelf', 'waiting');
  check('moving shelf is confirmed and saved', (await page.text()).includes('Moved to Waiting') && (await api(page, 'GET', '/library/ao3/700001')).status === 'waiting', await page.text());

  // A link shared from a phone's share sheet.
  await page.goto(`${main.url}/share?text=${encodeURIComponent('Look at this https://www.fanfiction.net/s/555/3/Some-Fic')}`);
  text = await page.text();
  check('a shared link is added, confirmed, and shown in the hoard', text.includes('fanfiction.net/s/555/1/') && text.includes('Hoarded: To read') && (await page.path()) === '/hoard', [await page.path(), text]);

  // Library: shelves, last update at a glance, search, filters, sorting.
  for (const w of [work(900001, 'Alpha Fic', 'Fandom One', false, daysAgo(2200), 9000), work(900002, 'Beta Tale', 'Fandom Two', true, '2024-05-06', 3000), work(900003, 'Gamma Saga', 'Fandom One', false, daysAgo(3), 50_000)]) {
    await api(page, 'PUT', '/library', { work: { site: 'ao3', siteWorkId: w.siteWorkId }, status: 'to_read', meta: w });
  }
  await page.goto(`${main.url}/hoard`);
  await page.click('All', 'button.chip');
  check('"All" shows every shelf together', (await titles(page)).length === 5, await titles(page));
  await page.type('input[type=search]', 'invented');
  check('search reaches fics on any shelf', (await titles(page)).join() === 'An Invented Title', await titles(page));
  await page.click('Clear search and filters');
  await page.click('To read', 'button.chip');
  text = await page.text();
  check('an unfinished fic shows when it last updated', text.includes('In progress · updated 3 days ago'), text);
  check('a long-silent unfinished fic is flagged', text.includes('updated 6 years ago') && text.includes('may be abandoned'), text);
  check('a finished fic says Complete with its date', text.includes('Complete · finished') && text.includes('2024'), text);
  check('an unread fic says so, with its length', text.includes('Not started · 4 chapters so far · 9,000 words'), text);
  await audit(page, 'hoard');
  const named = async () => (await titles(page)).filter((t) => ['Alpha Fic', 'Beta Tale', 'Gamma Saga'].includes(t));
  await page.clickSelector('details.filters summary');
  await page.choose('Sort by', 'title');
  check('sort by title', (await named()).join() === 'Alpha Fic,Beta Tale,Gamma Saga', await titles(page));
  await page.choose('Sort by', 'updated');
  check('sort by newest update', (await named()).join() === 'Gamma Saga,Beta Tale,Alpha Fic', await titles(page));
  await page.choose('Sort by', 'stale');
  check('sort by oldest update', (await titles(page))[0] === 'Alpha Fic', await titles(page));
  await page.choose('Completion', 'complete');
  text = await page.text();
  check('filter: complete only, with a count and the number of filters on', (await titles(page)).join() === 'Beta Tale' && text.includes('Showing 1 of 4 fics') && text.includes('Filter and sort (1 on)'), text);
  await page.choose('Completion', 'wip');
  await page.choose('Fandom', 'Fandom One');
  check('filter: in progress in one fandom', (await titles(page)).sort().join() === 'Alpha Fic,Gamma Saga', await titles(page));
  await page.type('input[type=search]', 'gamma');
  check('search narrows the list and keeps the cursor in the box', (await titles(page)).join() === 'Gamma Saga' && (await page.eval(`document.activeElement?.type`)) === 'search', await titles(page));
  await audit(page, 'library (filters open)');
  await page.type('input[type=search]', 'zzzz');
  check('no matches says so', (await page.text()).includes('No fics match your search and filters'));
  await audit(page, 'library (no matches)');
  await page.click('Clear search and filters');
  check('one button clears search and filters', (await titles(page)).length === 4 && !(await page.text()).includes('Showing'), await titles(page));
  await page.click('Dropped', 'button.chip');
  check('an empty shelf says so and offers to add', (await page.text()).includes('Nothing on the Dropped shelf'));
  await page.click('To read', 'button.chip');
  await page.goto(`${main.url}/library`);
  check('the old address of the hoard still leads to it', (await page.path()) === '/hoard');
  check('shelf and sort order are remembered', (await page.eval(`document.querySelector('#filter-sort').value`)) === 'stale' && (await page.eval<string>(`document.querySelector('.chip[aria-pressed=true]').textContent`)).startsWith('To read'));

  // --- Discover: suggestions with reasons, steering them, browsing the catalogue -----------
  await api(page, 'POST', '/observations', { works: [
    work(910001, 'Delta Echo', 'Fandom One', true, '2025-11-02', 15_000),
    { ...work(910002, 'Epsilon Drift', 'Fandom One', false, daysAgo(10), 42_000), summary: 'An invented summary of two paragraphs.\n\nThis is the second.' },
    { ...work(910003, 'Zeta Unrelated', LONG_FANDOM, true, '2023-01-01', 2000), authors: [{ name: 'nobody else' }], relationships: [], tags: [LONG_TAG, 'Crack'] },
    work(910004, 'Eta: A Fic With A Rather Long Title That Goes On And On, Or: How I Learned To Stop Worrying', LONG_FANDOM, false, daysAgo(40), 7000),
  ] });
  await page.click('Discover', 'a');
  await page.waitFor(`document.querySelector('p.why')`, 'suggestions on the Discover screen');
  text = await page.text();
  check('Discover opens on suggestions that share something with the shelves, and says why', (await page.path()) === '/discover' && text.includes('For you') && text.includes('Delta Echo') && text.includes('Shares the pairing Ada Example/Bea Sample'), text);
  check('a fic with nothing in common is not suggested', !text.includes('Zeta Unrelated'), text);
  await audit(page, 'discover');
  const before = await titles(page);
  await page.click('Not interested');
  await page.waitFor(`document.querySelector('.toast')`, 'a confirmation');
  check('"Not interested" removes that suggestion where it stood, and confirms', !(await titles(page)).includes(before[0]!) && (await titles(page)).length === before.length - 1 && (await page.text()).includes('will not be shown this one again'), [before, await titles(page)]);
  const second = (await titles(page))[0]!;
  await page.click('More like this');
  await page.waitFor(`document.querySelector('details.steering summary').textContent.includes('2 said')`, 'the count of what the reader has said');
  check('"More like this" shows as chosen on its card, and the list waits to be refreshed', (await page.eval<string>(`document.querySelector('article .steer button').getAttribute('aria-pressed')`)) === 'true' && (await titles(page))[0] === second && (await page.eval<boolean>(`Boolean(document.querySelector('button.refresh'))`)), await page.text());
  await page.clickSelector('details.steering summary');
  text = await page.text();
  check('"More like this" is recorded where the reader can see and clear it', text.includes('What steers your suggestions') && text.includes(second) && text.includes('More like this') && text.includes('Not interested'), text);
  await page.clickSelector('details.steering summary');

  // A card is short until asked: "More about this fic" opens everything known about it.
  await page.clickSelector('article.found details.about summary');
  text = await page.eval<string>(`document.querySelector('article.found').innerText`);
  check('a suggestion opens to show everything known about the fic before adding it', text.includes('Fandom: ') && text.includes('Pairing: Ada Example/Bea Sample') && text.includes('Tags: Slow Burn · Found Family') && text.includes('Chapters: 4') && text.includes('Open the fic on Archive of Our Own') && text.includes('Hoard it'), text);
  check('the author\'s summary is shown in the opened card, with its paragraphs', text.includes('An invented summary of two paragraphs.\n') && text.includes('This is the second.') && (await page.eval<string>(`getComputedStyle(document.querySelector('article.found p.summary')).whiteSpace`)) === 'pre-line', text);
  await audit(page, 'discover (card open)');
  await page.clickSelector('article.found details.about summary');
  check('a closed card shows the start of the summary, in two lines at most, and an opened one says when there is none', (await page.eval<string>(`document.querySelector('article.found p.teaser').textContent`)).startsWith('An invented summary') && (await page.eval<number>(`document.querySelector('article.found p.teaser').getBoundingClientRect().height`)) < 50 && (await page.eval<string>(`(() => { const d = document.querySelectorAll('article.found details.about')[1]; d.open = true; const t = d.innerText; d.open = false; return t; })()`)).includes('No summary seen yet'));

  // Browse: the other half of Discover. Its filters change the list and nothing else.
  await page.front();
  await page.click('Browse', 'a');
  await page.waitFor(`document.querySelectorAll('article.found').length >= 4`, 'the catalogue on the Browse tab');
  check('Browse has its own address, and Discover stays lit in the navigation', (await page.path()) === '/discover/browse' && (await page.eval<string>(`document.querySelector('nav.main a[aria-current=page]').textContent`)).includes('Discover') && (await page.eval<string>(`document.querySelector('nav.tabs a[aria-current=page]').textContent`)) === 'Browse');
  check('Browse leaves out what is already in the hoard', !(await titles(page)).includes('An Invented Title') && (await titles(page)).includes('Zeta Unrelated'), await titles(page));
  await page.eval(`document.querySelector('input.search').dataset.same = 'yes'`);
  await page.type('input[aria-label="Search the catalogue"]', 'invented title');
  await page.waitFor(`document.body.innerText.includes('already hoarded')`, 'the note about a match that is already hoarded');
  text = await page.text();
  check('searching for a fic already hoarded says so and points to the hoard', text.includes('Nothing unhoarded matches') && text.includes('1 match already hoarded: see your hoard'), text);
  await page.type('input[aria-label="Search the catalogue"]', 'zeta');
  await page.waitFor(`document.querySelectorAll('article').length === 1 && document.querySelector('article h3').textContent === 'Zeta Unrelated'`, 'results to follow the search box');
  text = await page.text();
  check('typing in the search box refills the list, and the sites\' own search is offered too', /(^|\n)1 unhoarded fic(\n|$)/.test(text) && text.includes('Not here? Search for it on Archive of Our Own or FanFiction.Net'), text);
  check('the search box is not redrawn and keeps the focus', await page.eval<boolean>(`document.activeElement === document.querySelector('input.search') && document.activeElement.dataset.same === 'yes'`));
  await page.clickSelector('article.found .head button.primary');
  await page.waitFor(`document.querySelector('.on-shelf')`, 'the shelf mark after adding');
  check('adding from Discover marks the card with its shelf and confirms', (await page.eval<string>(`document.querySelector('.on-shelf').textContent`)) === 'Hoarded: To read' && (await page.text()).includes('Hoarded: To read') && (await api(page, 'GET', '/library/ao3/910003')).status === 'to_read', await page.text());
  check('a very long fandom name and tag do not widen the page', (await page.eval<number>('window.innerWidth')) === 390 && (await page.text()).includes(LONG_TAG));
  await audit(page, 'discover (browse, search)');

  // Enough fics for several pages. Lists keep loading as the reader scrolls unless they say otherwise.
  await api(page, 'POST', '/observations', { works: Array.from({ length: 45 }, (_, i) => work(920000 + i, `Filler ${String(i + 1).padStart(2, '0')}`, 'Fandom One', i % 2 === 0, daysAgo(i + 1), 1000 * (i + 1))) });
  // The same fandom and pairing as another site writes them.
  await api(page, 'POST', '/observations', { works: [{ ...work(930001, 'Cross Site', 'The Fandom One (TV)', true, daysAgo(3), 9000), site: 'ffn', relationships: ['Bea S./Ada E.'] }] });
  await page.goto(`${main.url}/discover/browse`);
  await page.front();
  await page.waitFor(`document.querySelectorAll('article').length === 20 && document.querySelectorAll('select[aria-label=Fandom] option').length > 1`, 'the catalogue and its fandoms');
  check('a fandom is one choice in the filter, however many names the sites have for it', (await page.eval<string[]>(`[...document.querySelectorAll('select[aria-label=Fandom] option')].map((o) => o.textContent).filter((t) => /Fandom One/.test(t))`)).map((t) => t.replace(/\d+/, 'N')).join() === 'Fandom One (N)', await page.eval(`[...document.querySelectorAll('select[aria-label=Fandom] option')].map((o) => o.textContent)`));
  await page.type('input[aria-label="Search the catalogue"]', 'pairing:bea/ada site:ffn');
  await page.waitFor(`document.querySelectorAll('article').length === 1 && document.querySelector('article h3').textContent === 'Cross Site'`, 'the fic on the other site, found by its pairing written the other way round');
  check('a pairing is found in either order and either spelling, and a word can be aimed at one site', (await page.text()).includes('1 unhoarded fic'), await page.text());
  await page.clickSelector('details.tips summary');
  check('search tips are one tap away, under the search box', (await page.eval<string>(`document.querySelector('details.tips').innerText`)).includes('pairing:hermione/draco') && (await page.eval<boolean>(`document.querySelector('details.tips').open`)));
  await audit(page, 'discover (browse, search tips)');
  await page.clickSelector('details.tips summary');
  await page.eval(`document.querySelector('input.search').dataset.same = 'yes'`);
  const scrollY = () => page.eval<number>('Math.round(window.scrollY)');
  const steady = `!document.querySelector('.found-list').hasAttribute('aria-busy')`;
  await page.eval(`(() => { const s = document.querySelector('input.search'); s.value = ''; s.dispatchEvent(new Event('input', { bubbles: true })); })()`);
  await page.waitFor(`document.querySelectorAll('article').length === 20`, 'the first page of the whole catalogue');
  text = await page.text();
  check('a long list comes a page at a time, says how many there are, and keeps loading by itself: there is nothing to switch', /(^|\n)4\d unhoarded fics(\n|$)/.test(text) && text.includes('Loading more') && !text.includes('Show more') && !text.includes('Not here?') && !(await page.eval<boolean>(`Boolean(document.querySelector('.list-head input'))`)), text);
  await page.eval(`window.scrollTo(0, 400)`);
  const firstBefore = (await titles(page))[0];
  await page.eval(`(() => { const s = document.querySelector('select[aria-label="Sort order"]'); s.value = 'longest'; s.dispatchEvent(new Event('change', { bubbles: true })); })()`);
  await page.waitFor(`${steady} && document.querySelector('article h3').textContent !== ${JSON.stringify(firstBefore)}`, 'the list in its new order');
  check('changing the sort order refills the list in place: same address, same scroll position, same controls', (await page.path()) === '/discover/browse' && (await scrollY()) >= 350 && (await page.eval<string>(`document.querySelector('input.search').dataset.same`)) === 'yes', [await page.path(), await scrollY()]);
  await page.clickSelector('form.browse input[type=checkbox]');
  await page.waitFor(`${steady} && [...document.querySelectorAll('article .state')].every((e) => e.textContent.startsWith('Complete'))`, 'only complete fics');
  check('"Complete only" narrows the list where the reader is', (await page.path()) === '/discover/browse' && (await scrollY()) >= 350 && (await titles(page)).length === 20, [await scrollY(), (await titles(page)).length]);
  await page.clickSelector('form.browse input[type=checkbox]');
  await page.waitFor(`${steady} && [...document.querySelectorAll('article .state')].some((e) => e.textContent.startsWith('In progress'))`, 'every fic again');

  await page.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  const atEnd = await scrollY();
  await page.waitFor(`document.querySelectorAll('article').length === 40`, 'the second page, loaded by scrolling near the end');
  check('the next page is added below without moving the reader', (await scrollY()) >= atEnd - 4, [atEnd, await scrollY()]);
  await page.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  await page.waitFor(`document.querySelectorAll('article').length > 40 && document.body.innerText.includes('That is all of them')`, 'the rest of the list, on scrolling again');
  check('scrolling on loads the rest, and the list says when there is no more', (await titles(page)).length === Number(/(\d+) unhoarded fics/.exec(await page.text())?.[1]), await page.text());
  await audit(page, 'discover (browse, long list)');

  await page.goto(`${main.url}/discover`);
  await page.front();
  await page.waitFor(`document.querySelectorAll('article').length === 20`, 'the first page of suggestions');
  check('suggestions come a page at a time too', /(^|\n)4\d suggestions(\n|$)/.test(await page.text()) && (await page.text()).includes('Loading more'), await page.text());
  await page.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  await page.waitFor(`document.querySelectorAll('article').length === 40`, 'more suggestions on scrolling');
  check('suggestions load as the reader scrolls', (await titles(page)).length === 40);
  await audit(page, 'discover (long list)');

  await page.eval(`window.scrollTo(0, 0)`);
  await page.clickSelector('details.steering summary');
  await page.type('#never-tags', 'Found Family');
  await page.click('Save');
  await page.waitFor(`document.body.innerText.includes('Nothing to suggest yet')`, 'suggestions to disappear once their tag is excluded');
  check('a tag on the never-suggest list removes every suggestion carrying it', (await api(page, 'GET', '/exclusions')).tags.join() === 'Found Family');
  await api(page, 'PUT', '/exclusions', { tags: [] });
  // The awkwardly named fics stay in the library, so every later screen is checked with them.
  await api(page, 'PUT', '/library', { work: { site: 'ao3', siteWorkId: '910004' }, status: 'to_read' });

  // Steering from a fic already in the library.
  await page.click('Hoard', 'a');
  await page.click('To read', 'button.chip');
  await page.clickSelector('article summary');
  await page.choose('Suggestions', 'less');
  await page.waitFor(`document.querySelector('fieldset.aspects')`, 'the choice of which part');
  await page.clickSelector('fieldset.aspects input');
  await page.settle();
  const steered = (await api(page, 'GET', '/library')).entries.find((e: { signal: string | null }) => e.signal);
  check('a library fic can be marked "less like this", narrowed to one part', steered?.signal === 'less' && steered?.aspects.join() === 'pairing' && (await page.eval(`document.querySelector('article details').open`)), steered);
  await audit(page, 'card (suggestions control)');
  await page.choose('Suggestions', '');
  await page.clickSelector('article summary');

  // Private rating and note, inside "More".
  await page.clickSelector('article summary');
  await audit(page, 'card (more open)');
  await page.clickSelector('article .stars button:nth-child(4)');
  check('"More" stays open after an action', await page.eval(`document.querySelector('article details').open`));
  await page.type('article textarea', 'a note of my own');
  await page.click('Save note');
  const rated = (await api(page, 'GET', '/library')).entries.find((e: { rating: number | null }) => e.rating);
  check('rating and note are saved, with a confirmation', rated?.rating === 4 && rated?.note === 'a note of my own' && (await page.text()).includes('Note saved'), rated);

  // A fic just finished: Home asks whether to suggest more like it; the answer shows on its card.
  await api(page, 'PATCH', '/library/ao3/900002', { status: 'finished' });
  await page.goto(main.url);
  text = await page.text();
  check('Home asks about a fic just finished', text.includes('Just finished: want more like it?') && text.includes('Beta Tale'), text);
  await audit(page, 'home (just finished)');
  await page.click('More like this');
  await page.waitFor(`document.querySelector('.toast')`, 'a confirmation');
  check('answering records it and stops asking', (await api(page, 'GET', '/library/ao3/900002')).signal === 'more' && !(await page.text()).includes('Just finished'), await page.text());
  await page.click('Hoard', 'a');
  await page.click('Finished', 'button.chip');
  check('a finished fic shows the answer on its card, and it can be changed there', (await page.eval<string>(`[...document.querySelectorAll('article .steer button[aria-pressed]')].map((b) => b.textContent + '=' + b.getAttribute('aria-pressed')).join()`)) === 'More like this=true,Less like this=false');
  await audit(page, 'library (finished shelf)');
  await page.click('To read', 'button.chip');

  // The browser's own Back button moves between screens.
  await page.click('Account', 'a');
  check('Account opens at its own address', (await page.path()) === '/account' && (await page.text()).includes('Signed in as tester'));
  await page.eval(`history.back()`);
  await page.waitFor(`location.pathname === '/hoard' && document.querySelector('.chips')`, 'the hoard after going back');
  check("the browser's Back button returns to the previous screen", true);

  // Account: tokens, data, privacy.
  await page.click('Account', 'a');
  await page.type('#token-name', 'Test bridge');
  await page.click('Create token');
  text = await page.text();
  check('a device token is created and shown', text.includes('fh_') && text.includes('Test bridge'), text);
  // Inviting someone: the link opens a second browser straight on sign-up with the code filled in.
  await page.type('#invite-note', 'a friend');
  await page.click('Create invite');
  const inviteUrl = await page.eval<string>(`[...document.querySelectorAll('.token')].map((e) => e.textContent).find((t) => t.includes('?invite=')) ?? ''`);
  check('an invite link is created and listed as not used yet', inviteUrl.startsWith(main.url) && (await page.text()).includes('a friend') && (await page.text()).includes('Not used yet'), await page.text());
  await audit(page, 'account');
  // Same server under another name = another origin, so this tab is not signed in.
  await closedPage.goto(inviteUrl.replace('127.0.0.1', 'localhost'));
  text = await closedPage.text();
  check('an invite link opens on "Create account" with the code filled in', text.includes('You have been invited') && (await closedPage.eval<string>(`document.querySelector('input[name=invite]')?.value ?? ''`)).startsWith('hoard-'), text);
  await audit(closedPage, 'sign-up from an invite link');
  // --- Running the server: a second person joins with that invite, and is managed ----------
  const joined = await closedPage.eval<number>(`fetch('/v1/accounts', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ username: 'friend', password: 'correct horse battery', invite: new URLSearchParams(location.search).get('invite') }) }).then((r) => r.status)`);
  const signIn = () => closedPage.eval<number>(`fetch('/v1/sessions', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ username: 'friend', password: 'correct horse battery' }) }).then((r) => r.status)`);
  await page.goto(`${main.url}/account`);
  await page.click('People on this server', 'a');
  await page.waitFor(`document.body.innerText.includes('invited by tester')`, 'the list of people');
  text = await page.text();
  check('People lists accounts with who invited them, and nothing about their reading', joined === 201 && (await page.path()) === '/people' && text.includes('friend') && text.includes('invited by tester') && text.includes('never anyone\'s hoard'), text);
  await audit(page, 'people');
  const manage = async (label: string) => {
    await page.clickSelector('main details summary');
    await page.click(label);
    await page.waitFor(`document.querySelector('.toast')`, 'a confirmation');
  };
  await manage('Suspend');
  check('suspending asks first, says what it does, and locks the account out', page.dialogs.at(-1)!.includes('Nothing of theirs is deleted') && (await page.text()).includes('Suspended') && (await signIn()) === 403, [page.dialogs.at(-1), await page.text()]);
  await page.clickSelector('main details summary');
  await audit(page, 'people (manage open)');
  await page.clickSelector('main details summary');
  await manage('Lift suspension');
  check('lifting the suspension lets them back in', (await signIn()) === 201);
  await manage('Delete account');
  await page.waitFor(`!document.body.innerText.includes('invited by tester')`, 'the deleted account to leave the list');
  check('deleting asks first, says what is erased, and removes the account', page.dialogs.at(-1)!.includes('cannot be undone') && (await page.text()).includes('friend has been deleted') && (await signIn()) === 401, [page.dialogs.at(-1), await page.text()]);

  await page.goto(`${main.url}/account`);
  await page.click('What is kept about me', 'a');
  text = await page.text();
  check('the privacy screen shows what is kept, what the server\'s operators can see, and who to contact', (await page.path()) === '/privacy' && text.includes('What is never kept') && text.includes('It does not show your hoard') && text.includes('the project page'), text);
  await audit(page, 'privacy');

  // The same screens in dark mode and at desktop size.
  const revisit = async (label: string, size: readonly [number, number, boolean], scheme: 'light' | 'dark') => {
    mode = label;
    for (const p of [page, closedPage]) {
      await p.viewport(...size);
      await p.colourScheme(scheme);
    }
    await closedPage.goto(closed.url);
    await audit(closedPage, 'sign-in (closed server)');
    await page.goto(main.url);
    await audit(page, 'home');
    await page.click('Discover', 'a');
    await page.waitFor(`document.querySelector('article.found')`, 'the For you tab');
    await audit(page, 'discover');
    await page.goto(`${main.url}/discover/browse`);
    await page.waitFor(`document.querySelector('article.found')`, 'the Browse tab, opened by its address');
    await audit(page, 'discover (browse)');
    await page.goto(main.url);
    await page.clickSelector('header .add');
    await audit(page, 'add dialog');
    await page.click('Cancel');
    await page.click('Hoard', 'a');
    await page.click('All', 'button.chip');
    await audit(page, 'hoard');
    await page.clickSelector('article summary');
    await audit(page, 'card (more open)');
    await page.clickSelector('article summary');
    await page.click('Account', 'a');
    await audit(page, 'account');
    await page.goto(`${main.url}/people`);
    await page.waitFor(`document.querySelector('main section.card')`, 'the People screen');
    await audit(page, 'people');
    await page.goto(`${main.url}/privacy`);
    await audit(page, 'privacy');
  };
  await revisit('phone-dark', PHONE, 'dark');
  await revisit('desktop-light', DESKTOP, 'light');
  await revisit('desktop-dark', DESKTOP, 'dark');
  mode = 'phone-light';
  await page.viewport(...PHONE);
  await page.colourScheme('light');

  // --- The content script, on sample fic-site pages ---------------------------------
  // The connection code comes from the Account screen, as a reader would get it.
  await page.goto(`${main.url}/account`);
  await page.click('Create connection code');
  const code = await page.eval<string>(`[...document.querySelectorAll('.token')].map((e) => e.textContent).find((t) => t.startsWith('fichoard1.')) ?? ''`);
  check('the Account screen explains the browser script and gives a connection code', code.length > 40 && (await page.text()).includes('Install the Fic Hoard script'), await page.text());
  await audit(page, 'account (connect a browser)');
  const deviceToken = JSON.parse(Buffer.from(code.slice('fichoard1.'.length), 'base64url').toString()).t as string;
  const site = await browser.newPage();
  await site.viewport(...DESKTOP);
  /** Run the script on the current page as if the page were at `pretend`. */
  const inject = async (pretend: string, connected: boolean) => {
    await site.front();
    await site.eval(CONTENT);
    await site.eval(`(() => {
      window.__cfg = ${connected ? JSON.stringify({ server: main.url, token: deviceToken }) : 'null'};
      return FicHoardContent.start({
        getConfig: async () => window.__cfg,
        setConfig: async (c) => { window.__cfg = c; },
        pageUrl: () => ${JSON.stringify(pretend)},
        request: async (method, url, token, body) => {
          const r = await fetch(url, { method, headers: { ...(body === undefined ? {} : { 'content-type': 'application/json' }), ...(token ? { authorization: 'Bearer ' + token } : {}) }, body: body === undefined ? undefined : JSON.stringify(body) });
          const t = await r.text();
          return { status: r.status, body: t ? JSON.parse(t) : null };
        },
      }, document, { dwellMs: 300 });
    })()`);
    await site.settle();
  };
  const panel = (expr: string) => site.eval<any>(`(() => { const root = document.querySelector('#fichoard-panel')?.shadowRoot; if (!root) return null; ${expr} })()`);
  const panelText = () => panel(`return root.querySelector('.box').innerText;`) as Promise<string>;
  const panelClick = async (label: string) => {
    const ok = await panel(`const b = [...root.querySelectorAll('button')].find((b) => b.textContent === ${JSON.stringify(label)}); if (!b) return false; b.click(); return true;`);
    if (!ok) throw new Error(`no "${label}" button in the Fic Hoard panel`);
    await site.settle();
  };

  // A fic page, in a browser that is not connected yet.
  await site.goto(`${fixtureUrl}/ao3-work.html`);
  // Make the chapter long, whatever fonts this browser has, so its end starts off below the screen.
  await site.eval(`document.querySelector('#chapters .userstuff').style.minHeight = '2400px'`);
  await inject('https://archiveofourown.org/works/1234567/chapters/333', false);
  check('on a fic page, an unconnected browser is invited to connect', (await panelText()).includes('Track your reading here'), await panelText());
  await panelClick('Connect');
  await site.insertText('not a code');
  await panelClick('Connect');
  check('a wrong connection code is explained', (await panelText()).includes('not a connection code'), await panelText());
  await panelClick('Try again');
  await site.insertText(code);
  await panelClick('Connect');
  check('the real code connects, and the fic is offered for tracking', (await panelText()).includes('not in your hoard'), await panelText());
  writeFileSync(`${OUT}content--fic-not-tracked.png`, await site.screenshot());
  await panelClick('Hoard it');
  await new Promise((r) => setTimeout(r, 900));
  check('a chapter is not marked read before its end has been on screen', (await api(page, 'GET', '/library/ao3/1234567')).lastChapter === 2 && (await panelText()).includes('chapter 2 of 3'), await panelText());
  await site.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  await site.waitFor(`document.querySelector('#fichoard-panel').shadowRoot.querySelector('.box').innerText.includes('marked read')`, 'the chapter to be marked read once its end has been on screen');
  let tracked = await api(page, 'GET', '/library/ao3/1234567');
  check('tracking starts at this chapter, and reaching its end marks it read', tracked.status === 'reading' && tracked.lastChapter === 3 && tracked.work.title === 'An Invented Title', tracked);
  writeFileSync(`${OUT}content--chapter-marked.png`, await site.screenshot());
  await panelClick('Undo');
  tracked = await api(page, 'GET', '/library/ao3/1234567');
  check('"Undo" takes the mark back', tracked.lastChapter === 2 && (await panelText()).includes('Undone'), [tracked.lastChapter, await panelText()]);

  // A listing page, already connected.
  await site.goto(`${fixtureUrl}/ao3-listing.html`);
  await inject('https://archiveofourown.org/tags/Example/works', true);
  const marks = () => site.eval<string[]>(`[...document.querySelectorAll('.fichoard-mark')].map((e) => e.tagName + ':' + e.textContent)`);
  check('a listing shows an add button on each fic not in the hoard', (await marks()).join() === 'BUTTON:+ Hoard,BUTTON:+ Hoard' && (await panelText()).includes('0 of the 2 fics'), await marks());
  await site.clickSelector('button.fichoard-mark');
  check('adding from a listing turns the button into the shelf name', (await marks()).join() === 'SPAN:To read,BUTTON:+ Hoard' && (await panelText()).includes('1 of the 2 fics'), await marks());
  const added = await api(page, 'GET', '/library/ao3/111');
  check('the fic arrives with its details from the listing', added.status === 'to_read' && added.work.title === 'First Listed' && added.work.chaptersPosted === 20, added);
  const seen = await api(page, 'PUT', '/library', { work: { site: 'ao3', siteWorkId: '222' } });
  check('listings teach the catalogue about fics nobody has added', seen.work.title === 'Second Listed' && seen.work.complete === true, seen.work);
  await api(page, 'DELETE', '/library/ao3/222');
  writeFileSync(`${OUT}content--listing.png`, await site.screenshot());
  // The same on FanFiction.Net pages: a fic opened at chapter 4 of 12, then a listing.
  await site.goto(`${fixtureUrl}/ffn-work.html`);
  await site.eval(`document.querySelector('#storytext').style.minHeight = '2400px'`);
  await inject('https://www.fanfiction.net/s/9876543/4/An-Invented-Story', true);
  check('FanFiction.Net: a fic not in the hoard is offered for tracking', (await panelText()).includes('not in your hoard'), await panelText());
  await panelClick('Hoard it');
  await new Promise((r) => setTimeout(r, 900));
  check('FanFiction.Net: tracking starts just before the chapter being read', (await api(page, 'GET', '/library/ffn/9876543')).lastChapter === 3 && (await panelText()).includes('chapter 3 of 12'), await panelText());
  await site.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  await site.waitFor(`document.querySelector('#fichoard-panel').shadowRoot.querySelector('.box').innerText.includes('marked read')`, 'the FanFiction.Net chapter to be marked read');
  const ffnStory = await api(page, 'GET', '/library/ffn/9876543');
  check('FanFiction.Net: reaching the end of the chapter marks it read, with the fic\'s details', ffnStory.lastChapter === 4 && ffnStory.work.title === 'An Invented Story' && ffnStory.work.meta.summary === 'An invented story summary.' && ffnStory.work.readUrl === 'https://www.fanfiction.net/s/9876543/5/', ffnStory);

  // Coming back to a chapter already read changes nothing.
  await site.goto(`${fixtureUrl}/ffn-work.html`);
  await inject('https://www.fanfiction.net/s/9876543/2/An-Invented-Story', true);
  await site.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  await new Promise((r) => setTimeout(r, 1800));
  check('re-opening an earlier chapter does not move progress back', (await api(page, 'GET', '/library/ffn/9876543')).lastChapter === 4 && (await panelText()).includes('chapter 4 of 12'), await panelText());

  await site.goto(`${fixtureUrl}/ffn-listing.html`);
  await inject('https://www.fanfiction.net/u/1/someone', true);
  // Fic 555 was shared to the app earlier, so it already carries its shelf; 666 is new.
  check('FanFiction.Net: a listing shows the shelf of a fic already in the hoard, and an add button on the rest', (await marks()).join() === 'SPAN:To read,BUTTON:+ Hoard', await marks());
  check('a fic added earlier by its link alone has now gained its details from the listing', (await api(page, 'GET', '/library/ffn/555')).work.title === 'A Favourite');
  await site.clickSelector('button.fichoard-mark');
  const ffnAdded = await api(page, 'GET', '/library/ffn/666');
  check('FanFiction.Net: adding from a listing brings the fic\'s details', (await marks()).join() === 'SPAN:To read,SPAN:To read' && ffnAdded.work.title === 'Single' && ffnAdded.work.language === undefined && ffnAdded.work.meta.language === 'Spanish', [await marks(), ffnAdded.work]);

  // A browser whose connection has been withdrawn says so, and stops sending.
  await site.goto(`${fixtureUrl}/ao3-listing.html`);
  await site.front();
  await site.eval(CONTENT);
  await site.eval(`(() => { window.__cfg = { server: ${JSON.stringify(main.url)}, token: 'fh_this-token-was-removed-000000' }; return FicHoardContent.start({ getConfig: async () => window.__cfg, setConfig: async (c) => { window.__cfg = c; }, pageUrl: () => 'https://archiveofourown.org/tags/Example/works', request: async (method, url, token, body) => { const r = await fetch(url, { method, headers: { 'content-type': 'application/json', authorization: 'Bearer ' + token }, body: body === undefined ? undefined : JSON.stringify(body) }); const t = await r.text(); return { status: r.status, body: t ? JSON.parse(t) : null }; } }); })()`);
  await site.settle();
  check('a withdrawn connection is explained and forgotten', (await panelText()).includes('no longer connected') && (await site.eval(`window.__cfg`)) === null, await panelText());

  // The Android app's reader: the same reading of the page, but the page is only ever ASKED.
  // It is given no address and no token, and has nothing to call.
  const ask = async (as: string) => JSON.parse(await site.eval<string>(`FicHoardPage.read(${JSON.stringify(as)})`));
  await site.goto(`${fixtureUrl}/ao3-work.html`);
  await site.front();
  await site.eval(`document.querySelector('#chapters').style.minHeight = '2400px'`);
  await site.eval(PAGE_READER);
  let shown = await ask('https://archiveofourown.org/works/1234567/chapters/333');
  check('the app\'s page reader says what fic page this is, and that its end is not on screen yet', shown.kind === 'story' && shown.site === 'ao3' && shown.work.title === 'An Invented Title' && shown.work.summary.startsWith('An invented summary') && shown.here === 3 && shown.end === false, shown);
  await site.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`);
  shown = await ask('https://archiveofourown.org/works/1234567/chapters/333');
  check('it says when the end of the chapter has come into view', shown.end === true, shown);
  const chapter = JSON.parse(await site.eval<string>(`FicHoardPage.chapter('https://archiveofourown.org/works/1234567/chapters/333')`));
  check('it hands over the chapter for the reader view: title, authors, the text as plain formatting, the chapter summary as a note', chapter.title === 'An Invented Title' && chapter.authors.join() === 'someone' && chapter.here === 3 && chapter.parts.length === 1 && chapter.parts[0].html === '<p>placeholder</p>' && chapter.parts[0].before[0].label === 'Summary' && !JSON.stringify(chapter).includes('<script'), chapter);
  check('it adds nothing to the page a site script could use: no address, no token, only its three questions', (await site.eval<string>(`Object.keys(FicHoardPage).sort().join()`)) === 'chapter,mark,read' && !(await site.eval<string>(`document.documentElement.outerHTML`)).includes('fh_') && !(await site.eval<boolean>(`Boolean(document.querySelector('#fichoard-panel'))`)));
  await site.goto(`${fixtureUrl}/ao3-listing.html`);
  await site.eval(PAGE_READER);
  shown = await ask('https://archiveofourown.org/tags/Example/works');
  check('on a listing it reports every fic listed', shown.kind === 'listing' && shown.works.length === 2 && shown.wanted.length === 0, shown);
  await site.eval(`FicHoardPage.mark('{}')`);
  check('asked to mark a listing with nothing hoarded, it offers "+ Hoard" on each fic', (await marks()).join() === 'BUTTON:+ Hoard,BUTTON:+ Hoard', await marks());
  await site.clickSelector('button.fichoard-mark');
  shown = await ask('https://archiveofourown.org/tags/Example/works');
  check('pressing "+ Hoard" only leaves a note for the app to collect, once', shown.wanted.join() === '111' && (await ask('https://archiveofourown.org/tags/Example/works')).wanted.length === 0 && (await marks())[0] === 'BUTTON:Hoarding…', [shown.wanted, await marks()]);
  await site.eval(`FicHoardPage.mark(${JSON.stringify(JSON.stringify({ 111: { status: 'to_read', lastChapter: 0, chaptersPosted: 5, newChapters: 0 } }))})`);
  check('told the fic is now hoarded, it shows the shelf instead', (await marks()).join() === 'SPAN:To read,BUTTON:+ Hoard', await marks());
  check('a page that is neither a fic nor a listing is left alone', JSON.parse(await site.eval<string>(`FicHoardPage.read('https://example.org/somewhere-else')`)).kind === 'other');

  check('no script errors from the content script', site.errors.length === 0, site.errors.join('\n       '));
  await page.front();

  // Sign out.
  await page.goto(`${main.url}/account`);
  await page.click('Sign out');
  check('signing out returns to the sign-in screen and forgets the token', (await page.text()).includes('Keep track of the fics') && (await page.eval(`localStorage.getItem('fichoard.token')`)) === null);

  const errors = [...page.errors, ...closedPage.errors];
  check('no script errors in the browser console', errors.length === 0, errors.join('\n       '));
} catch (e) {
  check('the run completed', false, (e as Error).stack ?? String(e));
  writeFileSync(`${OUT}failure.png`, await page.screenshot().catch(() => Buffer.alloc(0)));
} finally {
  await browser.close();
  main.server.close();
  closed.server.close();
  fixtureServer.close();
}

const failed = results.filter((r) => !r.ok);
writeFileSync(`${OUT}report.txt`, results.map((r) => `${r.ok ? 'PASS' : 'FAIL'} ${r.name}${r.detail ? `\n${r.detail}` : ''}`).join('\n') + '\n');
console.log(`\n${results.length - failed.length}/${results.length} passed. Screenshots to review: ${OUT}`);
process.exit(failed.length ? 1 : 0);
