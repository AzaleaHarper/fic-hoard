/**
 * The script that runs on story sites. On a story page it reports what the
 * page says about the story and, for stories in the reader's hoard, marks a
 * chapter read when its end has been on screen. On a listing page it tells the
 * server what is listed and marks which stories the reader already has.
 *
 * It sends titles, tags, counts and dates only. Never story text.
 */
import { siteOf } from '@fic-hoard/core';
import type { PageRead, SiteAdapter, WorkMeta } from '@fic-hoard/core';
import { parseConnectionCode } from './platform.ts';
import type { Config, Platform } from './platform.ts';
import { MARK_CSS, Panel } from './ui.ts';

const SHELF: Record<string, string> = { reading: 'Reading', to_read: 'To read', waiting: 'Waiting', finished: 'Finished', dropped: 'Dropped' };

interface Entry {
  work: { site: string; siteWorkId: string; chaptersPosted: number | null };
  status: string;
  lastChapter: number;
  newChapters: number;
}

class Server {
  private platform: Platform;
  private config: Config;

  constructor(platform: Platform, config: Config) {
    this.platform = platform;
    this.config = config;
  }

  async call(method: string, path: string, body?: unknown): Promise<any> {
    const r = await this.platform.request(method, `${this.config.server}/v1${path}`, this.config.token, body);
    if (r.status === 401) throw new Unauthorised();
    if (r.status >= 400) throw new Error(r.body?.error?.message ?? `The server answered ${r.status}.`);
    return r.body;
  }
}

class Unauthorised extends Error {}

/** How long a chapter's end must have been reachable before it counts as read. */
const DWELL_MS = 4000;

export async function start(platform: Platform, doc: Document = document, opts: { dwellMs?: number } = {}): Promise<void> {
  const url = platform.pageUrl();
  const adapter = siteOf(url);
  if (!adapter) return;
  const read = adapter.parseWorkPage(doc, url);
  const listing = read ? [] : adapter.parseListing(doc, url);
  if (!read && !listing.length) return; // nothing on this page for us

  const panel = new Panel(doc);
  const connect = () =>
    panel.ask('Paste the connection code from your Fic Hoard Account screen.', 'Connection code', 'Connect', async (value) => {
      const config = parseConnectionCode(value);
      if (!config) return panel.show('That is not a connection code. Copy it from Account, "Connect a browser".', [{ label: 'Try again', run: connect, primary: true }]);
      await platform.setConfig(config);
      void run(config);
    });
  platform.menu?.('Connect to a Fic Hoard server', connect);
  platform.menu?.('Disconnect from Fic Hoard', async () => {
    await platform.setConfig(null);
    panel.show('Disconnected. Nothing more is sent from this browser.', [{ label: 'Connect', run: connect }]);
  });

  const run = async (config: Config) => {
    const server = new Server(platform, config);
    try {
      if (read) await storyPage(server, adapter, read, doc, panel, opts.dwellMs ?? DWELL_MS);
      else await listingPage(server, adapter, listing, doc, panel);
    } catch (e) {
      if (e instanceof Unauthorised) {
        await platform.setConfig(null);
        panel.show('This browser is no longer connected to your hoard.', [{ label: 'Connect again', run: connect, primary: true }]);
      } else panel.show(`Fic Hoard could not be reached: ${(e as Error).message}`, [{ label: 'Try again', run: () => run(config) }]);
    }
  };

  const config = await platform.getConfig();
  if (config) await run(config);
  else panel.show('Track your reading here with Fic Hoard.', [{ label: 'Connect', run: connect, primary: true }]);
}

const refOf = (w: { site: string; siteWorkId: string }) => ({ site: w.site, siteWorkId: w.siteWorkId });

async function storyPage(server: Server, adapter: SiteAdapter, read: PageRead, doc: Document, panel: Panel, dwellMs: number): Promise<void> {
  const work = read.work;
  await server.call('POST', '/observations', { works: [work] });
  let entry: Entry | undefined = (await server.call('POST', '/library/lookup', { works: [refOf(work)] })).entries[0];
  // The chapter this page gets the reader to: the one shown, or the last one when the whole story is shown.
  const here = read.entireWork ? (work.chaptersPosted ?? 1) : (read.chapterIndex ?? 1);

  const describe = (e: Entry) => `${SHELF[e.status] ?? e.status} · chapter ${e.lastChapter} of ${e.work.chaptersPosted ?? '?'}`;
  const track = async () => {
    await server.call('PUT', '/library', { work: refOf(work), status: 'reading', meta: work });
    // Everything before this page counts as read; this chapter is marked when its end is reached.
    entry = await server.call('POST', '/progress', { work: refOf(work), chapter: here - 1, client: 'browser' });
    show();
    watch();
  };
  const show = () => {
    if (!entry) return panel.show('This story is not in your hoard.', [{ label: 'Track this story', run: track, primary: true }]);
    panel.show(`In your hoard: ${describe(entry)}`);
  };

  let watching = false;
  const watch = () => {
    const end = adapter.chapterEnd(doc);
    if (!end || watching || !entry) return;
    watching = true;
    const loaded = Date.now();
    const mark = async () => {
      if (!entry || here <= entry.lastChapter) return;
      const before = entry.lastChapter;
      entry = await server.call('POST', '/progress', { work: refOf(work), chapter: here, client: 'browser', meta: work });
      panel.show(`Chapter ${here} marked read. ${describe(entry!)}`, [
        { label: 'Undo', run: async () => { entry = await server.call('POST', '/progress', { work: refOf(work), chapter: before, reread: true, client: 'browser' }); panel.show(`Undone. ${describe(entry!)}`); } },
      ]);
    };
    // Checked on scroll and on a slow timer: simple, and it works wherever the page is shown
    // (a browser tab, a phone's web view), including when nothing else is triggering a redraw.
    const view = doc.defaultView!;
    let timer = 0;
    let due = 0;
    const check = () => {
      const r = end.element.getBoundingClientRect();
      const y = end.edge === 'top' ? r.top : r.bottom;
      // The end counts once it has come up into view, or been scrolled past.
      const onScreen = y < view.innerHeight && doc.visibilityState === 'visible';
      if (!onScreen) {
        due = 0; // scrolled away again before the dwell time passed
        return;
      }
      // A short chapter's end is on screen at once: give the reader time to actually read it.
      due ||= Math.max(Date.now(), loaded + dwellMs);
      if (Date.now() < due) return;
      view.clearInterval(timer);
      view.removeEventListener('scroll', check);
      void mark().catch(() => {});
    };
    view.addEventListener('scroll', check, { passive: true });
    timer = view.setInterval(check, 1000);
    check();
  };

  show();
  watch();
}

async function listingPage(server: Server, adapter: SiteAdapter, listing: WorkMeta[], doc: Document, panel: Panel): Promise<void> {
  for (let i = 0; i < listing.length; i += 100) await server.call('POST', '/observations', { works: listing.slice(i, i + 100) });
  const entries: Entry[] = (await server.call('POST', '/library/lookup', { works: listing.map(refOf) })).entries;
  const mine = new Map(entries.map((e) => [e.work.siteWorkId, e]));
  const byId = new Map(listing.map((w) => [w.siteWorkId, w]));

  const style = doc.createElement('style');
  style.textContent = MARK_CSS;
  doc.head.append(style);

  const mark = (anchor: Element, id: string) => {
    anchor.querySelector('.fichoard-mark')?.remove();
    const e = mine.get(id);
    if (e) {
      const span = doc.createElement('span');
      span.className = `fichoard-mark${e.newChapters > 0 ? ' new' : ''}`;
      span.textContent = `${SHELF[e.status] ?? e.status}${e.lastChapter > 0 ? ` · ch ${e.lastChapter}/${e.work.chaptersPosted ?? '?'}` : ''}${e.newChapters > 0 ? ` · ${e.newChapters} new` : ''}`;
      span.title = 'In your Fic Hoard';
      anchor.append(span);
      return;
    }
    const button = doc.createElement('button');
    button.type = 'button';
    button.className = 'fichoard-mark';
    button.textContent = '+ Hoard';
    button.title = 'Add to your Fic Hoard, on the To read shelf';
    button.addEventListener('click', async (ev) => {
      ev.preventDefault();
      button.disabled = true;
      try {
        mine.set(id, await server.call('PUT', '/library', { work: { site: adapter.site, siteWorkId: id }, status: 'to_read', meta: byId.get(id) }));
        mark(anchor, id);
        summarise();
      } catch (e) {
        button.disabled = false;
        panel.show(`Could not add it: ${(e as Error).message}`);
      }
    });
    anchor.append(button);
  };
  const summarise = () => panel.show(`${mine.size} of the ${listing.length} stories on this page are in your hoard.`);
  for (const { siteWorkId, anchor } of adapter.listingAnchors(doc)) mark(anchor, siteWorkId);
  summarise();
}
