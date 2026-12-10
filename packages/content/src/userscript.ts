/** Entry point for the userscript build (Tampermonkey, Violentmonkey, and compatible managers). */
import { start } from './main.ts';
import { asTurning, statusOfPage } from './platform.ts';
import type { Config, Platform } from './platform.ts';

declare const GM_getValue: (key: string, fallback?: string) => string | undefined;
declare const GM_setValue: (key: string, value: string) => void;
declare const GM_deleteValue: (key: string) => void;
declare const GM_registerMenuCommand: ((label: string, run: () => void) => void) | undefined;
declare const GM_xmlhttpRequest: (details: {
  method: string; url: string; headers: Record<string, string>; data?: string; timeout: number;
  onload: (r: { status: number; responseText: string }) => void; onerror: () => void; ontimeout: () => void;
}) => void;

const KEY = 'connection';
const TURNING = 'turning';

const platform: Platform = {
  async getConfig() {
    try {
      const held = JSON.parse(GM_getValue(KEY) ?? 'null') as Config | null;
      return held && typeof held.server === 'string' && typeof held.token === 'string' ? { server: held.server, token: held.token } : null;
    } catch {
      return null;
    }
  },
  async setConfig(config) {
    if (config) GM_setValue(KEY, JSON.stringify(config));
    else GM_deleteValue(KEY);
  },
  request(method, url, token, body) {
    return new Promise((resolve, reject) =>
      GM_xmlhttpRequest({
        method, url, timeout: 20_000,
        headers: { ...(body === undefined ? {} : { 'content-type': 'application/json' }), ...(token ? { authorization: `Bearer ${token}` } : {}) },
        data: body === undefined ? undefined : JSON.stringify(body),
        onload: (r) => {
          let parsed: unknown = null;
          try {
            parsed = r.responseText ? JSON.parse(r.responseText) : null;
          } catch { /* not JSON: leave null */ }
          resolve({ status: r.status, body: parsed });
        },
        onerror: () => reject(new Error('no answer from the server')),
        ontimeout: () => reject(new Error('the server took too long')),
      }));
  },
  pageUrl: () => location.href,
  menu: (label, run) => GM_registerMenuCommand?.(label, run),
  // The browser's own box: it is not part of the page, and nothing in the page sees what goes into it.
  askCode: async (message) => prompt(message),
  leave: (url) => location.replace(url),
  // (As the browser's own "stop" does.)
  stay: () => window.stop(),
  pageStatus: () => statusOfPage(),
  async getTurning() {
    try {
      return asTurning(JSON.parse(GM_getValue(TURNING) ?? 'null'));
    } catch {
      return null;
    }
  },
  async setTurning(turning) {
    if (turning) GM_setValue(TURNING, JSON.stringify(turning));
    else GM_deleteValue(TURNING);
  },
};

void start(platform);
