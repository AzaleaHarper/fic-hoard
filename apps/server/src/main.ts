import { createServer } from 'node:http';
import { createApp } from './app.ts';
import { fileURLToPath } from 'node:url';
import { openDb } from './db.ts';
import { loadWeb } from './static.ts';

const port = Number(process.env.PORT ?? 8787);
const host = process.env.HOST ?? '127.0.0.1';
const dbPath = process.env.FICHOARD_DB ?? 'fic-hoard.db';
// Behind a reverse proxy the client address is in X-Forwarded-For; trust it only when told to.
const trustProxy = process.env.TRUST_PROXY === '1';

const web = loadWeb(
  process.env.FICHOARD_WEB ?? fileURLToPath(new URL('../../web', import.meta.url)),
  process.env.FICHOARD_ICONS ?? fileURLToPath(new URL('../../../assets', import.meta.url)),
);

// SIGNUP = open | invite | closed. (ALLOW_SIGNUP=0 is the older spelling of "closed".)
const signup = process.env.ALLOW_SIGNUP === '0' ? 'closed' : (process.env.SIGNUP ?? 'open');
if (signup !== 'open' && signup !== 'invite' && signup !== 'closed') throw new Error(`SIGNUP must be open, invite or closed (got "${signup}")`);

const app = createApp({ db: openDb(dbPath), signup, web, contact: process.env.FICHOARD_CONTACT });

createServer(async (req, res) => {
  const chunks: Buffer[] = [];
  let size = 0;
  for await (const c of req) {
    size += (c as Buffer).length;
    if (size > 300 * 1024) {
      res.writeHead(413).end();
      return;
    }
    chunks.push(c as Buffer);
  }
  const headers = new Headers();
  for (const [k, v] of Object.entries(req.headers)) if (typeof v === 'string') headers.set(k, v);
  const forwarded = trustProxy ? headers.get('x-forwarded-for')?.split(',')[0]?.trim() : undefined;
  const ip = forwarded || req.socket.remoteAddress || '';
  const method = req.method ?? 'GET';
  const request = new Request(`http://${req.headers.host ?? 'localhost'}${req.url ?? '/'}`, {
    method,
    headers,
    body: method === 'GET' || method === 'HEAD' ? undefined : Buffer.concat(chunks),
  });
  const response = await app.handle(request, ip);
  res.writeHead(response.status, Object.fromEntries(response.headers));
  res.end(Buffer.from(await response.arrayBuffer()));
}).listen(port, host, () => console.log(`fic-hoard server on http://${host}:${port} (db: ${dbPath})`));
