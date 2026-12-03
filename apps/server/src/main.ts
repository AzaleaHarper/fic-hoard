import { existsSync } from 'node:fs';
import { createApp } from './app.ts';
import { fileURLToPath } from 'node:url';
import { openDb } from './db.ts';
import { listen } from './serve.ts';
import { loadWeb } from './static.ts';

const port = Number(process.env.PORT ?? 8787);
const host = process.env.HOST ?? '127.0.0.1';
const dbPath = process.env.FICHOARD_DB ?? 'fic-hoard.db';
// Behind a reverse proxy the client address is in X-Forwarded-For; trust it only when told to.
// TRUST_PROXY is how many proxies stand in front (1 for the usual single one).
const trustProxy = Math.max(0, Math.floor(Number(process.env.TRUST_PROXY ?? 0)) || 0);

// The app as built for the browser (apps/app, `bash tool/build-web.sh` there): served from where
// FICHOARD_WEB says, or from where that build leaves it. Without one, the server is the API alone.
const built = fileURLToPath(new URL('../../app/build/web', import.meta.url));
const webDir = process.env.FICHOARD_WEB ?? (existsSync(`${built}/flutter_bootstrap.js`) ? built : undefined);
const web = webDir === undefined ? undefined : loadWeb(webDir, process.env.FICHOARD_ICONS ?? fileURLToPath(new URL('../../../assets', import.meta.url)));

// SIGNUP = open | invite | closed. (ALLOW_SIGNUP=0 is the older spelling of "closed".)
const signup = process.env.ALLOW_SIGNUP === '0' ? 'closed' : (process.env.SIGNUP ?? 'open');
if (signup !== 'open' && signup !== 'invite' && signup !== 'closed') throw new Error(`SIGNUP must be open, invite or closed (got "${signup}")`);

const admins = (process.env.FICHOARD_ADMINS ?? '').split(',').map((a) => a.trim()).filter(Boolean);

const app = createApp({ db: openDb(dbPath), signup, web, contact: process.env.FICHOARD_CONTACT, admins, invitesPerUser: Number(process.env.FICHOARD_INVITES_PER_USER ?? 0) || 0 });

const server = await listen(app, port, host, trustProxy);
// The port it is really on: PORT=0 asks the system for a free one, and whoever started the server
// (a test, a script) reads it from this line.
const address = server.address();
console.log(`fic-hoard server on http://${host}:${typeof address === 'object' && address ? address.port : port} (db: ${dbPath})`);
if (!web) console.log('  the API alone: the app is not built for the browser here (bash apps/app/tool/build-web.sh)');
