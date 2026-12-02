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
