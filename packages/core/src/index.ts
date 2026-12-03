import { ao3 } from './adapters/ao3.ts';
import { ffn } from './adapters/ffn.ts';
import { sb, sv } from './adapters/forums.ts';
import type { SiteAdapter, WorkRef } from './types.ts';

export type * from './types.ts';
export { ao3, ffn, sb, sv };
export { safeHtml } from './safe-html.ts';
export { NAMES_VERSION, fandomKey, fold, nameKey, pairingKey, personKey } from './names.ts';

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
