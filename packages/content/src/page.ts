/**
 * What the Android app's reader runs inside a fic site's page.
 *
 * It only LOOKS. It reads what the page says about its fic or its listing, says whether
 * the end of the chapter is on screen, hands the app the chapter's text for its reader view
 * (made safe first: formatting only), and draws a mark beside each listed fic. It holds
 * no server address and no token, and it makes no requests: the app asks it questions and
 * does everything else itself, outside the page. A site's own scripts share this page with
 * it, so nothing kept here could be worth taking.
 */
import { ofReadersList, safeHtml, siteOf } from '@fic-hoard/core';
import type { FandomListed, SiteAdapter, WorkMeta } from '@fic-hoard/core';
import { goTo, through } from './place.ts';
import { hoardName, makeMark, markBy, putMark } from './ui.ts';
import { SHELF } from './words.ts';

/** How the app describes a hoarded fic when it asks for marks to be drawn. */
interface Mark {
  status: string;
  lastChapter: number;
  chaptersPosted: number | null;
  newChapters: number;
}

type Seen =
  | { kind: 'other' }
  | { kind: 'story'; adapter: SiteAdapter; work: WorkMeta; here: number; whole: boolean; text?: Element | null }
  | { kind: 'listing'; adapter: SiteAdapter; works: WorkMeta[] }
  | { kind: 'fandoms'; adapter: SiteAdapter; fandoms: FandomListed[] };

export function makePageReader(doc: Document) {
  const view = doc.defaultView!;
  let seenAs: string | null = null;
  let seen: Seen = { kind: 'other' };
  /** Fics the reader pressed "+ Hoard" on, waiting for the app to collect them. */
  const wanted: string[] = [];

  const look = (url: string): Seen => {
    const adapter = siteOf(url);
    if (!adapter) return { kind: 'other' };
    const read = adapter.parseWorkPage(doc, url);
    if (read) {
      // The chapter this page gets the reader to: the one shown, or the last when the whole fic is shown.
      const here = read.entireWork ? (read.work.chaptersPosted ?? 1) : (read.chapterIndex ?? 1);
      return { kind: 'story', adapter, work: read.work, here, whole: read.entireWork };
    }
    const works = adapter.parseListing(doc, url);
    // (A page of a list its reader keeps on the site is a list with no fic on it too: bookmarks of series only, say.)
    if (works.length || ofReadersList(adapter, doc, url)) return { kind: 'listing', adapter, works };
    const fandoms = adapter.parseFandomIndex?.(doc, url) ?? [];
    return fandoms.length ? { kind: 'fandoms', adapter, fandoms } : { kind: 'other' };
  };

  /** True once the end of the chapter has come up into view, or been scrolled past. */
  const endOnScreen = (adapter: SiteAdapter): boolean => {
    const end = adapter.chapterEnd(doc);
    if (!end || doc.visibilityState !== 'visible') return false;
    const r = end.element.getBoundingClientRect();
    // Something that is not drawn (a site skin can hide anything) sits nowhere: it has not been reached.
    if (!r.width && !r.height && !end.element.getClientRects().length) return false;
    return (end.edge === 'top' ? r.top : r.bottom) < view.innerHeight;
  };

  /** The one chapter's text on this page; null when there is none, or more than one chapter is shown. */
  const textOf = (s: Extract<Seen, { kind: 'story' }>, url: string): Element | null => {
    if (s.text === undefined || (s.text && !s.text.isConnected)) {
      const found = s.whole ? null : s.adapter.readChapters(doc, url);
      s.text = found && found.parts.length === 1 ? found.parts[0]!.text : null;
    }
    return s.text;
  };

  return {
    /** Take the page to this far through the chapter's text (see `at` in what `read` answers). */
    goTo(to: number): void {
      if (seen.kind !== 'story') return;
      const text = textOf(seen, seenAs ?? view.location.href);
      if (text) goTo(text, view, to);
    },

    /**
     * What this page shows, as JSON text. `as` is the address to read the page as, when it is
     * not the address it was loaded from (tests show sample pages from elsewhere).
     */
    read(as?: string | null): string {
      const url = as || view.location.href;
      if (seenAs !== url) {
        seen = look(url);
        seenAs = url;
      }
      if (seen.kind === 'story') return JSON.stringify({ kind: 'story', site: seen.adapter.site, work: seen.work, here: seen.here, whole: seen.whole, end: endOnScreen(seen.adapter), at: through(textOf(seen, url), view) });
      // (`end`: the site's own way to the next page is there, and leads no further. `choices`: what the
      // page's own form narrows it by that is the list's own, with the codes its address takes.)
      if (seen.kind === 'listing') return JSON.stringify({ kind: 'listing', site: seen.adapter.site, works: seen.works, wanted: wanted.splice(0), next: seen.adapter.nextPage?.(doc, url) ?? null, end: seen.adapter.listEnd?.(doc) === true, choices: seen.adapter.listChoices?.(doc) ?? null });
      // A site's list of its fandoms: each one's name, and where its fics are listed.
      if (seen.kind === 'fandoms') return JSON.stringify({ kind: 'fandoms', site: seen.adapter.site, fandoms: seen.fandoms });
      // `fic` says the address is a fic's even though no fic could be read: the site is asking something first.
      // `forward` is the chapter this page is only the way to (a chapter list opened for one chapter).
      const adapter = siteOf(url);
      return JSON.stringify({ kind: 'other', fic: !!adapter?.matchUrl(url), forward: adapter?.forward?.(doc, url) ?? null });
    },

    /**
     * The chapter on this page, for the app's reader view, as JSON text: the fic's title and
     * authors, each chapter's title, notes and text as safe HTML, and where the chapters either
     * side are. An empty string when this page is not a chapter that can be read.
     */
    chapter(as?: string | null): string {
      const url = as || view.location.href;
      if (seenAs !== url) {
        seen = look(url);
        seenAs = url;
      }
      if (seen.kind !== 'story') return '';
      const found = seen.adapter.readChapters(doc, url);
      if (!found) return '';
      // Links and pictures are worked out from where the page really is, not from what it is read as.
      const base = view.location.href;
      const notes = (list: { label: string; content: Element }[]) => list.map((n) => ({ label: n.label, html: safeHtml(n.content, base) })).filter((n) => n.html);
      const parts = found.parts.map((p) => ({ title: p.title ?? null, before: notes(p.before), html: safeHtml(p.text, base, { skip: found.skip }), after: notes(p.after) }));
      if (!parts.some((p) => p.html)) return '';
      return JSON.stringify({
        site: seen.adapter.site,
        title: seen.work.title,
        authors: seen.work.authors.map((a) => a.name),
        here: seen.here,
        of: seen.work.chaptersPosted ?? null,
        parts,
        prev: found.prev ?? null,
        next: found.next ?? null,
      });
    },

    /** Draw the reader's shelf beside each listed fic they have, and "+ Hoard" beside the rest. */
    mark(json: string): number {
      if (seen.kind !== 'listing') return 0;
      const mine = JSON.parse(json) as Record<string, Mark>;
      let drawn = 0;
      const titles = new Map(seen.works.map((work) => [work.siteWorkId, work.title]));
      for (const { siteWorkId, anchor } of seen.adapter.listingAnchors(doc)) {
        markBy(anchor)?.remove();
        const e = mine[siteWorkId];
        if (e) {
          const span = doc.createElement('span');
          if (e.newChapters > 0) span.className = 'new';
          span.textContent = `${SHELF[e.status] ?? e.status}${e.lastChapter > 0 ? ` · ch ${e.lastChapter}/${e.chaptersPosted ?? '?'}` : ''}${e.newChapters > 0 ? ` · ${e.newChapters} new` : ''}`;
          span.title = 'In your Fic Hoard';
          putMark(anchor, makeMark(doc, span));
        } else {
          const button = doc.createElement('button');
          button.type = 'button';
          button.textContent = '+ Hoard';
          button.setAttribute('aria-label', hoardName(titles.get(siteWorkId)));
          button.title = 'Hoard it: it goes on your To read shelf';
          button.addEventListener('click', (ev) => {
            ev.preventDefault();
            // The button sits in the site's own page: only a press by the reader counts.
            if (!ev.isTrusted || button.disabled) return;
            button.disabled = true;
            button.textContent = 'Hoarding…';
            wanted.push(siteWorkId);
          });
          putMark(anchor, makeMark(doc, button));
        }
        drawn++;
      }
      return drawn;
    },
  };
}

// Set, not "set unless there": whatever the page may have put under this name first is not this.
(globalThis as any).FicHoardPage = makePageReader(document);
