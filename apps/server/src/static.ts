import { createHash } from 'node:crypto';
import { readFileSync, readdirSync } from 'node:fs';
import { extname, join } from 'node:path';
import { brotliCompressSync, constants } from 'node:zlib';

interface WebFile {
  body: Buffer;
  /** The same, compressed: sent to a browser that says it can read it. Absent when it would not be smaller. */
  packed?: Buffer;
  type: string;
  /** Names what is in the file: a browser that already has it is told so, and sent nothing. */
  tag: string;
}
export type WebFiles = Map<string, WebFile>;

/** The only kinds of file that are served. Anything else in the directory is left out. */
const TYPES: Record<string, string> = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json',
  '.webmanifest': 'application/manifest+json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff2': 'font/woff2',
  '.bin': 'application/octet-stream',
  '.frag': 'application/octet-stream',
  // The licences of what the app is made with and of the typefaces it carries: its "Licences"
  // screen reads them from here.
  '.txt': 'text/plain; charset=utf-8',
};
/** Files served that have no ending to tell their kind by: the app's list of licences. */
const NAMED: Record<string, string> = {
  NOTICES: 'text/plain; charset=utf-8',
};
/** Kinds that shrink when compressed (pictures and web fonts are compressed already). */
const SHRINKS = new Set(['.html', '.js', '.mjs', '.css', '.json', '.webmanifest', '.wasm', '.svg', '.otf', '.ttf', '.bin', '.frag', '.txt']);

/**
 * Read the web app into memory once. Requests are answered from this fixed
 * list only, so no request path ever reaches the file system.
 */
export function loadWeb(webDir: string, iconDir: string): WebFiles {
  const files: WebFiles = new Map();
  const add = (dir: string, prefix: string) => {
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
      if (entry.name.startsWith('.')) continue;
      if (entry.isDirectory()) {
        add(join(dir, entry.name), `${prefix}${entry.name}/`);
        continue;
      }
      const kind = extname(entry.name);
      const type = TYPES[kind] ?? (kind === '' ? NAMED[entry.name] : undefined);
      if (!type || !entry.isFile()) continue;
      const body = readFileSync(join(dir, entry.name));
      const file: WebFile = { body, type, tag: `"${createHash('sha256').update(body).digest('base64url').slice(0, 22)}"` };
      if ((SHRINKS.has(kind) || kind === '') && body.length > 1024) {
        const packed = brotliCompressSync(body, { params: { [constants.BROTLI_PARAM_QUALITY]: 5, [constants.BROTLI_PARAM_SIZE_HINT]: body.length } });
        if (packed.length < body.length * 0.9) file.packed = packed;
      }
      files.set(`${prefix}${entry.name}`, file);
    }
  };
  add(webDir, '/');
  add(iconDir, '/icons/');
  return files;
}

/** What the app never asks a browser for: nothing in its pages can ask for it either. */
const NEVER_ASKED = ['accelerometer', 'camera', 'display-capture', 'geolocation', 'gyroscope', 'magnetometer', 'microphone', 'midi', 'payment', 'usb'];

const COMMON = {
  'x-content-type-options': 'nosniff',
  'referrer-policy': 'no-referrer',
  // A window another site opened this one in, or one this page opens on another site, shares
  // nothing with this one: neither is a hold on the other. (A browser heeds this over HTTPS and
  // on the machine itself; over plain HTTP elsewhere it says in its console that it does not.)
  'cross-origin-opener-policy': 'same-origin',
  // (What the app does use, copying a link say, is not named, and stays as the browser has it.)
  'permissions-policy': NEVER_ASKED.map((feature) => `${feature}=()`).join(', '),
};

/**
 * What a page of the web app may load: its own files, from this server, and nothing else.
 *
 * The app drawn by Flutter (it has a flutter_bootstrap.js) needs three things more than a page
 * of plain HTML does: its drawing engine is WebAssembly ('wasm-unsafe-eval' lets that be compiled
 * and nothing else be evaluated), the engine styles the page from script ('unsafe-inline' for
 * styles only), and its files are named relative to the page's base address.
 */
function policy(files: WebFiles): string {
  return files.has('/flutter_bootstrap.js')
    ? "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; object-src 'none'; base-uri 'self'; frame-ancestors 'none'; form-action 'self'"
    : "default-src 'self'; img-src 'self' data: blob:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'";
}

/** True when the browser lists "br" among what it can read, and has not ruled it out (q=0). */
function readsBrotli(accepts: string): boolean {
  return accepts.split(',').some((part) => {
    const [name, ...params] = part.split(';').map((p) => p.trim().toLowerCase());
    return name === 'br' && !params.some((p) => /^q=0(\.0*)?$/.test(p));
  });
}

export function serveStatic(files: WebFiles, path: string, headers?: Headers): Response {
  // A path that names no file is a screen of the single-page app; one that names a file that is
  // not there (a last part with a dot in it) is not found, so a missing script is never
  // answered with a page.
  const named = files.get(path);
  if (!named && path.slice(path.lastIndexOf('/') + 1).includes('.')) return new Response('Not found', { status: 404, headers: COMMON });
  const file = named ?? files.get('/index.html');
  if (!file) return new Response('Not found', { status: 404, headers: COMMON });
  // Always asked about, never sent twice: the browser checks that what it has is current, and
  // is sent the file only when it is not.
  const answer: Record<string, string> = { 'content-type': file.type, 'cache-control': 'no-cache', etag: file.tag, vary: 'accept-encoding', 'content-security-policy': policy(files), ...COMMON };
  const has = headers?.get('if-none-match');
  if (has && has.split(',').some((tag) => tag.trim().replace(/^W\//, '') === file.tag)) return new Response(null, { status: 304, headers: answer });
  if (file.packed && readsBrotli(headers?.get('accept-encoding') ?? '')) {
    return new Response(new Uint8Array(file.packed), { headers: { ...answer, 'content-encoding': 'br' } });
  }
  return new Response(new Uint8Array(file.body), { headers: answer });
}
