/**
 * The script that runs on fic sites. On a fic page it reports what the
 * page says about the fic and, for fics in the reader's hoard, marks a
 * chapter read when its end has been on screen. On a listing page it tells the
 * server what is listed and marks which fics the reader already has.
 *
 * It sends what describes a fic: titles, tags, counts, dates and the author's
 * summary. Never fic text.
 */
import { onward as goesOnTo, ofReadersList, siteOf } from '@fic-hoard/core';
import type { PageRead, SiteAdapter, WorkMeta } from '@fic-hoard/core';
import { goTo, through } from './place.ts';
import { parseConnectionCode } from './platform.ts';
import type { Config, Platform, Turning } from './platform.ts';
import { Panel, hoardName, makeMark, markBy, putMark } from './ui.ts';
import type { Tick } from './ui.ts';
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
/** How long a page of a list that is gone through by itself stays before the next is gone to: a site is asked slowly. */
const TURN_MS = 5000;
/** How long the next page of such a list may take to come. One that comes later is a page like any other. */
const TURNING_LASTS_MS = 120_000;
/** The most pages of one list gone through in one go: a list that never ended would not be followed for ever. */
const TURN_PAGES_MOST = 1000;

interface Told {
  /** For an action behind a button: a connection that has been withdrawn is said, once, in its own words. */
  guarded(run: () => Promise<void>): () => Promise<void>;
  session: Session;
}

/** What a list page needs to know to go through a reader's list by itself, a page after a page. */
interface Turn {
  /** Where this list goes on by itself (`onward` in the core): null on its last page, and on a list that is no reader's own. */
  onward: string | null;
  /** The list was being gone through, and was on its way to this page. */
  going: Turning | null;
  /** Keeps what has to outlast the way to the next page (null: nothing any more). */
  keep(turning: Turning | null): Promise<void>;
  /** Calls off the way to the next page, where the page has been told to go and has not gone yet. */
  stay(): void;
  gapMs: number;
}

const fics = (n: number) => `${n} new ${n === 1 ? 'fic' : 'fics'}`;
const pages = (n: number) => `${n} ${n === 1 ? 'page' : 'pages'}`;
/** How far a list was gone through when that stopped, to begin what is said next. */
const stoppedAfter = (t: { fics: number; pages: number }) => (t.pages === 0 ? 'Stopped. ' : `Stopped after ${pages(t.pages)}: ${fics(t.fics)}. `);

/**
 * What is kept of a list being gone through, when this page is the one it was on its way to. It is kept no longer: from
 * here the page itself knows. (On its way to another page, in another tab perhaps, it is left alone.)
 */
async function arriving(platform: Platform, url: string): Promise<Turning | null> {
  const kept = await platform.getTurning();
  if (!kept) return null;
  const same = (a: string, b: string) => {
    try {
      return new URL(a).href.split('#')[0] === new URL(b).href.split('#')[0];
    } catch {
      return false;
    }
  };
  const late = Math.abs(Date.now() - kept.at) > TURNING_LASTS_MS;
  if (!late && !same(kept.next, url)) return null;
  await platform.setTurning(null);
  return late ? null : kept;
}

export async function start(platform: Platform, doc: Document = document, opts: { dwellMs?: number; retryMs?: number; stillMs?: number; turnMs?: number; open?: boolean } = {}): Promise<void> {
  const url = platform.pageUrl();
  const adapter = siteOf(url);
  if (!adapter) return;
  // A chapter list that was opened for one chapter: go on to that chapter.
  const onward = adapter.forward?.(doc, url);
  if (onward) return platform.leave(onward);
  const read = adapter.parseWorkPage(doc, url);
  const listing = read ? [] : adapter.parseListing(doc, url);
  // A reader's list that is being gone through by itself, and was on its way here.
  let going = await arriving(platform, url);
  // (A page of a list its reader keeps on the site with no fic on it, bookmarks of series only, say, is one of its
  // pages all the same.)
  if (!read && !listing.length && !ofReadersList(adapter, doc, url)) {
    // Here, and this is no page of the list (the site asks to wait, or to sign in again): said, and it ends. Why it did
    // not come is said where it is known: by the number the site answered with, never by what the page shows.
    if (going) {
      const why =
        platform.pageStatus() === 429
          ? 'The site says it is being asked too often: open this page again in a few minutes to go on from it.'
          : 'The next page of the list did not come: open it again to go on from it.';
      new Panel(doc, opts.open).show(`${stoppedAfter(going)}${why}`);
    }
    return; // nothing else on this page for us
  }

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
      else {
        // (Once: a page drawn again, after connecting again or trying again, goes nowhere by itself.)
        const turn: Turn = { onward: goesOnTo(adapter, doc, url), going, keep: (turning) => platform.setTurning(turning), stay: () => platform.stay(), gapMs: opts.turnMs ?? TURN_MS };
        going = null;
        await listingPage(server, adapter, listing, doc, panel, told, adapter.nextPage?.(doc, url) ?? null, (to) => platform.leave(to), turn, opts.open);
      }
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

async function listingPage(server: Server, adapter: SiteAdapter, listing: WorkMeta[], doc: Document, panel: Panel, told: Told, next: string | null, leave: (to: string) => void, turn: Turn, open = false): Promise<void> {
  // A list its reader keeps on the site, gone through by itself: each page's fics go on the shelf the reader chose, and
  // after a while the next page is gone to, where the same is done; to the last page, or until the reader says stop.
  // `going` while that is so on this page, with how far it has come.
  let going: { shelf: string; fics: number; pages: number } | null = turn.going && { shelf: turn.going.shelf, fics: turn.going.fics, pages: turn.going.pages };
  let timer: ReturnType<typeof setTimeout> | undefined;
  let drawn = false;
  /** The server is being asked to hoard this page's fics. */
  let putting = false;
  /** The page has been told to go to the next one. */
  let leaving = false;
  let before = '';
  const mine = new Map<string, Entry>();
  const byId = new Map(listing.map((w) => [w.siteWorkId, w]));
  const others = () => listing.filter((w) => !mine.has(w.siteWorkId));
  const stop = async () => {
    if (!going) return;
    before = stoppedAfter(going);
    going = null;
    clearTimeout(timer);
    // Already on its way to the next page: that is called off, and should the page come all the same, it comes as a page
    // like any other.
    if (leaving) turn.stay();
    leaving = false;
    await turn.keep(null);
    // (Before the server has said what is on this page, or while it is asked to hoard it: the rest is said once it has.)
    if (drawn && !putting) summarise();
    else panel.show(before.trim());
  };
  const summarise = () => {
    if (going) return panel.show(going.pages === 0 ? 'Hoarding every page…' : `Hoarding every page: ${fics(going.fics)} from ${pages(going.pages)} so far.`, [{ label: 'Stop', run: stop }]);
    const n = others().length;
    const said = before;
    before = '';
    panel.show(
      listing.length === 0 ? `${said}There is no fic on this page.` : `${said}Hoarded: ${mine.size} of the ${listing.length === 1 ? 'fic' : `${listing.length} fics`} on this page.`,
      [
        ...(n === 0 ? [] : [{ label: listing.length === 1 ? 'Hoard it' : mine.size === 0 ? `Hoard all ${n}` : n === 1 ? 'Hoard the other one' : `Hoard the other ${n}`, run: chooseShelf, primary: true }]),
        // A list that goes on (a reader's history, their bookmarks): the way to the next page, once this one is done with.
        ...(next ? [{ label: 'Go to next page', run: async () => leave(next), primary: n === 0 }] : []),
      ],
    );
  };
  // (Stop is there from the first moment, before the server has said anything of this page.)
  if (going) summarise();
  told.session.onEnd(() => {
    going = null;
    clearTimeout(timer);
  });

  for (let i = 0; i < listing.length; i += 100) await server.call('POST', '/observations', { works: listing.slice(i, i + 100) });
  const entries: Entry[] = listing.length ? (await server.call('POST', '/library/lookup', { works: listing.map(refOf) })).entries : [];
  for (const e of entries) mine.set(e.work.siteWorkId, e);
  const mark = (anchor: Element, id: string) => {
    markBy(anchor)?.remove();
    const e = mine.get(id);
    if (e) {
      const span = doc.createElement('span');
      if (e.newChapters > 0) span.className = 'new';
      span.textContent = `${SHELF[e.status] ?? e.status}${e.lastChapter > 0 ? ` · ch ${e.lastChapter}/${e.work.chaptersPosted ?? '?'}` : ''}${e.newChapters > 0 ? ` · ${e.newChapters} new` : ''}`;
      span.title = 'In your Fic Hoard';
      putMark(anchor, makeMark(doc, span, open));
      return;
    }
    const button = doc.createElement('button');
    button.type = 'button';
    button.textContent = '+ Hoard';
    button.setAttribute('aria-label', hoardName(byId.get(id)?.title));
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
    putMark(anchor, makeMark(doc, button, open));
  };
  // The whole page at once: what makes a page of bookmarks, or of reading history, quick to bring in. (How many of its
  // fics that put in the hoard.)
  const putRest = async (status: string): Promise<number> => {
    const rest = others();
    if (!rest.length) return 0;
    // An import only adds: a fic hoarded elsewhere since this page was drawn stays as it is.
    await server.call('POST', '/library/import', { status, works: rest.map((w) => ({ work: refOf(w) })) });
    const now: Entry[] = (await server.call('POST', '/library/lookup', { works: rest.map(refOf) })).entries;
    const had = mine.size;
    for (const e of now) mine.set(e.work.siteWorkId, e);
    for (const { siteWorkId, anchor } of adapter.listingAnchors(doc)) mark(anchor, siteWorkId);
    return mine.size - had;
  };
  const hoardRest = (status: string) => told.guarded(async () => {
    await putRest(status);
    summarise();
  });
  /** This page's fics go on `shelf`, and then every page after it: `so` is how far the list had come before this page. */
  const goThrough = (shelf: string, so: { fics: number; pages: number }) => told.guarded(async () => {
    const run = (going = { shelf, fics: so.fics, pages: so.pages });
    summarise();
    try {
      putting = true;
      let added: number;
      try {
        added = await putRest(shelf);
      } finally {
        putting = false;
      }
      // Stopped meanwhile: what the server was asked for is done, and is said; nothing after it.
      if (going !== run) {
        if (before) summarise();
        return;
      }
      run.fics += added;
      run.pages += 1;
    } catch (e) {
      // Said by whoever asked for this, and nothing more is done by itself.
      if (going === run) going = null;
      throw e;
    }
    const to = turn.onward;
    if (!to) {
      going = null;
      return panel.show(`Every page is hoarded: ${fics(run.fics)} from ${pages(run.pages)}.`);
    }
    if (run.pages >= TURN_PAGES_MOST) {
      before = stoppedAfter(run);
      going = null;
      return summarise();
    }
    summarise();
    timer = setTimeout(() => void (async () => {
      if (going !== run) return;
      await turn.keep({ shelf, next: to, fics: run.fics, pages: run.pages, at: Date.now() });
      // (Stopped in that moment: nothing is kept, and this page stays.)
      if (going !== run) return void (await turn.keep(null));
      leaving = true;
      leave(to);
    })(), turn.gapMs);
  });
  const chooseShelf = async () => {
    const n = others().length;
    // On a list its reader keeps on the site: the pages after this one as well, if they say so.
    const every: Tick | undefined = turn.onward ? { label: 'Every page after this one too', on: false } : undefined;
    const put = (status: string) => async () => (every?.on ? goThrough(status, { fics: 0, pages: 0 }) : hoardRest(status))();
    panel.show(`Put ${n === 1 ? 'this fic' : `these ${n} fics`} on which shelf?`, [
      { label: 'To read', run: put('to_read'), primary: true },
      { label: 'Reading', run: put('reading') },
      { label: 'Waiting', run: put('waiting') },
      { label: 'Finished', run: put('finished') },
      { label: 'Cancel', run: async () => summarise() },
    ], every);
  };
  told.session.onEnd(() => {
    for (const el of doc.querySelectorAll('.fichoard-mark')) el.remove();
  });
  for (const { siteWorkId, anchor } of adapter.listingAnchors(doc)) mark(anchor, siteWorkId);
  drawn = true;
  // On its way through the list (and not stopped while this page was asked about): on with it.
  if (going) await goThrough(going.shelf, going)();
  else summarise();
}
