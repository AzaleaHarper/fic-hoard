/**
 * What the Android app's reader runs inside a story site's page.
 *
 * It only LOOKS. It reads what the page says about its story or its listing, says whether
 * the end of the chapter is on screen, and draws a mark beside each listed story. It holds
 * no server address and no token, and it makes no requests: the app asks it questions and
 * does everything else itself, outside the page. A site's own scripts share this page with
 * it, so nothing kept here could be worth taking.
 */
import { siteOf } from '@fic-hoard/core';
import type { SiteAdapter, WorkMeta } from '@fic-hoard/core';
import { MARK_CSS } from './ui.ts';
import { SHELF } from './words.ts';

/** How the app describes a hoarded story when it asks for marks to be drawn. */
interface Mark {
  status: string;
  lastChapter: number;
  chaptersPosted: number | null;
  newChapters: number;
}

type Seen =
  | { kind: 'other' }
  | { kind: 'story'; adapter: SiteAdapter; work: WorkMeta; here: number }
  | { kind: 'listing'; adapter: SiteAdapter; works: WorkMeta[] };

export function makePageReader(doc: Document) {
  const view = doc.defaultView!;
  let seenAs: string | null = null;
  let seen: Seen = { kind: 'other' };
  /** Stories the reader pressed "+ Hoard" on, waiting for the app to collect them. */
  const wanted: string[] = [];

  const look = (url: string): Seen => {
    const adapter = siteOf(url);
    if (!adapter) return { kind: 'other' };
    const read = adapter.parseWorkPage(doc, url);
    if (read) {
      // The chapter this page gets the reader to: the one shown, or the last when the whole story is shown.
      const here = read.entireWork ? (read.work.chaptersPosted ?? 1) : (read.chapterIndex ?? 1);
      return { kind: 'story', adapter, work: read.work, here };
    }
    const works = adapter.parseListing(doc, url);
    return works.length ? { kind: 'listing', adapter, works } : { kind: 'other' };
  };

  /** True once the end of the chapter has come up into view, or been scrolled past. */
  const endOnScreen = (adapter: SiteAdapter): boolean => {
    const end = adapter.chapterEnd(doc);
    if (!end || doc.visibilityState !== 'visible') return false;
    const r = end.element.getBoundingClientRect();
    return (end.edge === 'top' ? r.top : r.bottom) < view.innerHeight;
  };

  return {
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
      if (seen.kind === 'story') return JSON.stringify({ kind: 'story', site: seen.adapter.site, work: seen.work, here: seen.here, end: endOnScreen(seen.adapter) });
      if (seen.kind === 'listing') return JSON.stringify({ kind: 'listing', site: seen.adapter.site, works: seen.works, wanted: wanted.splice(0) });
      return JSON.stringify({ kind: 'other' });
    },

    /** Draw the reader's shelf beside each listed story they have, and "+ Hoard" beside the rest. */
    mark(json: string): number {
      if (seen.kind !== 'listing') return 0;
      const mine = JSON.parse(json) as Record<string, Mark>;
      if (!doc.getElementById('fichoard-mark-style')) {
        const style = doc.createElement('style');
        style.id = 'fichoard-mark-style';
        style.textContent = MARK_CSS;
        doc.head.append(style);
      }
      let drawn = 0;
      for (const { siteWorkId, anchor } of seen.adapter.listingAnchors(doc)) {
        anchor.querySelector('.fichoard-mark')?.remove();
        const e = mine[siteWorkId];
        if (e) {
          const span = doc.createElement('span');
          span.className = `fichoard-mark${e.newChapters > 0 ? ' new' : ''}`;
          span.textContent = `${SHELF[e.status] ?? e.status}${e.lastChapter > 0 ? ` · ch ${e.lastChapter}/${e.chaptersPosted ?? '?'}` : ''}${e.newChapters > 0 ? ` · ${e.newChapters} new` : ''}`;
          span.title = 'In your Fic Hoard';
          anchor.append(span);
        } else {
          const button = doc.createElement('button');
          button.type = 'button';
          button.className = 'fichoard-mark';
          button.textContent = '+ Hoard';
          button.title = 'Hoard it: it goes on your To read shelf';
          button.addEventListener('click', (ev) => {
            ev.preventDefault();
            button.disabled = true;
            button.textContent = 'Hoarding…';
            wanted.push(siteWorkId);
          });
          anchor.append(button);
        }
        drawn++;
      }
      return drawn;
    },
  };
}

(globalThis as any).FicHoardPage ??= makePageReader(document);
