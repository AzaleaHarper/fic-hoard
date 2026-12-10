import { expect, test as base, type Locator, type Page } from '@playwright/test';
import type { WebFiles } from '../../apps/server/src/static.ts';
import { type Hoard, reader, readWeb, startHoard } from '../env/hoard.ts';

export type { Hoard };
export const password = reader.password;

/** Everything the page did that a test may want to hold it to. */
export interface Seen {
  /** The address of every request the page made. */
  requests: string[];
  /** Errors the page logged or threw, and anything its content policy refused. */
  complaints: string[];
}

export const test = base.extend<{ hoard: Hoard; seen: Seen }, { web: WebFiles }>({
  // Read (and compressed) once for all the tests of a worker: the files are the same for each.
  web: [
    async ({}, use) => {
      await use(readWeb());
    },
    { scope: 'worker' },
  ],

  // The test environment (tests/env), one for each test: nothing a test did is there for the next.
  hoard: async ({ web }, use) => {
    const hoard = await startHoard({ web });
    await use(hoard);
    await hoard.close();
  },

  // Kept for every test, asked for or not: whatever a test is about, nothing in the page may
  // have thrown, and nothing may have been logged as an error, by the time it ends.
  seen: [
    async ({ page }, use) => {
      const seen: Seen = { requests: [], complaints: [] };
      page.on('request', (request) => seen.requests.push(request.url()));
      page.on('pageerror', (error) => seen.complaints.push(`threw: ${error.message}`));
      page.on('console', (message) => {
        // (Not the browser's own note that a request was refused: the server refusing one, a
        // sign-in that has ended say, is what some tests are about, and the app answers it.)
        if (message.type() === 'error' && !message.text().startsWith('Failed to load resource:')) seen.complaints.push(`logged: ${message.text()}`);
      });
      await use(seen);
      expect(seen.complaints, 'what the page threw or logged as an error').toEqual([]);
    },
    { auto: true },
  ],
});

export { expect };

/**
 * What the app says on the page. Flutter draws on a canvas; what it says is in the page as its
 * accessibility tree, which is what these tests read and press: the same tree a screen reader has.
 */
export function said(page: Page, text: string): Locator {
  return page.locator('flt-semantics').filter({ hasText: text }).or(page.getByLabel(text)).last();
}

export function button(page: Page, name: string): Locator {
  return page.getByRole('button', { name, exact: true });
}

/**
 * True once the app's engine listens to the field called `label` for typing. A field on the page is
 * only a mark of where a field is drawn until the app takes it as the one being typed into: then
 * the engine starts listening to it, and stops when the reader moves on. The browser is asked for
 * the listeners themselves (the developer-tools protocol): what is typed before that is lost.
 */
async function takesTyping(page: Page, label: string): Promise<boolean> {
  const tools = await page.context().newCDPSession(page);
  try {
    const { result } = await tools.send('Runtime.evaluate', {
      // (A field with a hint is called by both once it is the one typed into: its name, then the hint on a line of its own.)
      expression: `[...document.querySelectorAll('input, textarea')].find((field) => (field.getAttribute('aria-label') ?? '').split('\\n')[0] === ${JSON.stringify(label)})`,
    });
    if (!result.objectId) return false;
    const { listeners } = await tools.send('DOMDebugger.getEventListeners', { objectId: result.objectId });
    return listeners.some((listener) => listener.type === 'input');
  } finally {
    await tools.detach();
  }
}

/** Types into the field called `label` as a person does: once the field has the keyboard. */
export async function typeInto(page: Page, label: string, text: string): Promise<void> {
  const field = page.getByLabel(label, { exact: true });
  await field.click();
  await expect.poll(() => takesTyping(page, label), `the app takes typing into "${label}"`).toBe(true);
  await page.keyboard.insertText(text);
  await expect(field).toHaveValue(text);
}

/**
 * Waits until the keyboard is in the field called `label`, to the browser and to the app alike:
 * the browser has it as the one being typed into, and the app's engine listens to it. (The app
 * draws a field as having the keyboard on its own say; these are what make typing arrive.)
 */
export async function expectKeyboardIn(page: Page, label: string): Promise<void> {
  await expect(page.getByRole('textbox', { name: new RegExp(`^${label.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}`) })).toBeFocused();
  await expect.poll(() => takesTyping(page, label), `the app takes typing into "${label}"`).toBe(true);
}

/** Presses the field called `label`, as a mouse does, and waits until the keyboard is in it. */
export async function pressInto(page: Page, label: string): Promise<void> {
  await page.getByRole('textbox', { name: new RegExp(`^${label.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}`) }).click();
  await expectKeyboardIn(page, label);
}

/**
 * Checks that the field called `label` holds `text`, by pressing into it: what the app itself put
 * into a field (not what was typed there) is in the page only once the field has had the keyboard.
 * Until then the framework's engine leaves the page's own box empty, which is what a screen reader
 * is told too (flutter/flutter#194548, open as of Flutter 3.50).
 */
export async function holds(page: Page, label: string, text: string): Promise<void> {
  await pressInto(page, label);
  await expect(page.getByLabel(label, { exact: true })).toHaveValue(text);
}

/**
 * Types into the field called `label` key by key, as a keyboard does: every key goes through the
 * app, which may have another use for it. Waits until a field on the page holds what was typed.
 */
export async function typeKeysInto(page: Page, label: string, text: string): Promise<void> {
  await page.getByLabel(label, { exact: true }).click();
  await expect.poll(() => takesTyping(page, label), `the app takes typing into "${label}"`).toBe(true);
  await page.keyboard.type(text);
  await expect
    .poll(() => page.locator('input, textarea').evaluateAll((fields) => fields.map((field) => (field as HTMLInputElement).value)), `"${text}" is in a field`)
    .toContain(text);
}

/**
 * What the browser itself tells a screen reader is on the page: each thing's role and name, from
 * the browser's own accessibility tree (the developer-tools protocol), in the order a screen
 * reader goes through them: the tree walked from its top (the list the browser gives is in no
 * order of its own, and what one thing is said to own is under it only in the tree). Not what the
 * page's markup says: a browser leaves out what its rules say cannot be there (whatever is inside
 * a progress bar, say), and the locators above would still find it.
 */
export async function toldToScreenReaders(page: Page): Promise<string[]> {
  const tools = await page.context().newCDPSession(page);
  try {
    const { nodes } = await tools.send('Accessibility.getFullAXTree');
    const byId = new Map(nodes.map((node) => [node.nodeId, node]));
    const told: string[] = [];
    const walk = (id: string) => {
      const node = byId.get(id);
      if (!node) return;
      if (!node.ignored && typeof node.name?.value === 'string' && node.name.value !== '') told.push(`${node.role?.value}: ${node.name.value}`);
      for (const child of node.childIds ?? []) walk(child);
    };
    for (const node of nodes) if (!node.parentId) walk(node.nodeId);
    return told;
  } finally {
    await tools.detach();
  }
}

/**
 * Keeps what the app says to a screen reader in passing (a count that changed, a list that came):
 * the browser is given such words in a part of the page made for them, for a moment each. Called
 * before the page is opened; {@link heard} then gives what was said.
 */
export async function listenIn(page: Page): Promise<void> {
  await page.addInitScript(() => {
    const said: string[] = ((window as unknown as { saidInPassing: string[] }).saidInPassing = []);
    const watched = new WeakSet<Element>();
    const look = () => {
      for (const place of document.querySelectorAll('flt-announcement-polite, flt-announcement-assertive')) {
        if (watched.has(place)) continue;
        watched.add(place);
        new MutationObserver(() => {
          // (The same words twice in a row are told apart by a space that does not show.)
          const words = (place.textContent ?? '').replace(/\u00a0/g, '').trim();
          if (words) said.push(words);
        }).observe(place, { childList: true, characterData: true, subtree: true });
      }
    };
    new MutationObserver(look).observe(document, { childList: true, subtree: true });
  });
}

/** What the app has said to a screen reader in passing since this was last asked ({@link listenIn}). */
export function heard(page: Page): Promise<string[]> {
  return page.evaluate(() => (window as unknown as { saidInPassing: string[] }).saidInPassing.splice(0));
}

/** Signs in on the sign-in screen that is showing. */
export async function signIn(page: Page): Promise<void> {
  await typeInto(page, 'Username', reader.username);
  await typeInto(page, 'Password', password);
  await button(page, 'Sign in').click();
}

/**
 * Makes the page tall enough to hold a whole screen of the app. The app draws (and says) only what
 * is on screen and a little beyond: what is further down a long screen is not in the page at all
 * until it is scrolled to.
 */
export async function showWhole(page: Page): Promise<void> {
  await page.setViewportSize({ width: page.viewportSize()!.width, height: 4000 });
}

/**
 * Waits until the page has taken in what was just done to it. When the browser's own idea of where
 * the keyboard is changes, the framework's engine puts a little of its bookkeeping off, by a timer
 * of no length: it tells the app that the keyboard has come to a box to type into, and it takes
 * the keyboard from a box that was left. A hand is never quicker than that. A machine is, and what
 * it does next is then answered and undone by the late bookkeeping (the keyboard put back in the
 * box it had left, or taken from the box it was just given). So the page is asked to run a timer
 * of its own, which comes after the engine's: no wait by the clock, however slow the machine.
 */
export async function takenIn(page: Page): Promise<void> {
  await page.evaluate(() => new Promise<void>((done) => setTimeout(done, 0)));
}

/** One of the app's places in its navigation: a bar of tabs at the bottom of a phone, links along the top of a wide window. */
export function place(page: Page, name: string): Locator {
  return page.getByRole('tab', { name, exact: true }).or(page.getByRole('link', { name, exact: true })).first();
}
