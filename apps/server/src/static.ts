import { readFileSync, readdirSync } from 'node:fs';
import { extname, join } from 'node:path';

interface WebFile {
  body: Buffer;
  type: string;
}
export type WebFiles = Map<string, WebFile>;

const TYPES: Record<string, string> = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.webmanifest': 'application/manifest+json',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
};

/**
 * Read the web app into memory once. Requests are answered from this fixed
 * list only, so no request path ever reaches the file system.
 */
export function loadWeb(webDir: string, iconDir: string): WebFiles {
  const files: WebFiles = new Map();
  const add = (dir: string, prefix: string) => {
    for (const name of readdirSync(dir)) {
      const type = TYPES[extname(name)];
      if (type) files.set(`${prefix}${name}`, { body: readFileSync(join(dir, name)), type });
    }
  };
  add(webDir, '/');
  add(iconDir, '/icons/');
  return files;
}

const SECURITY = {
  'content-security-policy': "default-src 'self'; img-src 'self' data: blob:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
  'x-content-type-options': 'nosniff',
  'referrer-policy': 'no-referrer',
};

export function serveStatic(files: WebFiles, path: string): Response {
  // Any path that is not a file is a screen of the single-page app.
  const file = files.get(path) ?? files.get('/index.html');
  if (!file) return new Response('Not found', { status: 404 });
  return new Response(new Uint8Array(file.body), { headers: { 'content-type': file.type, 'cache-control': 'no-cache', ...SECURITY } });
}
