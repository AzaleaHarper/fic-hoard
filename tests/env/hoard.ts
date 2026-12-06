// The test environment: a Fic Hoard server of its own, started when it is needed and gone when it
// is closed. Its database is in memory, so nothing of one start is there at the next, and nothing
// here knows the address of any server that people use. Every test that needs a server, and every
// look at the app by hand (`npm run env`), uses this.
import { existsSync } from 'node:fs';
import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { fileURLToPath } from 'node:url';
import { createApp, type AppOptions } from '../../apps/server/src/app.ts';
import { openDb } from '../../apps/server/src/db.ts';
import { listen } from '../../apps/server/src/serve.ts';
import { loadWeb, type WebFiles } from '../../apps/server/src/static.ts';

/** The app built for the browser, with its fonts (`bash apps/app/tool/build-web.sh`). */
export const builtWeb = fileURLToPath(new URL('../../apps/app/build/web', import.meta.url));
const icons = fileURLToPath(new URL('../../assets', import.meta.url));

/** True when the app has been built for the browser. */
export const isBuilt = (): boolean => existsSync(`${builtWeb}/flutter_bootstrap.js`) && existsSync(`${builtWeb}/fonts/LICENCE.txt`);

/** The built web app's files, read once: they are the same for every server that serves them. */
export const readWeb = (): WebFiles => loadWeb(builtWeb, icons);

/** The one account every environment starts with. It runs the server, so nothing is closed to it. */
export const reader = { username: 'reader', password: 'correct horse battery' };

export interface Hoard {
  /** Where it listens, e.g. http://127.0.0.1:41873. */
  origin: string;
  /** Asks its API as {@link reader}; throws on any answer that is not a success. */
  api(method: string, path: string, body?: unknown): Promise<any>;
  /** Asks its API as someone else: makes the account `username` (same password) the first time. */
  as(username: string): Promise<Hoard['api']>;
  /** Stops it. Nothing of it remains. */
  close(): Promise<void>;
}

export interface HoardOptions extends Omit<AppOptions, 'db' | 'signup'> {
  /** Who may sign up: anyone, unless a test says otherwise (the environment's reader signs up). */
  signup?: AppOptions['signup'];
  /** The port to listen at; any free one when left out. */
  port?: number;
  /** The address to listen at: this machine only unless said (a phone on the network needs 0.0.0.0). */
  host?: string;
}

export async function startHoard(options: HoardOptions = {}): Promise<Hoard> {
  const { port = 0, host = '127.0.0.1', ...app } = options;
  const server: Server = await listen(createApp({ signup: 'open', admins: [reader.username], contact: 'mailto:keeper@example.org', ...app, db: openDb(':memory:') }), port, host);
  const origin = `http://${host === '0.0.0.0' ? '127.0.0.1' : host}:${(server.address() as AddressInfo).port}`;
  const ask = async (method: string, path: string, body?: unknown, token?: string) => {
    const answer = await fetch(`${origin}/v1${path}`, {
      method,
      headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    if (!answer.ok) throw new Error(`${method} ${path}: ${answer.status} ${await answer.text()}`);
    return answer.status === 204 ? null : answer.json();
  };
  const join = async (username: string): Promise<Hoard['api']> => {
    const { token } = await ask('POST', '/accounts', { username, password: reader.password });
    return (method, path, body) => ask(method, path, body, token);
  };
  return {
    origin,
    api: await join(reader.username),
    as: join,
    close: async () => {
      // A browser keeps its connections open for the next request: they are closed, not waited for.
      const closed = new Promise((done) => server.close(done));
      server.closeAllConnections();
      await closed;
    },
  };
}
