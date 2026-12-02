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
  /** Requests this page has sent and not yet had the end of, as the browser reports them. */
  private inFlight = new Map<string, { what: string; loader: string }>();
  private whenQuiet: (() => void)[] = [];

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
    // The browser says when each request starts and ends: `settle` waits on that, not on a guess.
    await this.cmd('Network.enable');
    this.browser.on(this.session, 'Network.requestWillBeSent', (p) => {
      // Not what stays open by design, and not what the page hands itself (a file made in the page
      // and saved as a download is a "request" for a blob: address that the browser never reports the end of).
      if (p.type !== 'EventSource' && p.type !== 'WebSocket' && !/^(blob|data):/.test(p.request.url)) this.inFlight.set(p.requestId, { what: `${p.request.method} ${p.request.url}`, loader: p.loaderId });
    });
    // Chrome does not report the end of every request made by a script (seen: answers to `fetch`
    // that arrive, are read by the page, and never get a "finished"). For those the answer's
    // arrival is the last word from the browser, and the app's own mark (`data-busy`, see `settle`)
    // covers the reading of it.
    this.browser.on(this.session, 'Network.responseReceived', (p) => {
      if (p.type === 'Fetch' || p.type === 'XHR') ended(p);
    });
    const ended = (p: any) => {
      this.inFlight.delete(p.requestId);
      if (this.inFlight.size === 0) for (const tell of this.whenQuiet.splice(0)) tell();
    };
    // Leaving a page cuts off what it was still waiting for, and the browser does not always say so:
    // once another document is in the tab, whatever the one before had asked for is over.
    this.browser.on(this.session, 'Page.frameNavigated', (p) => {
      if (p.frame.parentId) return;
      for (const [id, r] of this.inFlight) if (r.loader !== p.frame.loaderId) this.inFlight.delete(id);
      if (this.inFlight.size === 0) for (const tell of this.whenQuiet.splice(0)) tell();
    });
    this.browser.on(this.session, 'Network.loadingFinished', ended);
    this.browser.on(this.session, 'Network.loadingFailed', ended);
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

  /** Wait until no request of this page is in flight, or until `deadline`. */
  private quiet(deadline: number): Promise<void> {
    if (this.inFlight.size === 0) return Promise.resolve();
    return new Promise((resolve) => {
      const timer = setTimeout(resolve, Math.max(0, deadline - Date.now()));
      this.whenQuiet.push(() => { clearTimeout(timer); resolve(); });
    });
  }

  /**
   * Wait until the page has finished what it was doing: every request it sent has ended (the
   * browser reports each one), the app no longer says it awaits the server (`data-busy` on its
   * root element), the page has had two turns to act on the answers, and nothing it shows
   * changed over those turns. No step of this waits a set time; `timeoutMs` only
   * bounds the whole.
   */
  async settle(timeoutMs = 4000): Promise<void> {
    const deadline = Date.now() + timeoutMs;
    // Two turns of the page's own task queue (not a timer: a background tab's timers are slowed), then what it shows.
    const look = `new Promise((done) => { const turn = new MessageChannel(); let turns = 0; turn.port1.onmessage = () => { if (++turns < 2) turn.port2.postMessage(0); else done(document.body && !document.documentElement.hasAttribute("data-busy") ? document.body.innerText.length + ":" + document.body.scrollHeight + ":" + document.querySelectorAll("*").length : ""); }; turn.port2.postMessage(0); })`;
    let last = '';
    while (Date.now() < deadline) {
      await this.quiet(deadline);
      // A page that is being replaced cannot answer: look again at the one that replaces it.
      const now = await this.eval<string>(look).catch(() => '');
      if (now && now === last && this.inFlight.size === 0) return;
      last = now;
    }
    // Giving up is said aloud: a request that never ends would otherwise only make every step slow.
    if (this.inFlight.size) console.error(`note: the page had not settled after ${timeoutMs} ms; still in flight: ${[...this.inFlight.values()].slice(0, 5).map((r) => r.what).join(', ')}`);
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

  /**
   * A picture of the whole page, or with `whole` false of the screen as it stands. (Picturing the
   * whole page shows the page all of itself for a moment, the end of a chapter included: not
   * for a step where what is on screen matters.)
   */
  async screenshot(whole = true): Promise<Buffer> {
    // A tab in the background is not painted, and a screenshot of it never returns.
    await this.cmd('Page.bringToFront');
    if (!whole) return Buffer.from((await this.cmd('Page.captureScreenshot', { format: 'png' })).data, 'base64');
    // Picture the whole page by making the screen as tall as the page, so that anything
    // fixed to the screen (the bottom navigation) is drawn where it belongs, once.
    const { width, height, mobile } = this.size;
    const full = Math.min(8000, Math.max(height, await this.eval<number>('document.documentElement.scrollHeight')));
    const metrics = { width, deviceScaleFactor: mobile ? 2 : 1, mobile };
    await this.cmd('Emulation.setDeviceMetricsOverride', { ...metrics, height: full });
    // The page has taken the new height once it says so and has drawn two frames at it.
    await this.waitFor(`innerHeight === ${full}`, 'the page to take its full height', 3000).catch(() => {});
    await this.eval('new Promise((done) => { const bound = setTimeout(() => done(0), 1000); requestAnimationFrame(() => requestAnimationFrame(() => { clearTimeout(bound); done(1); })); })');
    const { data } = await this.cmd('Page.captureScreenshot', { format: 'png' });
    await this.cmd('Emulation.setDeviceMetricsOverride', { ...metrics, height });
    return Buffer.from(data, 'base64');
  }
}
