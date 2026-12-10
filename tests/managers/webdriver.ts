/**
 * A small WebDriver client (the W3C protocol that geckodriver and chromedriver
 * speak): enough to drive a real browser with a real userscript manager in it,
 * with no dependencies. Presses and keys sent this way are the browser's own
 * input, so they are "trusted" as a reader's are.
 */
import { spawn, type ChildProcess } from 'node:child_process';

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
const ELEMENT = 'element-6066-11e4-a52e-4f735466cecf';
/** The same, for a shadow tree. */
const SHADOW = 'shadow-6066-11e4-a52e-4f735466cecf';

export class Driver {
  private readonly base: string;
  private readonly proc: ChildProcess;
  private session = '';
  private bidiUrl = '';

  private constructor(base: string, proc: ChildProcess) {
    this.base = base;
    this.proc = proc;
  }

  /** Start `geckodriver` or `chromedriver` (found on PATH) and open a browser with these capabilities. */
  static async start(program: string, port: number, capabilities: object, args: string[] = [], env: Record<string, string> = {}): Promise<Driver> {
    const proc = spawn(program, [`--port=${port}`, ...args], { stdio: ['ignore', 'ignore', 'inherit'], env: { ...process.env, ...env } });
    const d = new Driver(`http://127.0.0.1:${port}`, proc);
    for (let i = 0; ; i++) {
      try {
        if ((await fetch(`${d.base}/status`)).ok) break;
      } catch { /* not up yet */ }
      if (i > 100) throw new Error(`${program} did not start`);
      await sleep(100);
    }
    // A question box the page opens (prompt) is left open for the test to answer: by default the driver
    // would dismiss it at the next command.
    // A page that never finishes loading (a manager takes over the address of a script) must not hold
    // the driver for minutes: every command after it would wait behind it.
    const made = await d.raw('POST', '/session', { capabilities: { alwaysMatch: { timeouts: { pageLoad: 10_000, script: 20_000 }, unhandledPromptBehavior: 'ignore', ...capabilities } } });
    d.session = made.sessionId;
    d.bidiUrl = typeof made.capabilities?.webSocketUrl === 'string' ? made.capabilities.webSocketUrl : '';
    return d;
  }

  /** One command over WebDriver BiDi (the session must have been opened with `webSocketUrl: true`). */
  async bidi(method: string, params: object): Promise<any> {
    if (!this.bidiUrl) throw new Error('this browser gave no BiDi address');
    const ws = new WebSocket(this.bidiUrl);
    try {
      await new Promise<void>((resolve, reject) => {
        ws.addEventListener('open', () => resolve(), { once: true });
        ws.addEventListener('error', () => reject(new Error('cannot open the BiDi connection')), { once: true });
      });
      return await new Promise((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error(`no answer to ${method} within 30 s`)), 30_000);
        ws.addEventListener('message', (ev) => {
          const msg = JSON.parse(String(ev.data));
          if (msg.id !== 1) return;
          clearTimeout(timer);
          if (msg.type === 'error') reject(new Error(`${method}: ${msg.error}: ${msg.message}`));
          else resolve(msg.result);
        });
        ws.send(JSON.stringify({ id: 1, method, params }));
      });
    } finally {
      ws.close();
    }
  }

  private async raw(method: string, path: string, body?: object): Promise<any> {
    if (process.env.TRACE) console.log(`  . ${method} ${path.replace(/^\/session\/[^/]+/, '')} ${body ? JSON.stringify(body).slice(0, 160) : ''}`);
    const res = await fetch(this.base + path, { method, headers: { 'content-type': 'application/json' }, body: body === undefined ? undefined : JSON.stringify(body), signal: AbortSignal.timeout(60_000) });
    const json = (await res.json()) as { value: any };
    if (!res.ok) throw new Error(`${method} ${path}: ${json.value?.error}: ${String(json.value?.message).split('\n')[0]}`);
    return json.value;
  }

  /** A command of the open session. */
  cmd(method: string, path: string, body?: object): Promise<any> {
    return this.raw(method, `/session/${this.session}${path}`, method === 'POST' ? body ?? {} : body);
  }

  goto(url: string): Promise<void> { return this.cmd('POST', '/url', { url }); }
  url(): Promise<string> { return this.cmd('GET', '/url'); }
  js<T>(script: string, ...args: unknown[]): Promise<T> { return this.cmd('POST', '/execute/sync', { script, args }); }
  /** A script that answers later: its last argument is the function to call with the answer. */
  jsAsync<T>(script: string, ...args: unknown[]): Promise<T> { return this.cmd('POST', '/execute/async', { script, args }); }
  tabs(): Promise<string[]> { return this.cmd('GET', '/window/handles'); }
  tab(): Promise<string> { return this.cmd('GET', '/window'); }
  toTab(handle: string): Promise<void> { return this.cmd('POST', '/window', { handle }); }
  closeTab(): Promise<void> { return this.cmd('DELETE', '/window'); }
  async screenshot(): Promise<Buffer> { return Buffer.from(await this.cmd('GET', '/screenshot'), 'base64'); }

  /** The first element matching a CSS selector, or null. */
  async find(selector: string): Promise<string | null> {
    const found = (await this.cmd('POST', '/elements', { using: 'css selector', value: selector })) as Record<string, string>[];
    return found[0]?.[ELEMENT] ?? null;
  }

  /** The first element an XPath finds, or null. (For a manager's own pages, where a test may not run script.) */
  async findXpath(xpath: string): Promise<string | null> {
    const found = (await this.cmd('POST', '/elements', { using: 'xpath', value: xpath })) as Record<string, string>[];
    return found[0]?.[ELEMENT] ?? null;
  }

  /** The words a reader sees in the first element matching the selector ('' when there is none). */
  async text(selector: string): Promise<string> {
    const el = await this.find(selector);
    return el ? await this.cmd('GET', `/element/${el}/text`) : '';
  }

  /**
   * The words a reader sees in a part of the page that is closed to the page's own scripts (a closed shadow tree: the
   * script's panel, as in use), read from outside the page, as the browser's own tools can: in the first element
   * matching `inner` in the shadow tree of the first element matching `host` ('' when there is none).
   */
  async closedText(host: string, inner: string): Promise<string> {
    const el = await this.find(host);
    if (!el) return '';
    const root = (await this.cmd('GET', `/element/${el}/shadow`)) as Record<string, string>;
    const found = (await this.cmd('POST', `/shadow/${root[SHADOW]}/elements`, { using: 'css selector', value: inner })) as Record<string, string>[];
    const first = found[0]?.[ELEMENT];
    return first ? await this.cmd('GET', `/element/${first}/text`) : '';
  }

  /** A real press on an element found earlier. */
  press(element: string): Promise<void> { return this.cmd('POST', `/element/${element}/click`); }

  /** A real press on the first element matching the selector. */
  async click(selector: string): Promise<void> {
    const el = await this.find(selector);
    if (!el) throw new Error(`nothing matches ${selector}`);
    await this.cmd('POST', `/element/${el}/click`);
  }

  /** A real press on the element a script in the page picks out (`return` it), which may be none. */
  async clickPicked(script: string): Promise<boolean> {
    const el = (await this.js<Record<string, string> | null>(script))?.[ELEMENT];
    if (!el) return false;
    await this.cmd('POST', `/element/${el}/click`);
    return true;
  }

  /** Real key presses, one after another, to whatever has the focus. */
  async keys(...keys: string[]): Promise<void> {
    const actions = keys.flatMap((value) => [{ type: 'keyDown', value }, { type: 'keyUp', value }]);
    await this.cmd('POST', '/actions', { actions: [{ type: 'key', id: 'keyboard', actions }] });
    await this.cmd('DELETE', '/actions').catch(() => {}); // refused while a question box is open
  }

  /** Keys held together (Ctrl+Enter): the first ones are held while the last is pressed. */
  async chord(...keys: string[]): Promise<void> {
    const actions = [...keys.map((value) => ({ type: 'keyDown', value })), ...keys.toReversed().map((value) => ({ type: 'keyUp', value }))];
    await this.cmd('POST', '/actions', { actions: [{ type: 'key', id: 'keyboard', actions }] });
    await this.cmd('DELETE', '/actions').catch(() => {}); // refused while a question box is open
  }

  /** A real press with the pointer at a point of the window. */
  async pressAt(x: number, y: number): Promise<void> {
    await this.cmd('POST', '/actions', { actions: [{ type: 'pointer', id: 'mouse', parameters: { pointerType: 'mouse' }, actions: [
      { type: 'pointerMove', duration: 0, x: Math.round(x), y: Math.round(y) }, { type: 'pointerDown', button: 0 }, { type: 'pointerUp', button: 0 }] }] });
    await this.cmd('DELETE', '/actions').catch(() => {}); // refused while a question box is open
  }

  /** The words of the browser's own question box (prompt, confirm), or null when none is open. */
  async asked(): Promise<string | null> {
    try {
      return await this.cmd('GET', '/alert/text');
    } catch {
      return null;
    }
  }

  /** Type into the browser's question box and accept it. */
  async answer(text: string): Promise<void> {
    await this.cmd('POST', '/alert/text', { text });
    await this.cmd('POST', '/alert/accept');
  }

  async waitFor<T>(what: string, probe: () => Promise<T | null | undefined | false>, ms = 20_000): Promise<T> {
    const end = Date.now() + ms;
    let last: unknown;
    while (Date.now() < end) {
      try {
        const got = await probe();
        if (got) return got;
      } catch (e) {
        last = e;
      }
      await sleep(250);
    }
    throw new Error(`waited ${ms / 1000} s for ${what}${last ? ` (${(last as Error).message})` : ''}`);
  }

  async quit(): Promise<void> {
    await this.raw('DELETE', `/session/${this.session}`).catch(() => {});
    this.proc.kill();
  }
}

// WebDriver's codes for the keys that are not characters (written as numbers: the characters themselves do not show in an editor).
const key = (code: number) => String.fromCharCode(code);
export const KEY = { tab: key(0xe004), enter: key(0xe007), shift: key(0xe008), control: key(0xe009), space: ' ' };
