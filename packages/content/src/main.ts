/**
 * The script that runs on fic sites. On a fic page it reports what the
 * page says about the fic and, for fics in the reader's hoard, marks a
 * chapter read when its end has been on screen. On a listing page it tells the
 * server what is listed and marks which fics the reader already has.
 *
 * It sends what describes a fic: titles, tags, counts, dates and the author's
 * summary. Never fic text.
 */
import { siteOf } from '@fic-hoard/core';
import type { PageRead, SiteAdapter, WorkMeta } from '@fic-hoard/core';
import { goTo, through } from './place.ts';
import { parseConnectionCode } from './platform.ts';
import type { Config, Platform } from './platform.ts';
import { MARK_CSS, Panel } from './ui.ts';
import { SHELF } from './words.ts';

interface Entry {
  work: { site: string; siteWorkId: string; chaptersPosted: number | null; complete?: boolean };
  status: string;
  lastChapter: number;
  newChapters: number;
  /** Where the reader stopped inside a chapter not yet read: see docs/API.md. */
  place?: { chapter: number; fraction: number } | null;
}

/** What runs for one connection. Ended when the browser is disconnected: nothing is sent after that. */
class Session {
  live = true;
  private stops: (() => void)[] = [];
  onEnd(stop: () => void): void {
    this.stops.push(stop);
  }
  end(): void {
    this.live = false;
    for (const stop of this.stops.splice(0)) stop();
  }
}

class Server {
  private platform: Platform;
  private config: Config;
  private session: Session;

  constructor(platform: Platform, config: Config, session: Session) {
    this.platform = platform;
    this.config = config;
    this.session = session;
  }

  async call(method: string, path: string, body?: unknown): Promise<any> {
    if (!this.session.live) throw new Error('this browser is disconnected from your hoard');
    const r = await this.platform.request(method, `${this.config.server}/v1${path}`, this.config.token, body);
    if (r.status === 401) throw new Unauthorised('this browser is no longer connected to your hoard');
    if (r.status >= 400) throw new Error(r.body?.error?.message ?? `the server answered ${r.status}`);
    return r.body;
  }
}

class Unauthorised extends Error {}

/** How long a chapter's end must have been reachable before it counts as read. */
const DWELL_MS = 4000;
/** How long to wait before trying again to mark a chapter the server could not be told about. */
const RETRY_MS = 30_000;
/** How long the page must have stood still before where it stands is worth remembering. */
const STILL_MS = 2000;

interface Told {
  /** For an action behind a button: a connection that has been withdrawn is said, once, in its own words. */
  guarded(run: () => Promise<void>): () => Promise<void>;
  session: Session;
}

export async function start(platform: Platform, doc: Document = document, opts: { dwellMs?: number; retryMs?: number; stillMs?: number; open?: boolean } = {}): Promise<void> {
  const url = platform.pageUrl();
  const adapter = siteOf(url);
  if (!adapter) return;
  // A chapter list that was opened for one chapter: go on to that chapter.
  const onward = adapter.forward?.(doc, url);
  if (onward) return platform.leave(onward);
  const read = adapter.parseWorkPage(doc, url);
  const listing = read ? [] : adapter.parseListing(doc, url);
  if (!read && !listing.length) return; // nothing on this page for us

  const panel = new Panel(doc, opts.open);
  let session: Session | null = null;
  const connect = async () => {
    const value = await platform.askCode('Paste the connection code from your Fic Hoard Account screen ("Create connection code").');
    if (value === null || !value.trim()) return; // they changed their mind: everything stays as it was
    const config = parseConnectionCode(value);
    if (!config) return panel.show('That is not a connection code. Copy it from your Fic Hoard Account screen: "Create connection code".', [{ label: 'Try again', run: connect, primary: true }]);
    await platform.setConfig(config);
    void run(config);
  };
  platform.menu?.('Connect to a Fic Hoard server', () => void connect());
  platform.menu?.('Disconnect from Fic Hoard', async () => {
    session?.end();
    session = null;
    await platform.setConfig(null);
    panel.show('Disconnected. Nothing more is sent from this browser.', [{ label: 'Connect', run: connect }]);
  });

  const run = async (config: Config) => {
    session?.end();
    const mine = (session = new Session());
    const server = new Server(platform, config, mine);
    const withdrawn = async () => {
      mine.end();
      await platform.setConfig(null);
      panel.show('This browser is no longer connected to your hoard.', [{ label: 'Connect again', run: connect, primary: true }]);
    };
    const told: Told = {
      session: mine,
      guarded: (action) => async () => {
        try {
          await action();
        } catch (e) {
          if (!(e instanceof Unauthorised)) throw e;
          await withdrawn();
        }
      },
    };
    try {
      if (read) await storyPage(server, adapter, read, url, doc, panel, told, opts.dwellMs ?? DWELL_MS, opts.retryMs ?? RETRY_MS, opts.stillMs ?? STILL_MS);
      else await listingPage(server, adapter, listing, doc, panel, told, adapter.nextPage?.(doc, url) ?? null, (to) => platform.leave(to));
    } catch (e) {
      if (!mine.live) return;
      if (e instanceof Unauthorised) await withdrawn();
      else panel.show(`Fic Hoard could not be reached: ${(e as Error).message}.`, [{ label: 'Try again', run: () => run(config) }]);
    }
  };

  const config = await platform.getConfig();
  if (config) await run(config);
  else panel.show('Track your reading here with Fic Hoard.', [{ label: 'Connect', run: connect, primary: true }]);
}

const refOf = (w: { site: string; siteWorkId: string }) => ({ site: w.site, siteWorkId: w.siteWorkId });

async function storyPage(server: Server, adapter: SiteAdapter, read: PageRead, url: string, doc: Document, panel: Panel, told: Told, dwellMs: number, retryMs: number, stillMs: number): Promise<void> {
  const work = read.work;
  await server.call('POST', '/observations', { works: [work] });
  let entry: Entry | undefined = (await server.call('POST', '/library/lookup', { works: [refOf(work)] })).entries[0];
  // The chapter this page gets the reader to: the one shown, or the last one when the whole fic is shown.
  const here = read.entireWork ? (work.chaptersPosted ?? 1) : (read.chapterIndex ?? 1);

  const describe = (e: Entry) => `${SHELF[e.status] ?? e.status} · chapter ${e.lastChapter} of ${e.work.chaptersPosted ?? '?'}${e.work.complete === false && e.work.chaptersPosted ? ' so far' : ''}`;
  const track = told.guarded(async () => {
    await server.call('PUT', '/library', { work: refOf(work), status: 'reading', meta: work });
    // Everything before this page counts as read; this chapter is marked when its end is reached.
    entry = await server.call('POST', '/progress', { work: refOf(work), chapter: here - 1, client: 'browser' });
    show();
    watch();
    place();
  });
  const show = () => {
    if (!entry) return panel.show('Unhoarded: this fic is not in your hoard.', [{ label: 'Hoard it', run: track, primary: true }]);
    panel.show(`Hoarded: ${describe(entry)}`);
  };

  let watching = false;
  const watch = () => {
    const end = adapter.chapterEnd(doc);
    if (!end || watching || !entry || here <= entry.lastChapter) return;
    watching = true;
    const loaded = Date.now();
    const view = doc.defaultView!;
    let timer = 0;
    let due = 0;
    let busy = false;
    let notBefore = 0;
    const stop = () => {
      view.clearInterval(timer);
      view.removeEventListener('scroll', check);
    };
    const mark = async () => {
      if (busy || !entry || !told.session.live) return;
      busy = true;
      try {
        const before = entry.lastChapter;
        if (here > before) {
          entry = await server.call('POST', '/progress', { work: refOf(work), chapter: here, client: 'browser', meta: work });
          panel.show(`Chapter ${here} marked read. ${describe(entry!)}`, [
            { label: 'Undo', run: told.guarded(async () => { entry = await server.call('POST', '/progress', { work: refOf(work), chapter: before, reread: true, client: 'browser' }); panel.show(`Undone. ${describe(entry!)}`); }) },
          ]);
        }
        stop();
      } catch (e) {
        // The watch stays on: it is tried again after a while, and at once if the reader asks.
        notBefore = Date.now() + retryMs;
        if (e instanceof Unauthorised) await told.guarded(async () => { throw e; })();
        else if (told.session.live) panel.show(`Chapter ${here} could not be marked read: ${(e as Error).message}. It will be tried again shortly.`, [{ label: 'Try now', run: async () => { notBefore = 0; await mark(); }, primary: true }]);
      } finally {
        busy = false;
      }
    };
    // Checked on scroll and on a slow timer: simple, and it works wherever the page is shown
    // (a browser tab, a phone's web view), including when nothing else is triggering a redraw.
    const check = () => {
      const r = end.element.getBoundingClientRect();
      const y = end.edge === 'top' ? r.top : r.bottom;
      // The end counts once it has come up into view, or been scrolled past. Something that is
      // not drawn at all (a site skin can hide anything) sits nowhere: it has not been reached.
      const drawn = r.width > 0 || r.height > 0 || end.element.getClientRects().length > 0;
      const onScreen = drawn && y < view.innerHeight && doc.visibilityState === 'visible';
      if (!onScreen) {
        due = 0; // scrolled away again before the dwell time passed
        return;
      }
      // A short chapter's end is on screen at once: give the reader time to actually read it.
      due ||= Math.max(Date.now(), loaded + dwellMs);
      if (Date.now() < due || Date.now() < notBefore) return;
      void mark();
    };
    told.session.onEnd(stop);
    view.addEventListener('scroll', check, { passive: true });
    timer = view.setInterval(check, 1000);
    check();
  };

  // Where the reader stopped inside this chapter: the page comes back to it, and wherever the page
  // comes to rest is told to the server, for the next time and for the reader's other devices.
  const one = read.entireWork ? null : adapter.readChapters(doc, url);
  const text = one && one.parts.length === 1 ? one.parts[0]!.text : null;
  let placing = false;
  const place = () => {
    if (placing || !text || !entry || here <= entry.lastChapter) return;
    placing = true;
    const view = doc.defaultView!;
    let sent = entry.place?.chapter === here ? entry.place.fraction : 0;
    // Only from the top: a reader who has already moved (or whose browser put them back itself) is left alone.
    if (sent >= 0.02 && through(text, view) <= 0.02) {
      goTo(text, view, sent);
      panel.show(`Back where you stopped: ${Math.max(1, Math.round(sent * 100))}% through chapter ${here}.`, [
        { label: 'Start chapter again', run: async () => { goTo(text, view, 0); view.scrollBy(0, -80); show(); } },
      ]);
    }
    let timer = 0;
    const send = () => {
      const now = through(text, view);
      if (now < 0 || !entry || here <= entry.lastChapter || !told.session.live || Math.abs(now - sent) < 0.01) return;
      const before = sent;
      sent = now;
      // Best effort: a place that could not be told is told the next time the page comes to rest.
      server.call('PUT', `/library/${work.site}/${encodeURIComponent(work.siteWorkId)}/place`, { chapter: here, fraction: Math.round(now * 1000) / 1000 }).catch(() => {
        if (sent === now) sent = before;
      });
    };
    const moved = () => {
      view.clearTimeout(timer);
      timer = view.setTimeout(send, stillMs);
    };
    // Leaving the chapter part-way is the moment its place is wanted most.
    const left = () => {
      if (doc.visibilityState !== 'hidden') return;
      view.clearTimeout(timer);
      send();
    };
    view.addEventListener('scroll', moved, { passive: true });
    doc.addEventListener('visibilitychange', left);
    told.session.onEnd(() => {
      view.clearTimeout(timer);
      view.removeEventListener('scroll', moved);
      doc.removeEventListener('visibilitychange', left);
    });
  };

  show();
  watch();
  place();
}

async function listingPage(server: Server, adapter: SiteAdapter, listing: WorkMeta[], doc: Document, panel: Panel, told: Told, next: string | null, leave: (to: string) => void): Promise<void> {
  for (let i = 0; i < listing.length; i += 100) await server.call('POST', '/observations', { works: listing.slice(i, i + 100) });
  const entries: Entry[] = (await server.call('POST', '/library/lookup', { works: listing.map(refOf) })).entries;
  const mine = new Map(entries.map((e) => [e.work.siteWorkId, e]));
  const byId = new Map(listing.map((w) => [w.siteWorkId, w]));

  if (!doc.getElementById('fichoard-mark-style')) {
    const style = doc.createElement('style');
    style.id = 'fichoard-mark-style';
    style.textContent = MARK_CSS;
    doc.head.append(style);
  }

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
    button.title = 'Hoard it: it goes on your To read shelf';
    button.addEventListener('click', async (ev) => {
      ev.preventDefault();
      // These buttons sit in the site's own page: only a press by the reader counts.
      if (!ev.isTrusted || button.disabled) return;
      button.disabled = true;
      try {
        // No shelf is named: a new fic lands on To read, and one hoarded since this page was drawn stays where it is.
        await told.guarded(async () => {
          mine.set(id, await server.call('PUT', '/library', { work: { site: adapter.site, siteWorkId: id }, meta: byId.get(id) }));
          mark(anchor, id);
          summarise();
        })();
      } catch (e) {
        panel.show(`Could not hoard it: ${(e as Error).message}.`);
      }
      button.disabled = false;
    });
    anchor.append(button);
  };
  // The whole page at once: what makes a page of bookmarks, or of reading history, quick to bring in.
  const others = () => listing.filter((w) => !mine.has(w.siteWorkId));
  const hoardRest = (status: string) => told.guarded(async () => {
    const rest = others();
    // An import only adds: a fic hoarded elsewhere since this page was drawn stays as it is.
    await server.call('POST', '/library/import', { status, works: rest.map((w) => ({ work: refOf(w) })) });
    const now: Entry[] = (await server.call('POST', '/library/lookup', { works: rest.map(refOf) })).entries;
    for (const e of now) mine.set(e.work.siteWorkId, e);
    for (const { siteWorkId, anchor } of adapter.listingAnchors(doc)) mark(anchor, siteWorkId);
    summarise();
  });
  const chooseShelf = async () => {
    const n = others().length;
    panel.show(`Put ${n === 1 ? 'this fic' : `these ${n} fics`} on which shelf?`, [
      { label: 'To read', run: hoardRest('to_read'), primary: true },
      { label: 'Reading', run: hoardRest('reading') },
      { label: 'Waiting', run: hoardRest('waiting') },
      { label: 'Finished', run: hoardRest('finished') },
      { label: 'Cancel', run: async () => summarise() },
    ]);
  };
  const summarise = () => {
    const n = others().length;
    panel.show(
      `Hoarded: ${mine.size} of the ${listing.length === 1 ? 'fic' : `${listing.length} fics`} on this page.`,
      [
        ...(n === 0 ? [] : [{ label: listing.length === 1 ? 'Hoard it' : mine.size === 0 ? `Hoard all ${n}` : n === 1 ? 'Hoard the other one' : `Hoard the other ${n}`, run: chooseShelf, primary: true }]),
        // A list that goes on (a reader's history, their bookmarks): the way to the next page, once this one is done with.
        ...(next ? [{ label: 'Go to next page', run: async () => leave(next), primary: n === 0 }] : []),
      ],
    );
  };
  told.session.onEnd(() => {
    for (const el of doc.querySelectorAll('.fichoard-mark')) el.remove();
  });
  for (const { siteWorkId, anchor } of adapter.listingAnchors(doc)) mark(anchor, siteWorkId);
  summarise();
}
