import { ao3 } from './adapters/ao3.ts';
import { ffn } from './adapters/ffn.ts';
import { sb, sv } from './adapters/forums.ts';
import type { SiteAdapter, WorkRef } from './types.ts';

export type * from './types.ts';
export { ao3, ffn, sb, sv };
export { safeHtml } from './safe-html.ts';
export { NAMES_VERSION, fandomKey, firstTitleKey, fold, nameKey, pairingKey, personKey } from './names.ts';

/** Every supported site. Adding a site = adding one adapter here. */
export const adapters: readonly SiteAdapter[] = [ao3, ffn, sb, sv];

/** The adapter for a site id, if that site is supported. */
export function adapterFor(site: string): SiteAdapter | null {
  return adapters.find((a) => a.site === site) ?? null;
}

/** The adapter for the site a page belongs to, whatever the page is. */
export function siteOf(url: string): SiteAdapter | null {
  return adapters.find((a) => a.ownsUrl(url)) ?? null;
}

/**
 * Where a list its reader keeps on a site goes on, for Fic Hoard to go there by itself: the next
 * page of that same list. Null on its last page, and null on every other list: a fandom's works
 * and a search have a next page too, but that one is for their reader to go to.
 */
export function onward(adapter: SiteAdapter, doc: Document, url: string): string | null {
  return onwardOf(adapter, url, adapter.nextPage?.(doc, url) ?? null);
}

/**
 * True when the page is one of a list its reader keeps on the site, whatever is on it: the list
 * goes on from here, or its own pager says it ends here. A page of such a list can have no fic on
 * it at all (bookmarks of series only): it is passed over, where a page that is no list at all (the
 * site asking to sign in, or to wait) is where going through the list by itself ends.
 */
export function ofReadersList(adapter: SiteAdapter, doc: Document, url: string): boolean {
  return onward(adapter, doc, url) !== null || (adapter.readersList?.(url) === true && adapter.listEnd?.(doc) === true);
}

/**
 * `onward`, for a page at `url` whose next page is at `next`. (The app keeps this rule too, in
 * apps/app/lib/domain/reader/story_site.dart: both are checked against test/fixtures/lists.json.)
 */
export function onwardOf(adapter: SiteAdapter, url: string, next: string | null): string | null {
  if (adapter.readersList?.(url) !== true) return null;
  if (!next || adapter.readersList(next) !== true) return null;
  let here: URL;
  let there: URL;
  try {
    here = new URL(url);
    there = new URL(next);
  } catch {
    return null;
  }
  there.hash = '';
  // The same list, and another page of it (a page that led to itself would never end).
  return there.origin === here.origin && there.pathname === here.pathname && there.search !== here.search ? there.href : null;
}

/** Find the adapter for a URL, and the work it points at. */
export function resolve(url: string): { adapter: SiteAdapter; ref: WorkRef } | null {
  for (const adapter of adapters) {
    const ref = adapter.matchUrl(url);
    if (ref) return { adapter, ref };
  }
  return null;
}

/**
 * What changed between two reads of the same work, from a reader's point of view.
 * `lastReadChapter` is the reader's position (0 = not started).
 */
export interface UpdateSummary {
  newChapters: number;
  unreadChapters: number;
  /** Words added since the earlier read; undefined when either count is missing. */
  wordsAdded?: number;
  becameComplete: boolean;
}

export function summariseUpdate(
  before: { chaptersPosted?: number; words?: number; complete: boolean },
  after: { chaptersPosted?: number; words?: number; complete: boolean },
  lastReadChapter = 0,
): UpdateSummary {
  const was = before.chaptersPosted ?? 0;
  const now = after.chaptersPosted ?? was;
  return {
    newChapters: Math.max(0, now - was),
    unreadChapters: Math.max(0, now - lastReadChapter),
    wordsAdded: before.words != null && after.words != null ? Math.max(0, after.words - before.words) : undefined,
    becameComplete: !before.complete && after.complete,
  };
}
