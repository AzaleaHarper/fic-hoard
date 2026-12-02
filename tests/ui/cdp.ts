/**
 * A small Chrome DevTools Protocol client: enough to drive a page, with no
 * dependencies. It talks to any Chromium started with --remote-debugging-port,
 * always inside a throwaway browser context, so the browser's own profile
 * (cookies, sign-ins) is never read or changed.
 */

interface Pending {
  resolve: (v: any) => void;
  reject: (e: Error) => void;
}

export class Browser {
  private ws!: WebSocket;
  private nextId = 0;
  private pending = new Map<number, Pending>();
  private listeners = new Map<string, ((params: any) => void)[]>();
  private contextId = '';

  static async connect(cdpUrl: string): Promise<Browser> {
    const version = (await (await fetch(`${cdpUrl}/json/version`)).json()) as { webSocketDebuggerUrl: string };
    // The browser reports its own idea of its address; keep the host we were given.
    const wsUrl = new URL(version.webSocketDebuggerUrl);
    const given = new URL(cdpUrl);
    wsUrl.host = given.host;
    const b = new Browser();
    b.ws = new WebSocket(wsUrl);
    await new Promise<void>((resolve, reject) => {
      b.ws.addEventListener('open', () => resolve(), { once: true });
      b.ws.addEventListener('error', () => reject(new Error(`cannot reach a browser at ${cdpUrl}`)), { once: true });
    });
    b.ws.addEventListener('message', (ev) => b.onMessage(JSON.parse(String(ev.data))));
    b.contextId = (await b.send('Target.createBrowserContext', { disposeOnDetach: true })).browserContextId;
    return b;
  }

  private onMessage(msg: any): void {
    if (msg.id !== undefined) {
      const p = this.pending.get(msg.id);
      this.pending.delete(msg.id);
      if (!p) return;
      if (msg.error) p.reject(new Error(msg.error.message));
      else p.resolve(msg.result);
      return;
    }
    for (const fn of this.listeners.get(`${msg.sessionId ?? ''}:${msg.method}`) ?? []) fn(msg.params);
  }

  send(method: string, params: object = {}, sessionId?: string): Promise<any> {
    const id = ++this.nextId;
    this.ws.send(JSON.stringify({ id, method, params, ...(sessionId ? { sessionId } : {}) }));
    return new Promise((resolve, reject) => {
      // A browser that stops answering must fail the run, not hang it.
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error(`the browser did not answer ${method} within 30 s`));
      }, 30_000);
      this.pending.set(id, { resolve: (v) => { clearTimeout(timer); resolve(v); }, reject: (e) => { clearTimeout(timer); reject(e); } });
    });
  }

  on(sessionId: string, method: string, fn: (params: any) => void): void {
    const key = `${sessionId}:${method}`;
    this.listeners.set(key, [...(this.listeners.get(key) ?? []), fn]);
  }

  async newPage(): Promise<Page> {
    const { targetId } = await this.send('Target.createTarget', { url: 'about:blank', browserContextId: this.contextId });
    const { sessionId } = await this.send('Target.attachToTarget', { targetId, flatten: true });
    const page = new Page(this, sessionId);
    await page.init();
    return page;
  }

  async close(): Promise<void> {
    await this.send('Target.disposeBrowserContext', { browserContextId: this.contextId }).catch(() => {});
    this.ws.close();
  }
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export class Page {
  /** Uncaught exceptions and console errors seen since the page was created. */
  errors: string[] = [];
  /** The text of every confirmation the page has asked. */
  dialogs: string[] = [];
  private browser: Browser;
  private session: string;

  constructor(browser: Browser, session: string) {
    this.browser = browser;
    this.session = session;
  }

  private cmd(method: string, params: object = {}): Promise<any> {
    return this.browser.send(method, params, this.session);
  }

  async init(): Promise<void> {
    await this.cmd('Page.enable');
    await this.cmd('Runtime.enable');
    await this.cmd('Log.enable');
    this.browser.on(this.session, 'Runtime.exceptionThrown', (p) => this.errors.push(`exception: ${p.exceptionDetails?.exception?.description ?? p.exceptionDetails?.text}`));
    this.browser.on(this.session, 'Runtime.consoleAPICalled', (p) => {
      if (p.type === 'error') this.errors.push(`console.error: ${p.args.map((a: any) => a.value ?? a.description).join(' ')}`);
    });
    // Confirmations ("Delete this account?") are answered yes, and remembered for the test to check.
    this.browser.on(this.session, 'Page.javascriptDialogOpening', (p) => {
      this.dialogs.push(p.message);
      void this.cmd('Page.handleJavaScriptDialog', { accept: true });
    });
    this.browser.on(this.session, 'Log.entryAdded', (p) => {
      // Refused requests (wrong password, bad invite) are part of the tests; script and security errors are not.
      if (p.entry.level === 'error' && p.entry.source !== 'network') this.errors.push(`${p.entry.source}: ${p.entry.text} ${p.entry.url ?? ''}`);
    });
  }

  /** The screen this page is pretending to have. */
  size = { width: 1280, height: 800, mobile: false };

  async viewport(width: number, height: number, mobile: boolean): Promise<void> {
    this.size = { width, height, mobile };
    await this.cmd('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: mobile ? 2 : 1, mobile });
  }

  async colourScheme(scheme: 'light' | 'dark'): Promise<void> {
    await this.cmd('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: scheme }] });
  }

  async goto(url: string): Promise<void> {
    const loaded = new Promise<void>((resolve) => this.browser.on(this.session, 'Page.loadEventFired', () => resolve()));
    await this.cmd('Page.navigate', { url });
    await Promise.race([loaded, sleep(10_000)]);
    await this.settle();
  }

  /** Evaluate an expression in the page and return its (JSON-serialisable) value. */
  async eval<T = unknown>(expression: string): Promise<T> {
    const r = await this.cmd('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
    if (r.exceptionDetails) throw new Error(`in page: ${r.exceptionDetails.exception?.description ?? r.exceptionDetails.text}`);
    return r.result.value as T;
  }

  /** Wait until the page stops changing (two identical snapshots of its text and size). */
  async settle(timeoutMs = 4000): Promise<void> {
    let last = '';
    for (const start = Date.now(); Date.now() - start < timeoutMs; ) {
      await sleep(120);
      const now = await this.eval<string>('document.body ? document.body.innerText.length + ":" + document.body.scrollHeight + ":" + document.querySelectorAll("*").length : ""');
      if (now && now === last) return;
      last = now;
    }
  }

  async waitFor(expression: string, what: string, timeoutMs = 5000): Promise<void> {
    for (const start = Date.now(); Date.now() - start < timeoutMs; ) {
      if (await this.eval<boolean>(`Boolean(${expression})`)) return;
      await sleep(100);
    }
    throw new Error(`timed out waiting for: ${what}`);
  }

  text(): Promise<string> {
    return this.eval('document.body.innerText');
  }

  path(): Promise<string> {
    return this.eval('location.pathname + location.search');
  }

  /** Click the first visible element of `tag` whose text starts with `text`. */
  async click(text: string, tag = 'button'): Promise<void> {
    const ok = await this.eval<boolean>(
      `(() => { const e = [...document.querySelectorAll(${JSON.stringify(tag)})].find((e) => e.getClientRects().length && e.textContent.trim().startsWith(${JSON.stringify(text)})); if (!e) return false; e.click(); return true; })()`,
    );
    if (!ok) throw new Error(`nothing to click: <${tag}> starting with "${text}"`);
    await this.settle();
  }

  /** Type into the element matching `selector`, as a person would (real input events). */
  async type(selector: string, value: string): Promise<void> {
    const ok = await this.eval<boolean>(`(() => { const e = document.querySelector(${JSON.stringify(selector)}); if (!e) return false; e.focus(); e.select?.(); return true; })()`);
    if (!ok) throw new Error(`nothing to type into: ${selector}`);
    await this.cmd('Input.insertText', { text: value });
    await this.settle(1500);
  }

  /** Press at a point of the page as a finger or mouse does: the page sees a real (trusted) click. */
  async tapAt(x: number, y: number): Promise<void> {
    for (const type of ['mousePressed', 'mouseReleased']) await this.cmd('Input.dispatchMouseEvent', { type, x, y, button: 'left', clickCount: 1 });
    await this.settle();
  }

  /** Press the first visible element matching `selector`, for real. */
  async tap(selector: string): Promise<void> {
    const at = await this.eval<{ x: number; y: number } | null>(`(() => { const e = [...document.querySelectorAll(${JSON.stringify(selector)})].find((e) => e.getClientRects().length); if (!e) return null; e.scrollIntoView({ block: 'center' }); const r = e.getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2 }; })()`);
    if (!at) throw new Error(`nothing to press: ${selector}`);
    await this.tapAt(at.x, at.y);
  }

  /** Cut this tab off from the network, or put it back: what a phone in a tunnel does to the app. */
  async offline(off: boolean): Promise<void> {
    await this.cmd('Network.enable');
    await this.cmd('Network.emulateNetworkConditions', { offline: off, latency: 0, downloadThroughput: -1, uploadThroughput: -1 });
  }

  /** Make this the tab on screen: a browser does not lay out or scroll-track a background tab. */
  async front(): Promise<void> {
    await this.cmd('Page.bringToFront');
  }

  /** Type into whatever has the focus. */
  async insertText(text: string): Promise<void> {
    await this.cmd('Input.insertText', { text });
    await this.settle(1500);
  }

  /** Click the first visible element matching a CSS selector. */
  async clickSelector(selector: string): Promise<void> {
    const ok = await this.eval<boolean>(`(() => { const e = [...document.querySelectorAll(${JSON.stringify(selector)})].find((e) => e.getClientRects().length); if (!e) return false; e.click(); return true; })()`);
    if (!ok) throw new Error(`nothing to click: ${selector}`);
    await this.settle();
  }

  /** Choose an option in the first visible <select> whose <label> reads `label`. */
  async choose(label: string, value: string): Promise<void> {
    const ok = await this.eval<boolean>(
      `(() => { for (const l of document.querySelectorAll('label')) { const s = l.textContent.trim() === ${JSON.stringify(label)} && document.getElementById(l.htmlFor); if (s && s.getClientRects().length) { s.value = ${JSON.stringify(value)}; s.dispatchEvent(new Event('change', { bubbles: true })); return true; } } return false; })()`,
    );
    if (!ok) throw new Error(`no visible select labelled "${label}"`);
    await this.settle(1500);
  }

  async screenshot(): Promise<Buffer> {
    // A tab in the background is not painted, and a screenshot of it never returns.
    await this.cmd('Page.bringToFront');
    // Picture the whole page by making the screen as tall as the page, so that anything
    // fixed to the screen (the bottom navigation) is drawn where it belongs, once.
    const { width, height, mobile } = this.size;
    const full = Math.min(8000, Math.max(height, await this.eval<number>('document.documentElement.scrollHeight')));
    const metrics = { width, deviceScaleFactor: mobile ? 2 : 1, mobile };
    await this.cmd('Emulation.setDeviceMetricsOverride', { ...metrics, height: full });
    await sleep(150);
    const { data } = await this.cmd('Page.captureScreenshot', { format: 'png' });
    await this.cmd('Emulation.setDeviceMetricsOverride', { ...metrics, height });
    return Buffer.from(data, 'base64');
  }
}
