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
import { mkdirSync, rmSync, writeFileSync } from 'node:fs';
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
  check(`UX audit [${mode}] ${screen}`, issues.length === 0, issues.join('\n       '));
  writeFileSync(`${OUT}${mode}--${screen.replace(/[^a-z0-9]+/gi, '-').toLowerCase()}.png`, await page.screenshot());
}

// --- a real server ---------------------------------------------------------------

const web = loadWeb(fileURLToPath(new URL('../../apps/web', import.meta.url)), fileURLToPath(new URL('../../assets', import.meta.url)));
async function startServer(signup: SignupMode) {
  const db = openDb(':memory:');
  const server = await listen(createApp({ db, signup, web, contact: 'the project page' }), 0, '127.0.0.1');
  return { db, server, url: `http://127.0.0.1:${(server.address() as AddressInfo).port}` };
}

const main = await startServer('invite');
const closed = await startServer('closed');
const inviteCode = createInvite(main.db, 'ui test', new Date().toISOString());

// --- helpers that act through the page ---------------------------------------------

const api = (page: Page, method: string, path: string, body?: unknown) =>
  page.eval<any>(
    `fetch('/v1${path}', { method: ${JSON.stringify(method)}, headers: { 'content-type': 'application/json', authorization: 'Bearer ' + localStorage.getItem('fichoard.token') }, body: ${body === undefined ? 'undefined' : JSON.stringify(JSON.stringify(body))} }).then((r) => r.text()).then((t) => (t ? JSON.parse(t) : null))`,
  );
const titles = (page: Page) => page.eval<string[]>(`[...document.querySelectorAll('article h2')].map((e) => e.textContent)`);
const daysAgo = (n: number) => new Date(Date.now() - n * 86_400_000).toISOString().slice(0, 10);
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

  // Sign-up by invite, including a refused code.
  await page.goto(main.url);
  check('sign-in screen shows', (await page.text()).includes('Keep track of the stories'));
  await audit(page, 'sign-in');
  await page.click('New here?');
  check('an invite-only server asks for a code', await page.eval(`Boolean(document.querySelector('input[name=invite]'))`));
  await page.type('input[name=username]', 'tester');
  await page.type('input[name=password]', 'correct horse battery');
  await page.type('input[name=invite]', 'hoard-wrong');
  await page.click('Create account');
  check('a wrong invite code is refused in plain words', (await page.text()).includes('not valid'), await page.text());
  await audit(page, 'sign-up refused');
  await page.click('New here?');
  await page.type('input[name=username]', 'tester');
  await page.type('input[name=password]', 'correct horse battery');
  await page.type('input[name=invite]', inviteCode);
  await page.click('Create account');
  await page.waitFor(`document.querySelector('form.add input')`, 'the library after sign-up');
  check('the invite code creates the account and opens the library', true);
  await audit(page, 'empty library');

  // Add by link: nothing is known about the story yet.
  const URL_1 = 'https://archiveofourown.org/works/700001';
  await page.type('form.add input', `${URL_1}/chapters/123`);
  await page.click('Add');
  let text = await page.text();
  check('add by link files the story under To read with its canonical link', text.includes(URL_1) && text.includes('Details appear once'), text);
  await audit(page, 'story with no details yet');

  // What the extension does: report progress together with what the page shows.
  const first = work(700001, 'An Invented Title', 'Example Fandom', false, daysAgo(3), 12_000, 5);
  const reported = await api(page, 'POST', '/progress', { work: { url: URL_1 }, chapter: 1, client: 'extension', meta: first });
  check('progress report is accepted', reported.moved === true && reported.status === 'reading', reported);
  await page.goto(main.url);
  text = await page.text();
  check('the card shows title, position, unread count and last update', ['An Invented Title', 'Chapter 1 of 5', '4 chapters unread', 'In progress · updated 3 days ago'].every((s) => text.includes(s)), text);
  await page.click('+');
  check('"+" moves to the next chapter', (await page.text()).includes('Ch 2'));

  // A new chapter is posted: it is announced once.
  await api(page, 'POST', '/observations', { works: [{ ...first, chaptersPosted: 6, words: 14_500, updatedAt: daysAgo(0) }] });
  await page.goto(main.url);
  await page.click('Updates');
  text = await page.text();
  check('Updates announces the new chapter with its words', text.includes('1 new chapter') && text.includes('2,500 words'), text);
  await audit(page, 'updates');
  await page.click('Mark all as seen');
  check('"Mark all as seen" empties Updates', (await page.text()).includes('Nothing new'));
  await audit(page, 'updates (nothing new)');

  // Status.
  await page.click('Reading');
  await page.choose('Status', 'waiting');
  check('status change is saved', (await api(page, 'GET', '/library/ao3/700001')).status === 'waiting');

  // A link shared from a phone's share sheet.
  await page.goto(`${main.url}/share?text=${encodeURIComponent('Look at this https://www.fanfiction.net/s/555/3/Some-Story')}`);
  text = await page.text();
  check('a shared link is added and the address is tidied', text.includes('fanfiction.net/s/555/1/') && (await page.path()) === '/', [await page.path(), text]);

  // Last update at a glance, search, filters, sorting.
  for (const w of [work(900001, 'Alpha Story', 'Fandom One', false, daysAgo(2200), 9000), work(900002, 'Beta Tale', 'Fandom Two', true, '2024-05-06', 3000), work(900003, 'Gamma Saga', 'Fandom One', false, daysAgo(3), 50_000)]) {
    await api(page, 'PUT', '/library', { work: { site: 'ao3', siteWorkId: w.siteWorkId }, status: 'to_read', meta: w });
  }
  await page.goto(main.url);
  await page.click('To read');
  text = await page.text();
  check('an unfinished story shows when it last updated', text.includes('In progress · updated 3 days ago'), text);
  check('a long-silent unfinished story is flagged', text.includes('updated 6 years ago') && text.includes('may be abandoned'), text);
  check('a finished story says Complete with its date', text.includes('Complete · finished') && text.includes('2024'), text);
  check('an unread story says so, with its length', text.includes('Not started') && text.includes('4 chapters so far') && text.includes('9,000 words'), text);
  await audit(page, 'library');
  const named = async () => (await titles(page)).filter((t) => ['Alpha Story', 'Beta Tale', 'Gamma Saga'].includes(t));
  await page.choose('Sort by', 'title');
  check('sort by title', (await named()).join() === 'Alpha Story,Beta Tale,Gamma Saga', await titles(page));
  await page.choose('Sort by', 'updated');
  check('sort by recently updated', (await named()).join() === 'Gamma Saga,Beta Tale,Alpha Story', await titles(page));
  await page.choose('Sort by', 'stale');
  check('sort by least recently updated', (await titles(page))[0] === 'Alpha Story', await titles(page));
  await page.choose('Completion', 'complete');
  check('filter: complete only, with a count', (await titles(page)).join() === 'Beta Tale' && (await page.text()).includes('Showing 1 of'), await titles(page));
  await page.choose('Completion', 'wip');
  await page.choose('Fandom', 'Fandom One');
  check('filter: in progress in one fandom', (await titles(page)).sort().join() === 'Alpha Story,Gamma Saga', await titles(page));
  await page.type('input[type=search]', 'gamma');
  check('search narrows the list and keeps the cursor in the box', (await titles(page)).join() === 'Gamma Saga' && (await page.eval(`document.activeElement?.type`)) === 'search', await titles(page));
  await audit(page, 'library filtered');
  await page.type('input[type=search]', 'zzzz');
  check('no matches says so', (await page.text()).includes('No stories match these filters'));
  await audit(page, 'library no matches');
  await page.click('Clear filters');
  check('"Clear filters" shows everything again', (await titles(page)).length >= 4 && !(await page.text()).includes('Showing'), await titles(page));
  await page.goto(main.url);
  await page.click('To read');
  check('the sort order is remembered', (await page.eval(`document.querySelector('select[aria-label="Sort by"]').value`)) === 'stale');

  // Private rating and note.
  await page.eval(`document.querySelector('article details').open = true`);
  await audit(page, 'card details');
  await page.eval(`document.querySelector('article .stars button:nth-child(4)').click()`);
  await page.settle();
  await page.eval(`document.querySelector('article details').open = true`);
  await page.type('article textarea', 'a note of my own');
  await page.eval(`[...document.querySelectorAll('article button')].find((b) => b.textContent === 'Save note').click()`);
  await page.settle();
  const rated = (await api(page, 'GET', '/library')).entries.find((e: { rating: number | null }) => e.rating);
  check('rating and note are saved', rated?.rating === 4 && rated?.note === 'a note of my own', rated);

  // Settings and privacy.
  await page.click('Settings');
  await page.type('main form.add input', 'Test bridge');
  await page.click('Create');
  text = await page.text();
  check('a device token is created and shown', text.includes('fh_') && text.includes('Test bridge'), text);
  await audit(page, 'settings');
  await page.click('What this server keeps', 'a');
  await page.waitFor(`location.pathname === '/privacy' && document.querySelector('h2')`, 'the privacy page after following its link');
  text = await page.text();
  check('the privacy page shows what is kept and who to contact', text.includes('What is never kept') && text.includes('the project page'), text);
  await audit(page, 'privacy');
  await page.click('Back');
  check('"Back" returns to the library', (await page.path()) === '/');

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
    await page.click('To read');
    await audit(page, 'library');
    await page.eval(`document.querySelector('article details').open = true`);
    await audit(page, 'card details');
    await page.click('Updates');
    await audit(page, 'updates (nothing new)');
    await page.click('Settings');
    await audit(page, 'settings');
    await page.goto(`${main.url}/privacy`);
    await audit(page, 'privacy');
    await page.click('Back');
  };
  await revisit('phone-dark', PHONE, 'dark');
  await revisit('desktop-light', DESKTOP, 'light');
  await revisit('desktop-dark', DESKTOP, 'dark');
  mode = 'phone-light';
  await page.viewport(...PHONE);
  await page.colourScheme('light');

  // Sign out.
  await page.goto(main.url);
  await page.click('Settings');
  await page.click('Sign out');
  check('signing out returns to the sign-in screen and forgets the token', (await page.text()).includes('Keep track of the stories') && (await page.eval(`localStorage.getItem('fichoard.token')`)) === null);

  const errors = [...page.errors, ...closedPage.errors];
  check('no script errors in the browser console', errors.length === 0, errors.join('\n       '));
} catch (e) {
  check('the run completed', false, (e as Error).stack ?? String(e));
  writeFileSync(`${OUT}failure.png`, await page.screenshot().catch(() => Buffer.alloc(0)));
} finally {
  await browser.close();
  main.server.close();
  closed.server.close();
}

const failed = results.filter((r) => !r.ok);
writeFileSync(`${OUT}report.txt`, results.map((r) => `${r.ok ? 'PASS' : 'FAIL'} ${r.name}${r.detail ? `\n${r.detail}` : ''}`).join('\n') + '\n');
console.log(`\n${results.length - failed.length}/${results.length} passed. Screenshots to review: ${OUT}`);
process.exit(failed.length ? 1 : 0);
