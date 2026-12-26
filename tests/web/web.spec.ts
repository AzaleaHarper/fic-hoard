import { readFile } from 'node:fs/promises';
import { reader } from '../env/hoard.ts';
import { seed, seedSample } from '../env/seed.ts';
import { button, expect, expectKeyboardIn, heard, holds, listenIn, password, place, pressInto, said, showWhole, signIn, takenIn, test, toldToScreenReaders, typeInto, typeKeysInto } from './served.ts';

const fic = 'https://archiveofourown.org/works/555';

/** The fics in the account's hoard, as the server has them. */
const hoarded = async (hoard: { api(method: string, path: string): Promise<any> }): Promise<string[]> =>
  (await hoard.api('GET', '/library')).entries.map((entry: any) => `${entry.work.site}:${entry.work.siteWorkId} ${entry.status}`);

const outside = (origin: string, requests: string[]) => requests.filter((address) => !address.startsWith(origin) && !/^(data|blob):/.test(address));

test('the page comes from this server alone, and its content policy refuses nothing it needs', async ({ page, hoard, seen }) => {
  const first = await page.goto(hoard.origin);

  await expect(button(page, 'Sign in')).toBeVisible();
  expect(first?.headers()['content-security-policy']).toContain("default-src 'self'");
  await signIn(page);
  await expect(said(page, 'Your hoard is empty')).toBeVisible();
  expect(outside(hoard.origin, seen.requests)).toEqual([]);
  expect(seen.complaints).toEqual([]);
});

test('a window another site opened the app in is no hold on it, and nothing in the app’s page can ask the browser for what the app never uses', async ({ page, hoard }) => {
  // Another site's page (here an empty one) opens the app in a window, and keeps what it opened.
  const [app] = await Promise.all([
    page.waitForEvent('popup'),
    page.evaluate((address) => {
      (window as any).opened = window.open(address);
    }, hoard.origin),
  ]);
  await expect(button(app, 'Sign in')).toBeVisible();

  // What it kept is, to it, a window that has closed: it cannot send the app's window anywhere
  // else, nor tell anything of it. The app's window is there, and knows of no opener.
  await expect.poll(() => page.evaluate(() => (window as any).opened.closed)).toBe(true);
  expect(app.isClosed()).toBe(false);
  expect(await app.evaluate(() => window.opener)).toBeNull();

  // What the browser itself says the page may use (asked of this browser's own list).
  const may = await app.evaluate(() => {
    const told = (document as any).featurePolicy;
    return Object.fromEntries(
      ['accelerometer', 'camera', 'display-capture', 'geolocation', 'gyroscope', 'magnetometer', 'microphone', 'midi', 'payment', 'usb', 'clipboard-write'].map((feature) => [feature, told.allowsFeature(feature)]),
    );
  });
  expect(may).toEqual({
    accelerometer: false,
    camera: false,
    'display-capture': false,
    geolocation: false,
    gyroscope: false,
    magnetometer: false,
    microphone: false,
    midi: false,
    payment: false,
    usb: false,
    // (What the app does use: a link copied.)
    'clipboard-write': true,
  });
});

test('the engine is sent compressed, and not again to a browser that has it', async ({ page, hoard }) => {
  const sent = page.waitForResponse((answer) => answer.url().endsWith('/main.dart.js'));
  await page.goto(hoard.origin);
  expect((await sent).headers()['content-encoding']).toBe('br');
  await expect(button(page, 'Sign in')).toBeVisible();

  // The browser asks whether what it has is still current, and is sent no file.
  const again = page.waitForResponse((answer) => answer.url().endsWith('/main.dart.js'));
  await page.reload();
  const asked = (await again).request();
  expect(await asked.headerValue('if-none-match')).toBeTruthy();
  expect((await asked.sizes()).responseBodySize).toBe(0);
  await expect(button(page, 'Sign in')).toBeVisible();
});

test('a screen reader is told of a fic being read: its title, how far the reader is, and each thing to do with it', async ({ page, hoard }) => {
  await seedSample(hoard);
  await page.goto(hoard.origin);
  await signIn(page);
  await expect(page.getByRole('link', { name: 'Continue at chapter 3: An Invented Title', exact: true })).toBeVisible();

  // (The form signed in with is the browser's until it has taken the password to keep: then
  // nothing of it is left on the page for a screen reader to come across.)
  await expect.poll(async () => (await toldToScreenReaders(page)).filter((one) => /Submit|•/.test(one)), 'what is left of the sign-in form').toEqual([]);
  const told = await toldToScreenReaders(page);

  // Each a thing of its own, as the browser has it: nothing folded into another, nothing left out.
  for (const thing of ['link: Continue at chapter 3: An Invented Title', 'button: More for An Invented Title: mark read, summary, shelf, chapter, rating, note, tags, unhoard']) expect(told.filter((one) => one === thing), thing).toHaveLength(1);
  // The rest of what can be done is folded under More, not said until it is opened.
  expect(told.filter((one) => one.includes('Mark chapter'))).toEqual([]);
  expect(told.filter((one) => one.startsWith('heading:') && one.includes('An Invented Title'))).toHaveLength(1);
  // The title is a heading by its own name, around the link to the fic on its site. What comes up
  // over the link says what pressing it does: told after its name, not as the first words of it.
  const title = page.getByRole('heading', { level: 3, name: 'An Invented Title', exact: true });
  await expect(title).toHaveCount(1);
  await expect(title.getByRole('link', { name: 'An Invented Title', exact: true })).toHaveAccessibleDescription('Open the fic on its site');
  // The bar says how far and nothing else: the card's words are not folded into it.
  expect(told.filter((one) => one.startsWith('progressbar:'))).toEqual(['progressbar: Reading progress 67%']);
});

test("the keyboard's keys scroll a long place as they scroll a page (Page Down, Space, the arrows, End, Home), and a space typed into a field is a space", async ({ page, hoard }) => {
  await seed(hoard);
  // Long on any screen, two cards to a row included: more than three screens.
  for (let i = 0; i < 24; i++) {
    const work = { site: 'ao3', siteWorkId: `90${i}` };
    await hoard.api('POST', '/observations', { works: [{ ...work, title: `Filler ${i}`, authors: [{ name: 'someone' }], fandoms: ['Sherlock Holmes'], relationships: [], tags: [], words: 1000, chaptersPosted: 1, chaptersPlanned: 1, complete: true, updatedAt: '2026-01-02' }] });
    await hoard.api('PUT', '/library', { work, status: 'to_read' });
  }
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await expect(page.getByLabel('Search your hoard', { exact: true })).toBeVisible();

  // Where each heading on the page is: what is drawn moved if these did. (Only what is on the
  // screen and a little beyond is in the page at all.)
  const where = () => page.getByRole('heading').evaluateAll((all) => all.map((one) => `${one.textContent}@${Math.round(one.getBoundingClientRect().top)}`).join(' | '));
  await expect.poll(async () => (await where()).length).toBeGreaterThan(0);
  const atTop = await where();
  const moves = async (key: string, from: string) => {
    await page.keyboard.press(key);
    await expect.poll(where, `${key} moved the page`).not.toBe(from);
    // (The page glides there, and the next key counts from where it is by then: pressed during
    // the glide, as only a machine does, a line up is not the way back of a line down.)
    let last = '';
    await expect.poll(async () => last === (last = await where()), { message: `${key} came to rest`, intervals: [150] }).toBe(true);
    return last;
  };

  const aScreenDown = await moves('PageDown', atTop);
  const two = await moves('Space', aScreenDown);
  await moves('Shift+Space', two);
  await expect.poll(where, 'Shift+Space went back a screen').toBe(aScreenDown);
  const aLineOn = await moves('ArrowDown', aScreenDown);
  await moves('ArrowUp', aLineOn);
  await expect.poll(where).toBe(aScreenDown);
  const atEnd = await moves('End', aScreenDown);
  await page.keyboard.press('PageDown');
  await page.keyboard.press('Home');
  await expect.poll(where, 'Home went to the top').toBe(atTop);
  expect(atEnd).not.toBe(atTop);

  // In a field, the keys are the field's.
  await typeKeysInto(page, 'Search your hoard', 'two words');
});

test('a link shared to the app by someone not signed in is hoarded once they are', async ({ page, hoard, seen }) => {
  await page.goto(`${hoard.origin}/share?title=${encodeURIComponent('A fic')}&text=${encodeURIComponent(`Read this ${fic} now`)}`);

  await signIn(page);

  await expect(said(page, 'Hoarded: To read.')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/hoard`);
  expect(await hoarded(hoard)).toEqual(['ao3:555 to_read']);
  expect(seen.complaints).toEqual([]);
});

test('loading the page again keeps the reader signed in, where they were, and shares nothing twice', async ({ page, hoard }) => {
  await page.goto(`${hoard.origin}/share?url=${encodeURIComponent(fic)}`);
  await signIn(page);
  await expect(said(page, 'Hoarded: To read.')).toBeVisible();
  await hoard.api('DELETE', '/library/ao3/555');

  await page.reload();

  await expect(said(page, 'Your hoard is empty')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/hoard`);
  expect(await hoarded(hoard)).toEqual([]);
});

test('an address inside the app opens that place, after signing in when that is needed', async ({ page, hoard }) => {
  await page.goto(`${hoard.origin}/discover/browse`);
  await signIn(page);
  await expect(page.getByLabel('Search the catalogue')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse`);

  await page.goto(`${hoard.origin}/account/privacy`);
  await expect(button(page, 'Go back to Account')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/account/privacy`);
});

test("the browser's back and forward buttons move between the places", async ({ page, hoard }) => {
  await page.goto(hoard.origin);
  await signIn(page);
  await expect(said(page, 'Your hoard is empty')).toBeVisible();

  await place(page, 'Account').click();
  await expect(button(page, 'Sign out')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/account`);

  await page.goBack();
  await expect(said(page, 'Your hoard is empty')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/`);

  await page.goForward();
  await expect(button(page, 'Sign out')).toBeVisible();
  await expect(page).toHaveURL(`${hoard.origin}/account`);
});

test('a search on Browse is part of the address: a link to it opens that search, for someone not signed in once they are, and loading the page again keeps it', async ({ page, hoard }) => {
  await seed(hoard);
  const address = `${hoard.origin}/discover/browse?q=whitby&sort=title`;
  await page.goto(address);
  await signIn(page);

  const shows = async () => {
    await expect(said(page, '1 unhoarded fic')).toBeVisible();
    await expect(page.getByRole('link', { name: 'A Scandal in Whitby' })).toBeVisible();
    await expect(said(page, 'Title, A to Z')).toBeVisible();
    await expect(page).toHaveURL(address);
    await holds(page, 'Search the catalogue', 'whitby');
    // (Looking into the box asked for nothing else.)
    await expect(page).toHaveURL(address);
  };
  await shows();

  await page.reload();

  await shows();
});

test('a search typed on Browse is in the address once the typing stops, in place of the address before it: the keyboard stays in the box, and Back leaves Browse as it did', async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(hoard.origin);
  await signIn(page);
  await place(page, 'Discover').click();
  await expect(page).toHaveURL(`${hoard.origin}/discover`);
  await page.getByRole('checkbox', { name: 'Browse', exact: true }).click();
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse`);
  await expect(said(page, '5 unhoarded fics')).toBeVisible();
  const steps = await page.evaluate(() => history.length);

  await typeKeysInto(page, 'Search the catalogue', 'whit');
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=whit`);
  // (Typed on, with no press on the box in between: the address changing took the keyboard nowhere.)
  await page.keyboard.type('by');

  await expect(page.getByLabel('Search the catalogue')).toHaveValue('whitby');
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=whitby`);
  await expect(said(page, '1 unhoarded fic')).toBeVisible();
  await expect(page.getByRole('link', { name: 'A Scandal in Whitby' })).toBeVisible();
  expect(await page.evaluate(() => history.length)).toBe(steps);

  await page.goBack();
  await expect(page).toHaveURL(`${hoard.origin}/discover`);
  await expect(page.getByLabel('Search the catalogue')).toHaveCount(0);

  await page.goForward();
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=whitby`);
  await expect(page.getByRole('link', { name: 'A Scandal in Whitby' })).toBeVisible();
  await holds(page, 'Search the catalogue', 'whitby');
});

test("the browser's Back to an address that says an earlier search shows that search", async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(`${hoard.origin}/discover/browse?q=whitby`);
  await signIn(page);
  await expect(page.getByRole('link', { name: 'A Scandal in Whitby' })).toBeVisible();
  // Away to another place and back: Browse is where it was left, and so is its address.
  await place(page, 'Hoard').click();
  await expect(page).toHaveURL(`${hoard.origin}/hoard`);
  await place(page, 'Discover').click();
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=whitby`);
  // Another search, typed over the first.
  await pressInto(page, 'Search the catalogue');
  await page.keyboard.press('ControlOrMeta+A');
  await page.keyboard.type('ember');
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=ember`);
  await expect(page.getByRole('link', { name: 'Ember Island Summers' })).toBeVisible();

  await page.goBack();
  await expect(page).toHaveURL(`${hoard.origin}/hoard`);
  await page.goBack();

  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=whitby`);
  await expect(page.getByRole('link', { name: 'A Scandal in Whitby' })).toBeVisible();
  await expect(page.getByRole('link', { name: 'Ember Island Summers' })).toHaveCount(0);
  await holds(page, 'Search the catalogue', 'whitby');
  await expect(page).toHaveURL(`${hoard.origin}/discover/browse?q=whitby`);
});

test('"Download my data" hands the browser a file of everything kept about the reader', async ({ page, hoard }) => {
  await hoard.api('PUT', '/library', { work: { url: fic } });
  await page.goto(`${hoard.origin}/account`);
  await signIn(page);
  await showWhole(page);

  const download = page.waitForEvent('download');
  await button(page, 'Download my data').click();
  const file = await download;

  expect(file.suggestedFilename()).toBe('fic-hoard-export.json');
  const kept = JSON.parse(await readFile(await file.path(), 'utf8'));
  expect(kept.user.username).toBe('reader');
  expect(JSON.stringify(kept)).toContain('"555"');
});

test('signing out leaves nothing in the browser to sign in with', async ({ page, hoard }) => {
  await page.goto(`${hoard.origin}/account`);
  await signIn(page);
  await button(page, 'Sign out').click();
  await expect(button(page, 'Sign in')).toBeVisible();

  await page.goto(`${hoard.origin}/hoard`);

  await expect(button(page, 'Sign in')).toBeVisible();
  const stored = await page.evaluate(() => Object.entries(localStorage).map(([name, value]) => `${name}=${value}`).join('\n'));
  expect(stored).not.toMatch(/fichoard\.token/);
});

test('the installed app is told where shared links go', async ({ page, hoard }) => {
  await page.goto(hoard.origin);
  await expect(button(page, 'Sign in')).toBeVisible();

  const address = await page.locator('link[rel=manifest]').evaluate((link: HTMLLinkElement) => link.href);
  const manifest = await (await page.request.get(address)).json();

  expect(manifest.share_target).toEqual({ action: '/share', method: 'GET', params: { title: 'title', text: 'text', url: 'url' } });
  expect(manifest.start_url).toBe('/');
  for (const icon of manifest.icons) expect((await page.request.get(new URL(icon.src, address).href)).status(), icon.src).toBe(200);
});

test('a browser that kept the service worker of the web app before this one is rid of it', async ({ page, hoard }) => {
  await page.goto(hoard.origin);
  await expect(button(page, 'Sign in')).toBeVisible();
  // What the old app did on every visit.
  await page.evaluate(() => navigator.serviceWorker.register('/sw.js').then(() => undefined));

  await expect.poll(() => page.evaluate(async () => (await navigator.serviceWorker.getRegistrations()).length)).toBe(0);
});

test("the browser's tab says which place is open", async ({ page, hoard }) => {
  await page.goto(`${hoard.origin}/account`);
  // (Asked for before signing in: the screen that is shown is the one to sign in on, and the tab says so.)
  await expect(page).toHaveTitle('Sign in · Fic Hoard');
  await signIn(page);

  await expect(page).toHaveTitle('Account · Fic Hoard');
  await place(page, 'Hoard').click();
  await expect(page).toHaveTitle('Your hoard · Fic Hoard');
});

test('coming back to the tab shows what was read somewhere else meanwhile', async ({ page, hoard }) => {
  const work = { site: 'ao3', siteWorkId: '555' };
  await hoard.api('POST', '/observations', { works: [{ ...work, title: 'A Study in Rain', authors: [{ name: 'otherwriter' }], fandoms: ['Sherlock Holmes'], relationships: [], tags: [], words: 9000, chaptersPosted: 9, chaptersPlanned: 9, complete: true, updatedAt: '2026-01-02' }] });
  await hoard.api('PUT', '/library', { work, status: 'reading' });
  // The page's clock is the test's to move: the app does not ask again after only a glance away.
  await page.clock.install();
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await page.getByRole('button', { name: /^More for .*: mark read, summary, shelf, chapter, rating, note, tags, unhoard$/ }).first().click();
  await expect(button(page, 'Mark chapter 1 read')).toBeVisible();

  // Read in another tab, or on a phone; then this tab is looked at again.
  await hoard.api('POST', '/progress', { work, chapter: 4, client: 'elsewhere' });
  await page.clock.fastForward('01:00');
  for (const state of ['hidden', 'visible']) {
    await page.evaluate((now) => {
      Object.defineProperty(document, 'visibilityState', { value: now, configurable: true });
      Object.defineProperty(document, 'hidden', { value: now === 'hidden', configurable: true });
      document.dispatchEvent(new Event('visibilitychange'));
    }, state);
  }

  await expect(button(page, 'Mark chapter 5 read')).toBeVisible();

  // A chapter marked read here is kept as read on the web, as the web app before this one kept it.
  await button(page, 'Mark chapter 5 read').click();
  await expect(button(page, 'Mark chapter 6 read')).toBeVisible();
  const { reads } = (await hoard.api('GET', '/account/export')) as { reads: { toChapter: number; client: string }[] };
  expect(reads.filter((read) => read.toChapter === 5).map((read) => read.client)).toEqual(['web']);
});

test('someone who used the web app before this one is still signed in, with their hoard shown as they left it', async ({ page, hoard }) => {
  const work = { site: 'ao3', siteWorkId: '555' };
  await hoard.api('PUT', '/library', { work, status: 'finished' });
  await hoard.api('PUT', '/library', { work: { site: 'ao3', siteWorkId: '556' }, status: 'reading' });
  const { token } = await (
    await fetch(`${hoard.origin}/v1/sessions`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ username: 'reader', password }) })
  ).json();
  // What the old app kept in this browser, under its own names.
  await page.addInitScript((kept) => {
    if (sessionStorage.getItem('old-app-left')) return;
    sessionStorage.setItem('old-app-left', 'yes');
    for (const [name, value] of Object.entries(kept)) localStorage.setItem(name, value);
  }, { 'fichoard.token': token, 'fichoard.prefs': JSON.stringify({ shelf: 'finished', done: 'all', fandom: '', site: '', sort: 'title' }), 'fichoard.asked': '["ao3:777"]', 'fichoard.ao3name': 'quillfeather' });

  await page.goto(`${hoard.origin}/hoard`);

  // In, without being asked to sign in, on the shelf they had open: its fic, and not the one on another shelf.
  await expect(said(page, 'https://archiveofourown.org/works/555')).toBeVisible();
  await expect(said(page, 'https://archiveofourown.org/works/556')).toHaveCount(0);
  const kept = await page.evaluate(() => Object.keys(localStorage));
  expect(kept.filter((name) => name.startsWith('fichoard.'))).toEqual([]);
  expect(await page.evaluate(() => localStorage.getItem('flutter.fichoard.hoardView'))).toContain('finished');

  // And it is this app's own sign-in from now on: still in after loading the page again.
  await page.reload();
  await expect(said(page, 'https://archiveofourown.org/works/555')).toBeVisible();
});

test('inside the Android app before this one: its reader is told who is signed in, Account says which app it is, and its server can be changed', async ({ page, hoard }) => {
  // What that app puts into every page it shows.
  await page.addInitScript(() => {
    const told: string[] = [];
    Object.assign(window, {
      oldAppTold: told,
      oldAppChanged: 0,
      FicHoardApp: {
        version: () => '0.13.0',
        server: () => 'https://hoard.example',
        session: (token: string) => void told.push(token),
        changeServer: () => void (window as unknown as { oldAppChanged: number }).oldAppChanged++,
      },
    });
  });
  const told = () => page.evaluate(() => (window as unknown as { oldAppTold: string[] }).oldAppTold);

  await page.goto(`${hoard.origin}/account`);
  await expect(button(page, 'Sign in')).toBeVisible();
  expect(await told()).toEqual(['']);

  await signIn(page);
  await expect.poll(told).toHaveLength(2);
  expect((await told())[1]).toMatch(/^fh_[A-Za-z0-9_-]+$/);

  await showWhole(page);
  await expect(said(page, 'Fic Hoard for Android 0.13.0, connected to https://hoard.example.')).toBeVisible();
  // Its window cannot save a file: where to get it is said, and no button offers it.
  await expect(said(page, 'To download it, open your server in a browser: this app cannot save files.')).toBeVisible();
  await expect(button(page, 'Download my data')).toHaveCount(0);

  await button(page, 'Use another server').click();
  await button(page, 'Disconnect').click();
  await expect.poll(() => page.evaluate(() => (window as unknown as { oldAppChanged: number }).oldAppChanged)).toBe(1);

  await button(page, 'Sign out').click();
  await expect(button(page, 'Sign in')).toBeVisible();
  await expect.poll(told).toEqual(['', expect.stringMatching(/^fh_/), '']);
});

test('what is written can be selected and copied, as on any page', async ({ page, hoard, context }) => {
  await context.grantPermissions(['clipboard-read', 'clipboard-write']);
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  // The heading itself: an empty hoard also says "Your hoard is empty".
  const heading = page.getByRole('heading', { name: 'Your hoard', exact: true });
  await expect(heading).toBeVisible();

  const box = (await heading.boundingBox())!;
  await page.mouse.dblclick(box.x + 12, box.y + box.height / 2);
  await page.keyboard.press('Control+C');

  await expect.poll(() => page.evaluate(() => navigator.clipboard.readText())).toBe('Your');
});

test('writing in any script is drawn with fonts from this server', async ({ page, hoard, seen }) => {
  const title = '月の裏側で待つ · في انتظارك 🌙';
  const work = { site: 'ao3', siteWorkId: '888' };
  await hoard.api('POST', '/observations', { works: [{ ...work, title, authors: [{ name: '星野' }], fandoms: ['원작'], relationships: [], tags: [], words: 1200, chaptersPosted: 1, chaptersPlanned: 1, complete: true, updatedAt: '2026-01-02' }] });
  await hoard.api('PUT', '/library', { work, status: 'to_read' });
  const warned: string[] = [];
  page.on('console', (message) => {
    if (message.type() === 'warning') warned.push(message.text());
  });
  const fonts = (family: string) => seen.requests.filter((address) => new URL(address).pathname.startsWith(`/fonts/${family}`));
  const answered: Record<string, number> = {};
  page.on('response', (response) => {
    if (new URL(response.url()).pathname.startsWith('/fonts/')) answered[response.url()] = response.status();
  });

  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await expect(said(page, title)).toBeVisible();

  // A font for each kind of writing in it was asked of this server, and came.
  for (const family of ['notosansjp', 'notosansarabic', 'notosanskr', 'notocoloremoji']) {
    await expect.poll(() => fonts(family).length, { message: family }).toBeGreaterThan(0);
  }
  await expect.poll(() => fonts('').map((address) => answered[address])).not.toContain(undefined);
  expect(Object.values(answered).filter((status) => status !== 200)).toEqual([]);
  // Nothing was asked of anyone else, and the app did not have to give up on any letter.
  expect(seen.requests.filter((address) => !address.startsWith(hoard.origin))).toEqual([]);
  expect(warned.filter((text) => /font/i.test(text))).toEqual([]);
  expect(seen.complaints).toEqual([]);
});

test('a link is a link like any other: the browser can open it in another tab', async ({ page, hoard, context }) => {
  await page.goto(`${hoard.origin}/account`);
  await signIn(page);
  await showWhole(page);
  await expect(button(page, 'Download my data')).toBeVisible();

  // Each place, and the screens under this one, have an address the browser knows of.
  for (const place of ['/discover', '/hoard', '/account', '/account/import', '/account/privacy']) {
    await expect(page.locator(`a[href="${place}"]`).first(), place).toBeAttached();
  }
  // What leaves the app opens in a tab of its own, and tells where it is going nothing of here.
  const outside = page.locator('a[target="_blank"][href^="https://"]').first();
  await expect(outside).toBeAttached();
  await expect(outside).toHaveAttribute('rel', /noopener/);
  await expect(outside).toHaveAttribute('rel', /noreferrer/);

  // A middle click is the browser's own "open in a new tab": the privacy page opens there, signed
  // in, and this tab stays where it is.
  const [tab] = await Promise.all([context.waitForEvent('page'), page.getByRole('link', { name: 'Read the privacy page', exact: true }).click({ button: 'middle' })]);
  await expect(tab).toHaveURL(`${hoard.origin}/account/privacy`);
  await expect(tab).toHaveTitle('Privacy · Fic Hoard');
  await expect(page).toHaveURL(`${hoard.origin}/account`);
});

test('a screen reader is given the page in parts: the places, the screen itself, and headings in their order', async ({ page, hoard }) => {
  await hoard.api('PUT', '/library', { work: { url: fic } });
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);

  await expect(page.getByRole('heading', { level: 2, name: 'Your hoard', exact: true })).toBeVisible();
  // Over it, the app's name: the one heading of the first level, and still the link Home.
  const name = page.getByRole('heading', { level: 1 });
  await expect(name).toHaveCount(1);
  await expect(name).toHaveAccessibleName('Fic Hoard');
  await expect(name.getByRole('link', { name: 'Fic Hoard', exact: true })).toHaveAccessibleDescription('Go to Home');
  await expect(page.getByRole('navigation', { name: 'Main', exact: true })).toBeAttached();
  await expect(page.getByRole('main')).toHaveCount(1);
  // A fic is a heading under the screen's own, and inside the main part of the page.
  await expect(page.getByRole('main').getByRole('heading', { level: 3 }).first()).toBeAttached();
  // The places are in the navigation, not in the main part.
  const places = page.getByRole('navigation', { name: 'Main', exact: true });
  await expect(places.getByRole('tab', { name: 'Discover', exact: true }).or(places.getByRole('link', { name: 'Discover', exact: true })).first()).toBeAttached();
  await expect(page.getByRole('main').getByRole('tab', { name: 'Discover', exact: true }).or(page.getByRole('main').getByRole('link', { name: 'Discover', exact: true }))).toHaveCount(0);

  await place(page, 'Discover').click();
  await expect(page.getByRole('heading', { level: 2, name: 'Discover', exact: true })).toBeVisible();
  await expect(page.getByRole('navigation')).toHaveCount(2);
});

test('Enter in an empty box on the way in says what is missing, and the keyboard is in that box: what is typed next goes into it', async ({ page, hoard }) => {
  await page.goto(hoard.origin);
  await expect(button(page, 'Sign in')).toBeVisible();
  const username = page.getByRole('textbox', { name: /^Username/ });
  const secret = page.getByRole('textbox', { name: /^Password/ });
  const emptied = async (box: typeof secret) => {
    for (let left = (await box.inputValue()).length; left > 0; left--) await page.keyboard.press('Backspace');
    await expect(box).toHaveValue('');
  };

  // The box Enter is pressed in is the empty one: it keeps the keyboard (the browser's too, and
  // not only as the app draws it).
  await pressInto(page, 'Username');
  await page.keyboard.type(reader.username);
  await pressInto(page, 'Password');
  await page.keyboard.press('Enter');
  await expect(said(page, 'Fill in every box first.')).toBeVisible();
  await expect(secret).toHaveAccessibleDescription('Type your password.');
  await expectKeyboardIn(page, 'Password');
  await page.keyboard.type('not it');
  await expect(secret).toHaveValue('not it');

  // The button, pressed with the mouse while an empty box has the keyboard: the same. (Pressed as
  // a hand presses, down and then up once the page has taken that in. A press with no time
  // between the two is only ever a machine's, and that one the engine does drop: it lets go of
  // the box a moment after the press went down, by which time such a press has already had the
  // box taken up again.)
  await emptied(secret);
  await button(page, 'Sign in').hover();
  await page.mouse.down();
  await takenIn(page);
  await page.mouse.up();
  await expect(secret).toHaveAccessibleDescription('Type your password.');
  await expectKeyboardIn(page, 'Password');
  await page.keyboard.type(password);
  await expect(secret).toHaveValue(password);

  // Another box is the empty one: the keyboard goes there.
  await pressInto(page, 'Username');
  await emptied(username);
  await pressInto(page, 'Password');
  await page.keyboard.press('Enter');
  await expect(username).toHaveAccessibleDescription('Type your username.');
  await expectKeyboardIn(page, 'Username');

  // Nothing missing: Enter in the last box is the way in.
  await page.keyboard.type(reader.username);
  await expect(username).toHaveValue(reader.username);
  await pressInto(page, 'Password');
  await page.keyboard.press('Enter');
  await expect(said(page, 'Your hoard is empty')).toBeVisible();
});

test('"Read the licences" shows what the app is made with and the licence of each typeface it carries', async ({ page, hoard, seen }) => {
  await page.goto(`${hoard.origin}/account`);
  await signIn(page);
  await showWhole(page);

  const notices = page.waitForResponse((response) => new URL(response.url()).pathname === '/assets/NOTICES');
  await button(page, 'Read the licences').click();

  // The list itself, from this server: not a screen of the app sent in its place.
  expect((await notices).headers()['content-type']).toBe('text/plain; charset=utf-8');
  await expect(said(page, 'flutter')).toBeVisible();
  // A typeface of the reader is in it, by the licence file that travels with it.
  await expect(said(page, 'Atkinson Hyperlegible Next')).toBeVisible();
  expect(seen.complaints).toEqual([]);
});

test('a part of a screen is a heading that is its name and nothing more, and a page read before signing in has its own first heading', async ({ page, hoard }) => {
  // The way in has no places yet: all of it is the page's main part, under the app's name.
  await page.goto(hoard.origin);
  await expect(button(page, 'Sign in')).toBeVisible();
  await expect(page.getByRole('main')).toHaveCount(1);
  await expect(page.getByRole('main').getByRole('heading', { level: 1, name: 'Fic Hoard', exact: true })).toBeVisible();

  // The privacy page stands alone there: its name is the first heading, its parts the second.
  await page.goto(`${hoard.origin}/privacy`);
  await expect(page.getByRole('main').getByRole('heading', { level: 1, name: 'Privacy', exact: true })).toBeVisible();
  await expect(page.getByRole('main').getByRole('heading', { level: 2, name: 'What is kept', exact: true })).toBeVisible();

  // Signed in, a part of Account is told by its name: what it says and what can be pressed in it
  // come after the heading, and are not inside it.
  await page.goto(`${hoard.origin}/account`);
  await signIn(page);
  await showWhole(page);
  const part = page.getByRole('heading', { level: 3, name: 'Change password', exact: true });
  await expect(part).toBeVisible();
  await expect(part.getByRole('button')).toHaveCount(0);
  await expect(part.getByRole('textbox')).toHaveCount(0);
  await expect(page.getByRole('main').getByRole('button', { name: 'Change password', exact: true })).toBeVisible();

  // Inside the app the privacy page is a screen like any other, under the app's name.
  await page.goto(`${hoard.origin}/account/privacy`);
  await expect(page.getByRole('heading', { level: 2, name: 'Privacy', exact: true })).toBeVisible();
  await expect(page.getByRole('heading', { level: 3, name: 'What is kept', exact: true })).toBeVisible();
  await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1);
});

test('a list under a filter box is told to a screen reader: how many it offers, the one the arrows are on, and Enter takes that one', async ({ page, hoard }) => {
  await seed(hoard);
  await listenIn(page);
  await page.goto(`${hoard.origin}/discover/browse`);
  await signIn(page);
  await page.getByRole('button', { name: /^Filters/ }).click();
  const line = page.getByRole('textbox', { name: /^Filter string/ });
  await expect(line).toBeVisible();
  // The last thing said in passing, once it is `words`: what was said on the way there (a list
  // changing letter by letter) is not what is asked about.
  const lastSaid = async (words: string) => {
    const all: string[] = [];
    await expect.poll(async () => (all.push(...(await heard(page))), all.at(-1)), `"${words}" is said`).toBe(words);
  };
  await heard(page);

  // At a desk there is a keyboard: the box says which keys its list takes, after its name.
  await expect(line).toHaveAccessibleDescription('Down arrow goes through the suggestions, Enter takes one');

  // The filter string: its list comes when it has the keyboard, and says how many it offers.
  await pressInto(page, 'Filter string');
  const list = page.getByRole('group', { name: '14 suggestions', exact: true });
  await expect(list).toBeVisible();
  await lastSaid('14 suggestions');
  await expect(list.getByRole('button')).toHaveCount(14);

  // The arrows: the one they are on is said, with where in the list it is.
  await page.keyboard.press('ArrowDown');
  await lastSaid('fandom: a fandom, 1 of 14');
  await page.keyboard.press('ArrowDown');
  await lastSaid('rating: teen, mature, …; several: teen,mature, 2 of 14');

  // Enter takes it: written on the line, which is not left, and goes on to offer what it takes.
  // The browser's keyboard is still in the line too: what is typed next goes on from there.
  await page.keyboard.press('Enter');
  await expect(line).toHaveValue('rating:');
  await expect(page.getByRole('group', { name: '5 suggestions', exact: true })).toBeVisible();
  await lastSaid('5 suggestions');
  await expectKeyboardIn(page, 'Filter string');
  await page.keyboard.type('te');
  await expect(line).toHaveValue('rating:te');
  await lastSaid('1 suggestion');
  await page.keyboard.press('Escape');
  await expect(page.getByRole('group', { name: /suggestions?$/ })).toHaveCount(0);

  // The fandom box: Enter takes the first from the start, so the first is the one lit, and said,
  // as soon as the box is gone into. The list is told straight after its box.
  const fandom = page.getByRole('textbox', { name: /^Fandom/ });
  const offered = page.getByRole('group', { name: /( suggestions?|, \d+ of \d+)$/ });
  await pressInto(page, 'Fandom');
  await expect(offered).toHaveAccessibleName(/, 1 of \d+$/);
  await page.keyboard.type('sher');
  await lastSaid('Sherlock Holmes - Arthur Conan Doyle (2), 1 of 2');
  const told = await toldToScreenReaders(page);
  const box = told.findIndex((one) => one.startsWith('textbox: Fandom'));
  expect(box).toBeGreaterThan(-1);
  // (Past what is typed in the box, which is the box's own.)
  expect(told.slice(box + 1).find((one) => !/^(StaticText|InlineTextBox): /.test(one))).toBe('group: Sherlock Holmes - Arthur Conan Doyle (2), 1 of 2');
  await page.keyboard.press('ArrowDown');
  await lastSaid('Sherlock (TV) (1), 2 of 2');

  // Nothing left to offer is said too (a list that goes says nothing by going); and the
  // framework's own words for a list are not said as well as these.
  await page.keyboard.type('zz');
  await lastSaid('No suggestions');
  await page.keyboard.press('Backspace');
  await page.keyboard.press('Backspace');
  await lastSaid('Sherlock Holmes - Arthur Conan Doyle (2), 1 of 2');
  await page.keyboard.press('Enter');
  await expect(fandom).toHaveValue('Sherlock Holmes - Arthur Conan Doyle');
  await expect(offered).toHaveCount(0);
});

test('what is in a fold is told to a screen reader under the line that opens it, in the order it is drawn: each part of the filters a thing of its own, named by its title', async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(`${hoard.origin}/discover/browse`);
  await signIn(page);
  // What is told from `first` on: every thing by its role and name; the words that are only
  // words are among them when `words` asks. (Asked again until it is what is expected: a fold
  // opens over a few frames, and what it has not yet uncovered is not told.)
  const toldFrom = async (first: string, words = false) => {
    const told = (await toldToScreenReaders(page)).filter((one) => !/^InlineTextBox: /.test(one) && (words || !/^StaticText: /.test(one)));
    return told.includes(first) ? told.slice(told.indexOf(first)) : [];
  };

  // The filters: the line that opens them, the filter string, then part by part. A part is told
  // by the title over it, and what can be ticked in it is inside it. (Left to themselves the
  // titles are one name, all ten in a breath, told before the line that opens the fold.)
  await page.getByRole('button', { name: /^Filters/ }).click();
  await expect
    .poll(async () => (await toldFrom('button: Filters')).slice(0, 10))
    .toEqual([
      'button: Filters',
      'textbox: Filter string',
      'group: Rating',
      'checkbox: General',
      'checkbox: Teen',
      'checkbox: Mature',
      'checkbox: Explicit',
      'checkbox: Not rated',
      'group: Genres',
      'checkbox: Romance',
    ]);
  await expect(page.getByRole('group', { name: 'Rating', exact: true }).getByRole('checkbox')).toHaveCount(5);
  await expect(page.getByRole('group', { name: 'Genres', exact: true }).getByRole('button', { name: 'Show all genres', exact: true })).toBeVisible();
  await expect(page.getByRole('group', { name: /Genres/ })).toHaveCount(1);
  // A title is the name of its part, or of the one box under it: it is not told again as words.
  const box = page.getByRole('textbox', { name: /^Fandom/ });
  await expect(box).toBeVisible();
  const withWords = await toldFrom('button: Filters', true);
  expect(withWords.filter((one) => /^StaticText: (Rating|Genres|Fandom)$/.test(one))).toEqual([]);
  expect(withWords.filter((one) => /^(group|textbox): Fandom/.test(one))).toEqual(['textbox: Fandom Any fandom']);
  await page.getByRole('button', { name: /^Filters/ }).click();

  // The search tips are words only: told after the line that opens them, each in its place.
  await page.getByRole('button', { name: 'Show search tips', exact: true }).click();
  await expect
    .poll(async () => (await toldFrom('button: Hide search tips', true)).slice(0, 4))
    .toEqual([
      'button: Hide search tips',
      'StaticText: Hide search tips',
      'StaticText: Words are looked for in titles, tags, authors and summaries, on every site at once. A fandom, character or pairing is found however its site writes it. To aim a word:',
      'StaticText: pairing:hermione/draco a pairing, in either order',
    ]);
  expect((await toldToScreenReaders(page)).filter((one) => /^group: .*Words are looked for/.test(one))).toEqual([]);

  // What steers suggestions: what it says, then the box of tags by its own name, then its button.
  await page.goto(`${hoard.origin}/discover`);
  await page.getByRole('button', { name: /^What steers your suggestions/ }).click();
  await expect
    .poll(async () => (await toldFrom('button: What steers your suggestions', true)).filter((one) => !/^StaticText: (What steers your suggestions|Save tags)$/.test(one)).slice(0, 5))
    .toEqual([
      'button: What steers your suggestions',
      'StaticText: Your shelves and private ratings, plus anything you say here. It only affects what you are shown, never anyone else.',
      'textbox: Never suggest fics with these tags',
      'StaticText: Separate tags with commas.',
      'button: Save tags',
    ]);
});

test("the keyboard starts at the top of the page: the app's name, then on to the screen", async ({ page, hoard }, info) => {
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await expect(page).toHaveTitle('Your hoard · Fic Hoard');
  // What the browser says the keyboard is on (the app tells it, as it tells a screen reader).
  const on = () =>
    page.evaluate(() => {
      let el: Element | null = document.activeElement;
      while (el && (el as HTMLElement).shadowRoot?.activeElement) el = (el as HTMLElement).shadowRoot!.activeElement;
      return `${el?.getAttribute('aria-label') ?? ''} ${el?.textContent ?? ''}`.trim();
    });

  await page.keyboard.press('Tab');
  await expect.poll(on).toContain('Fic Hoard');
  // On the link itself, which Enter follows: not on the heading that is around it.
  const tag = () =>
    page.evaluate(() => {
      let el: Element | null = document.activeElement;
      while (el && (el as HTMLElement).shadowRoot?.activeElement) el = (el as HTMLElement).shadowRoot!.activeElement;
      return el?.tagName;
    });
  await expect.poll(tag).toBe('A');

  if (info.project.name === 'wide') {
    // The places are along the top there: they come next, in their order.
    for (const name of ['Home', 'Discover', 'Hoard', 'Account']) {
      await page.keyboard.press('Tab');
      await expect.poll(on, name).toContain(name);
    }
  }
  await page.keyboard.press('Tab');
  await expect.poll(on).toContain('Hoard a fic');
  // Enter presses what the keyboard is on, as anywhere.
  await page.keyboard.press('Enter');
  await expect(said(page, 'Link to the fic')).toBeVisible();
});

// One test for each screen, and three times the usual time for it: a round with Tab and one with
// Shift+Tab are some hundred presses, each waited for.
for (const [at, title] of [
  ['/', 'Home · Fic Hoard'],
  ['/discover', 'Discover · Fic Hoard'],
  ['/discover/browse', 'Browse · Discover · Fic Hoard'],
  ['/hoard', 'Your hoard · Fic Hoard'],
  ['/account', 'Account · Fic Hoard'],
] as const) {
  test(`at ${at}, Tab goes round the screen through things with a name, and through nothing else: no stop on what cannot be seen`, async ({ page, hoard }) => {
    test.slow();
    await seed(hoard);
    await page.goto(hoard.origin);
    await signIn(page);
    await expect(page).toHaveTitle('Home · Fic Hoard');
    await page.goto(`${hoard.origin}${at}`);
    await expect(page).toHaveTitle(title);
    // What the browser says the keyboard is on: its name ('' for something with none), whether
    // that is somewhere else than when last asked, whether Tab stops there at all, and whether it
    // is where the round started.
    const on = (first: boolean) =>
      page.evaluate((first) => {
        const marked = window as unknown as { startedOn?: Element | null; lastOn?: Element | null };
        const el = document.activeElement;
        if (first) marked.startedOn = el;
        const moved = first || el !== marked.lastOn;
        marked.lastOn = el;
        const name = el === null || el === document.body ? '' : (el.getAttribute('aria-label') ?? el.textContent ?? '').trim();
        const stop = el instanceof HTMLElement && el.tabIndex >= 0;
        return { name, moved, stop, round: !first && el === marked.startedOn, startIsThere: document.contains(marked.startedOn ?? null) };
      }, first);

    // The round starts on the app's name, which is on every screen and stays. (On its link: as a
    // screen opens, the framework's engine puts the keyboard on the heading round that link, which
    // says the same and which Tab never comes back to.)
    await page.keyboard.press('Tab');
    await expect
      .poll(async () => {
        const { name, stop } = await on(true);
        return stop ? name : '';
      }, 'the first stop')
      .toContain('Fic Hoard');
    for (const key of ['Tab', 'Shift+Tab']) {
      const stops: string[] = [];
      for (;;) {
        await page.keyboard.press(key);
        // (The browser is told where the keyboard went a moment after the key.)
        let now = await on(false);
        await expect.poll(async () => (now = now.moved ? now : await on(false)).moved, `${key} moves on from "${stops.at(-1) ?? 'Fic Hoard'}"`).toBe(true);
        // (The next key is pressed once the page has taken this one in: pressed sooner, as only a
        // machine does, it is answered and then undone, the keyboard put back in a box it had left.)
        await takenIn(page);
        if (now.round) break;
        stops.push(now.name);
        expect(stops.length, `${key} comes round again (where it started is ${now.startIsThere ? 'still' : 'no longer'} in the page); it went on by: ${stops.slice(-40).join(' | ')}`).toBeLessThan(200);
      }
      expect(stops.length, "there is more than the app's name to stop on").toBeGreaterThan(3);
      expect(
        stops.map((name, place) => (name === '' ? `stop ${place + 1}, after "${stops[place - 1] ?? 'Fic Hoard'}"` : null)).filter(Boolean),
        `stops of ${key} that have no name`,
      ).toEqual([]);
    }
  });
}

// The words over a button come up for the keyboard, and go when it goes on. Brought back while they
// were still going, they had the framework's engine move the whole screen in the page, and a browser
// takes the keyboard off what is moved. Not every time: so, ten times. (On a phone: the places along
// the top of a wide window have no words that come up.)
test('gone on from a place in the bar and straight back to it, the keyboard is on it, and stays', async ({ page, hoard }, { project }) => {
  test.skip(project.name !== 'phone', 'a phone has the bar');
  await page.goto(hoard.origin);
  await signIn(page);
  await expect(page).toHaveTitle('Home · Fic Hoard');
  const account = place(page, 'Account');
  // (What comes up over it: the tab says its name another way.)
  const words = page.getByText('Account', { exact: true });
  await page.keyboard.press('Tab');
  await expect(page.getByRole('link', { name: 'Fic Hoard', exact: true })).toBeFocused();
  await page.keyboard.press('Shift+Tab');
  await page.evaluate(() => {
    const seen = window as unknown as { lost: number };
    seen.lost = 0;
    document.addEventListener('focusout', (left) => { if (left.relatedTarget === null) seen.lost++; });
  });
  for (let round = 0; round < 10; round++) {
    await expect(words, 'its words are up').toHaveCount(1);
    await expect(account).toBeFocused();
    await page.keyboard.press('Tab');
    await page.keyboard.press('Shift+Tab');
    await expect(account).toBeFocused();
  }
  await expect(words).toHaveCount(1);
  await expect(account).toBeFocused();
  expect(await page.evaluate(() => (window as unknown as { lost: number }).lost), 'times the keyboard was on nothing').toBe(0);
});

test('one of the reader\'s fandoms on Browse is a button to a screen reader, called by what pressing it does, and no tick box; pressed as a screen reader presses it, Browse is narrowed to that fandom', async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(`${hoard.origin}/discover/browse`);
  await signIn(page);
  await expect(said(page, 'Your fandoms:')).toBeVisible();
  // (To the framework a chip is something chosen or not, and in a browser it tells every chip
  // as a tick box: one that is only ever pressed was a tick box that is never ticked.)
  const fandoms = async () => {
    // (Every thing called "Browse …" but the page itself; the words of a name, told once more as words, are no thing.)
    const told = (await toldToScreenReaders(page)).filter((one) => /^(?!RootWebArea|StaticText|InlineTextBox)\w+: Browse /.test(one));
    return { harryPotter: told.filter((one) => one.endsWith(': Browse Harry Potter')), notButtons: told.filter((one) => !one.startsWith('button: ')) };
  };
  await expect.poll(fandoms).toEqual({ harryPotter: ['button: Browse Harry Potter'], notButtons: [] });

  await page.getByRole('button', { name: 'Browse Harry Potter' }).dispatchEvent('click');
  await expect(page.getByRole('button', { name: 'Filters (1 chosen)' })).toBeVisible();
});

test('a question that opens is, to a screen reader, an alert dialog called by what it asks, with the keyboard on it; a dialog with a title is called by its title', async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await expect(page).toHaveTitle('Your hoard · Fic Hoard');
  // (All of a card that is opened is on the screen: its last button is the one that asks.)
  await showWhole(page);
  // (Left to the framework the dialog has no name: the name it gives one, "Alert", is on
  // something inside the dialog, and the keyboard is on a dialog that is called nothing.)
  await page.getByRole('button', { name: /^More/ }).first().click();
  await page.getByRole('button', { name: /^Unhoard/ }).first().click();
  const question = page.getByRole('alertdialog', { name: 'Unhoard this fic? It leaves your hoard, and its reading log goes with it.' });
  await expect(question).toBeFocused();
  await button(page, 'Cancel').click();
  await expect(question).toHaveCount(0);

  // (One that asks for one thing to be typed: the keyboard is in its box, which is in the dialog,
  // so the dialog's name is told on the way in.)
  await button(page, 'Hoard a fic').click();
  const asks = page.getByRole('alertdialog', { name: 'Hoard a fic' });
  await expect(asks).toBeVisible();
  await expectKeyboardIn(page, 'Link to the fic');
  await expect(asks.getByRole('textbox', { name: /^Link to the fic/ })).toBeFocused();
});

test('a fic’s card is told to a screen reader from its title on: what its squares show comes after the title, as one thing in the order they are drawn, and before the next fic; what is pressed on it is named for its fic', async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await expect(page).toHaveTitle('Your hoard · Fic Hoard');
  // (Left to where each thing lies, a browser was given the squares first, one by one and down
  // their columns, and then the title: someone going from heading to heading heard each fic's
  // squares with the fic before.)
  // What the squares say, wherever among what is told: before the first fic's title, and from
  // there to the next one's. (By name: what kind of thing a browser makes of words is its own.)
  const ofSquares = /(Rated|Rating): |Work in progress|Complete work/;
  const told = async () => {
    const all = (await toldToScreenReaders(page)).filter((one) => !/^InlineTextBox: /.test(one));
    const first = all.indexOf('heading: Письма из ниоткуда');
    const next = all.indexOf('heading: رسائل لم تُرسل');
    const named = (some: string[]) => [...new Set(some.filter((one) => ofSquares.test(one)).map((one) => one.replace(/^\w+: /, '')))];
    return {
      bothTitles: first > -1 && next > first,
      beforeTheFirstTitle: named(all.slice(0, Math.max(first, 0))),
      ofTheFirstFic: named(all.slice(Math.max(first, 0), Math.max(next, 0))),
      // What is pressed on a card says which fic it is of: down the list every card has the same.
      pressedOnTheFirst: all.slice(Math.max(first, 0), Math.max(next, 0)).filter((one) => /^(link|button): (Open fic|More)/.test(one)),
    };
  };
  await expect.poll(told).toEqual({
    bothTitles: true,
    beforeTheFirstTitle: [],
    ofTheFirstFic: ['Rated: General Audiences; Work in progress'],
    pressedOnTheFirst: ['link: Open fic: Письма из ниоткуда', 'button: More for Письма из ниоткуда: mark read, summary, shelf, chapter, rating, note, tags, unhoard'],
  });
});

test('the title and the summary of a fic in another language are marked as written in that language, for a screen reader to read them out in that language’s voice; what the app says on the card is not, nor the summary of a fic in the app’s own language, nor one that has none of the letters of its fic’s language', async ({ page, hoard }) => {
  await seed(hoard);
  await page.goto(`${hoard.origin}/hoard`);
  await signIn(page);
  await expect(page).toHaveTitle('Your hoard · Fic Hoard');
  await showWhole(page);
  // The language the page says some words are in: that of the nearest thing around them that names
  // one. The last of those is the page itself, which names the app's own.
  const languageOf = (words: string) =>
    said(page, words).evaluate((thing) => {
      const named = thing.closest('[lang]');
      return named && `${named === document.documentElement ? 'the page' : 'a part of it'}: ${named.getAttribute('lang')}`;
    });
  // (A summary is under its fic's More.)
  const more = (title: string) => page.getByRole('button', { name: new RegExp(`^More for ${title}`) });
  await more('転生したら図書館の竜だった件').click();
  await expect.poll(() => languageOf('図書館に住む竜と、毎日本を借りに来る公子の話。')).toBe('a part of it: ja');
  // Its title: the heading and the link in it as they were, called by the fic's name, and the
  // language told from outside the heading. (So what pressing the link does lies in what is
  // marked: a browser has one language for all that is said of one thing.)
  const title = page.getByRole('heading', { level: 3, name: '転生したら図書館の竜だった件', exact: true });
  await expect(title).toHaveCount(1);
  await expect(title.getByRole('link', { name: '転生したら図書館の竜だった件', exact: true })).toHaveAccessibleDescription('Open the fic on its site');
  expect(await title.evaluate((heading) => [heading.getAttribute('lang'), heading.parentElement?.getAttribute('lang')])).toEqual([null, 'ja']);
  // (The same card: what the app says on it.)
  expect(await languageOf('Less for 転生したら図書館の竜だった件')).toBe('the page: en');
  await more('the kettle is always on').click();
  await expect.poll(() => languageOf('Izuku comes to the house with one bag')).toBe('the page: en');

  // A fic in Russian whose summary is in English: its title is marked, its summary is not.
  const onCardOf = (name: string, summary: string) =>
    page.evaluate(
      ({ name, summary }) => {
        const language = (thing: Element | null | undefined) => {
          const named = thing?.closest('[lang]');
          return named ? `${named === document.documentElement ? 'the page' : 'a part of it'}: ${named.getAttribute('lang')}` : 'not there';
        };
        const heading = [...document.querySelectorAll('h3')].find((one) => one.textContent === name);
        // (Its card: the nearest thing around the title that holds the summary too.)
        let card = heading?.parentElement;
        while (card && !(card.textContent ?? '').includes(summary)) card = card.parentElement;
        const words = [...(card?.querySelectorAll('flt-semantics') ?? [])].filter((one) => (one.textContent ?? '').startsWith(summary)).pop();
        return { title: language(heading), summary: language(words) };
      },
      { name, summary },
    );
  await more('Письма из ниоткуда').click();
  await expect.poll(() => onCardOf('Письма из ниоткуда', 'A summary of ordinary length')).toEqual({ title: 'a part of it: ru', summary: 'the page: en' });
});

test('a box that was typed in leaves nothing behind in the page: no form of the framework\'s, with a "Submit" and a copy of the box for a screen reader to find', async ({ page, hoard }) => {
  // (Someone who does not run the server: an account that can be deleted.)
  await hoard.as('nell');
  await page.goto(hoard.origin);
  await showWhole(page);
  await typeInto(page, 'Username', 'nell');
  await typeInto(page, 'Password', password);
  await button(page, 'Sign in').click();
  await expect(page).toHaveTitle('Home · Fic Hoard');
  // What is in the page that the app did not put there: the forms the framework makes for
  // whatever fills in forms (a browser, a password manager), and what a screen reader is told of them.
  const left = async () => ({
    forms: await page.locator('form').count(),
    told: (await toldToScreenReaders(page)).filter((told) => told === 'button: Submit'),
  });
  const nothingLeft = (when: string) => expect.poll(left, `what is left in the page ${when}`).toEqual({ forms: 0, told: [] });
  // A name and a password are for the browser to fill in and to keep: done with once signed in.
  await nothingLeft('after signing in');

  // A box that is no name and no password is nothing to fill in: no form at all.
  await place(page, 'Account').click();
  await typeInto(page, 'Name for a new token', 'my reader');
  await page.keyboard.press('Tab');
  await nothingLeft('after typing a name for a token');

  // The password asked for before an account is deleted: done with when the question is put away.
  await button(page, 'Delete my account').click();
  await typeInto(page, 'Your password', 'not it');
  await button(page, 'Cancel').click();
  await expect(said(page, 'Delete your account?')).toBeHidden();
  await nothingLeft('after not deleting the account');

  // A new password: the browser is offered it to keep once it is changed, and that is the end of it.
  await typeInto(page, 'Current password', password);
  await typeInto(page, 'New password', 'a longer password than that');
  await button(page, 'Change password').click();
  await expect(said(page, 'Password changed.')).toBeVisible();
  await nothingLeft('after changing the password');
});
