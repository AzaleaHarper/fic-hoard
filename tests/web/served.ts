import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import { expect, test as base, type Locator, type Page } from '@playwright/test';
import { createApp } from '../../apps/server/src/app.ts';
import { openDb } from '../../apps/server/src/db.ts';
import { listen } from '../../apps/server/src/serve.ts';
import { loadWeb, type WebFiles } from '../../apps/server/src/static.ts';

export const webDir = fileURLToPath(new URL('../../apps/app/build/web', import.meta.url));
const iconDir = fileURLToPath(new URL('../../assets', import.meta.url));

export const password = 'correct horse battery';

/** A Fic Hoard server of the test's own, empty but for one account, serving the built web app. */
export interface Hoard {
  /** Where it listens, e.g. http://127.0.0.1:41873. */
  origin: string;
  /** Asks its API as the account "reader". */
  api(method: string, path: string, body?: unknown): Promise<any>;
}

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
      await use(loadWeb(webDir, iconDir));
    },
    { scope: 'worker' },
  ],

  hoard: async ({ web }, use) => {
    const server: Server = await listen(createApp({ db: openDb(':memory:'), signup: 'open', web, contact: 'mailto:keeper@example.org' }), 0, '127.0.0.1');
    const origin = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
    const ask = async (method: string, path: string, body?: unknown, token?: string) => {
      const answer = await fetch(`${origin}/v1${path}`, {
        method,
        headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
        body: body === undefined ? undefined : JSON.stringify(body),
      });
      if (!answer.ok) throw new Error(`${method} ${path}: ${answer.status} ${await answer.text()}`);
      return answer.status === 204 ? null : answer.json();
    };
    const { token } = await ask('POST', '/accounts', { username: 'reader', password });
    await use({ origin, api: (method, path, body) => ask(method, path, body, token) });
    // The browser keeps its connections open for the next request: they are closed, not waited for.
    const closed = new Promise((done) => server.close(done));
    server.closeAllConnections();
    await closed;
  },

  seen: async ({ page }, use) => {
    const seen: Seen = { requests: [], complaints: [] };
    page.on('request', (request) => seen.requests.push(request.url()));
    page.on('pageerror', (error) => seen.complaints.push(`threw: ${error.message}`));
    page.on('console', (message) => {
      if (message.type() === 'error') seen.complaints.push(`logged: ${message.text()}`);
    });
    await use(seen);
  },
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
      expression: `[...document.querySelectorAll('input, textarea')].find((field) => field.getAttribute('aria-label') === ${JSON.stringify(label)})`,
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

/** Signs in on the sign-in screen that is showing. */
export async function signIn(page: Page): Promise<void> {
  await typeInto(page, 'Username', 'reader');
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

/** One of the app's places in its navigation: a bar of tabs at the bottom of a phone, links along the top of a wide window. */
export function place(page: Page, name: string): Locator {
  return page.getByRole('tab', { name, exact: true }).or(page.getByRole('button', { name, exact: true })).first();
}
