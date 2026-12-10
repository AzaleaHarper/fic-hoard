/** What the browser script needs from wherever it runs. Today that is a userscript manager. */
export interface Config {
  /** Address of the Fic Hoard server, without a trailing slash. */
  server: string;
  token: string;
}

export interface Platform {
  getConfig(): Promise<Config | null>;
  setConfig(config: Config | null): Promise<void>;
  /** A cross-site request to the Fic Hoard server. Never used for anything else. */
  request(method: string, url: string, token: string | null, body?: unknown): Promise<{ status: number; body: any }>;
  /** The page's address. */
  pageUrl(): string;
  /** Add an entry to the host's menu, where it has one. */
  menu?(label: string, run: () => void): void;
  /**
   * Ask the reader for their connection code, outside the page: what is typed or pasted into
   * a field in the page can be read by the site's own scripts. Null when they changed their mind.
   */
  askCode(message: string): Promise<string | null>;
  /** Go to another address in place of this page (so that Back does not return to it). */
  leave(url: string): void;
  /** Call off going to another address, where this page is on its way to one and has not gone yet: it stays. */
  stay(): void;
  /**
   * What is kept while a reader's list is gone through by itself, a page after a page: it has to
   * outlast each page. Kept where the site's own scripts cannot write (a page could otherwise have
   * fics hoarded that nobody asked for). Null: no list is being gone through.
   */
  getTurning(): Promise<Turning | null>;
  setTurning(turning: Turning | null): Promise<void>;
  /**
   * What the site answered this page with, by its number (429: it says it is being asked too
   * often), where the browser tells a page that of itself; null where it does not (Safari, and
   * Chromium before 109, Firefox before 129).
   */
  pageStatus(): number | null;
}

/** {@link Platform.pageStatus} as a browser tells it: the answer's number is on the page's own entry among its timings. */
export function statusOfPage(timings: Pick<Performance, 'getEntriesByType'> = performance): number | null {
  try {
    const [page] = timings.getEntriesByType('navigation') as (PerformanceEntry & { responseStatus?: unknown })[];
    const status = page?.responseStatus;
    // (0 is "not told", as for what another site keeps to itself.)
    return typeof status === 'number' && status > 0 ? status : null;
  } catch {
    return null; // a browser that will not be asked: not told, then
  }
}

/** A reader's list being gone through by itself: see `Platform.getTurning`. */
export interface Turning {
  /** The shelf its fics go on. */
  shelf: string;
  /** The page that comes next, and the only one that goes on by itself. */
  next: string;
  /** How many fics were put on the shelf so far, from how many pages. */
  fics: number;
  pages: number;
  /** When this was written (ms): a page come to much later does not go on by itself. */
  at: number;
}

/** What was kept, if it is a `Turning` (it was written by this script, but perhaps by another version of it). */
export function asTurning(kept: unknown): Turning | null {
  if (typeof kept !== 'object' || kept === null) return null;
  const { shelf, next, fics, pages, at } = kept as Record<string, unknown>;
  return typeof shelf === 'string' && typeof next === 'string' && Number.isSafeInteger(fics) && Number.isSafeInteger(pages) && typeof at === 'number' && Number.isFinite(at)
    ? { shelf, next, fics: fics as number, pages: pages as number, at }
    : null;
}

const PREFIX = 'fichoard1.';

/** The one string a reader copies from their Account screen to connect a browser. */
export function makeConnectionCode(config: Config): string {
  const json = JSON.stringify({ s: config.server, t: config.token });
  return PREFIX + btoa(json).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export function parseConnectionCode(code: string): Config | null {
  const text = code.trim();
  if (!text.startsWith(PREFIX)) return null;
  try {
    const b64 = text.slice(PREFIX.length).replace(/-/g, '+').replace(/_/g, '/');
    const { s, t } = JSON.parse(atob(b64));
    if (typeof s !== 'string' || typeof t !== 'string' || !/^https?:\/\/[^/]+$/.test(s) || !t.startsWith('fh_')) return null;
    return { server: s, token: t };
  } catch {
    return null;
  }
}
