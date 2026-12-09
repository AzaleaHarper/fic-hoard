/**
 * Puts the fonts the web app may need for writing it has no font of its own for (Chinese,
 * Japanese, Korean, Arabic, emoji, …) beside the built app, so that they come from the same
 * server as the app and never from anyone else's.
 *
 *   node apps/app/tool/web-fonts.ts            after `flutter build web` (tool/build-web.sh does both): fills build/web/fonts
 *   node apps/app/tool/web-fonts.ts --update   after a Flutter upgrade changed the list: rewrites the lock
 *
 * Which fonts: exactly those the built app names (the drawing engine's own list). Each file is
 * checked against web-fonts.lock.json, so what is served is what was looked at when the lock
 * was written. Files are fetched once and kept in .cache/web-fonts at the top of the repo.
 *
 * This is hundreds of files from one host, and where nothing is kept (a build of the server's
 * image) all of them at every build: a file the network let down, or that the host said "not
 * now" to, is asked for again before the build is given up.
 */
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, realpathSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { setDefaultAutoSelectFamilyAttemptTimeout } from 'node:net';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const built = join(here, '..', 'build', 'web');
const lockFile = join(here, 'web-fonts.lock.json');
const cache = join(here, '..', '..', '..', '.cache', 'web-fonts');
/** Where the app looks for them: `fontFallbackBaseUrl` in web/flutter_bootstrap.js. */
const served = join(built, 'fonts');

interface Lock {
  /** Where the files were fetched from when the lock was written. */
  from: string;
  /** Each file's path, and the SHA-256 of what is in it. */
  files: Record<string, string>;
}

const sha256 = (body: Uint8Array) => createHash('sha256').update(body).digest('hex');

/** The font files the built app can ask for, as its drawing engine names them. */
function named(): string[] {
  const app = join(built, 'main.dart.js');
  if (!existsSync(app)) throw new Error(`No built app at ${built}: run "bash apps/app/tool/build-web.sh".`);
  const found = readFileSync(app, 'utf8').matchAll(/"([a-z0-9]+\/v\d+\/[A-Za-z0-9_-]+(?:\.\d+)?\.(?:woff2|ttf|otf))"/g);
  const paths = [...new Set([...found].map((match) => match[1]!))].sort();
  if (paths.length < 100) throw new Error(`Only ${paths.length} fonts are named in the built app: the way they are listed has changed.`);
  return paths;
}

/** An answer that asking again will not change. */
export class Refused extends Error {}

/**
 * Asks, and when that fails asks again after a pause, up to `tries` times in all: the last
 * failure is then the answer. What was {@link Refused} is not asked for again.
 */
export async function patiently<T>(
  ask: () => Promise<T>,
  {
    tries = 4,
    pause = (attempt: number) => new Promise<void>((done) => setTimeout(done, attempt * 2000)),
  }: { tries?: number; pause?: (attempt: number) => Promise<void> } = {},
): Promise<T> {
  for (let attempt = 1; ; attempt++) {
    try {
      return await ask();
    } catch (failure) {
      if (failure instanceof Refused || attempt >= tries) throw failure;
      const why = failure instanceof Error ? ((failure.cause as { code?: string } | undefined)?.code ?? failure.message) : String(failure);
      console.warn(`Asked ${attempt} of ${tries} times and failed (${why}): asking again.`);
      await pause(attempt);
    }
  }
}

/** All of what is at `address`. A "no" from the host is {@link Refused}; "not now", or a file cut short, is not. */
export async function asked(address: string, ask: (address: string) => Promise<Response> = fetch): Promise<Buffer> {
  const answer = await ask(address);
  if (answer.ok) return Buffer.from(await answer.arrayBuffer());
  const problem = `${address}: HTTP ${answer.status}`;
  // (Too many at once, or trouble of the host's own: it may well answer the next time.)
  throw answer.status === 429 || answer.status >= 500 ? new Error(problem) : new Refused(problem);
}

async function fetched(from: string, path: string): Promise<Buffer> {
  const kept = join(cache, path);
  if (existsSync(kept)) return readFileSync(kept);
  const body = await patiently(() => asked(from + path));
  mkdirSync(dirname(kept), { recursive: true });
  // Whole or not at all: a fetch cut short never looks like a kept file.
  writeFileSync(`${kept}.part`, body);
  renameSync(`${kept}.part`, kept);
  return body;
}

async function main(): Promise<void> {
  // Node gives each address of a host a quarter of a second to answer before it tries the next,
  // and gives up when there is no next: too little for a machine far from the host, or busy.
  setDefaultAutoSelectFamilyAttemptTimeout(5000);
  const update = process.argv.includes('--update');
  const paths = named();
  const lock: Lock = existsSync(lockFile) ? JSON.parse(readFileSync(lockFile, 'utf8')) : { from: 'https://fonts.gstatic.com/s/', files: {} };

  if (!update) {
    const locked = Object.keys(lock.files).sort();
    const added = paths.filter((path) => !(path in lock.files));
    const gone = locked.filter((path) => !paths.includes(path));
    if (added.length || gone.length) {
      throw new Error(
        `The built app names other fonts than web-fonts.lock.json (${added.length} new, ${gone.length} gone): ` +
          'Flutter changed its list. Look at the change, then run this with --update.',
      );
    }
  }

  const files: Record<string, string> = {};
  let bytes = 0;
  // One after another over one kept connection: this is hundreds of files from one host.
  for (const path of paths) {
    let body = await fetched(lock.from, path);
    if (!update && sha256(body) !== lock.files[path]) {
      // What was kept may be damaged: once more, from the source.
      rmSync(join(cache, path));
      body = await fetched(lock.from, path);
      if (sha256(body) !== lock.files[path]) throw new Error(`${path} is not the file web-fonts.lock.json was written for.`);
    }
    files[path] = sha256(body);
    bytes += body.length;
  }
  if (update) writeFileSync(lockFile, `${JSON.stringify({ from: lock.from, files }, null, 1)}\n`);

  rmSync(served, { recursive: true, force: true });
  for (const path of paths) {
    mkdirSync(dirname(join(served, path)), { recursive: true });
    cpSync(join(cache, path), join(served, path));
  }
  cpSync(join(here, 'web-fonts-licence.txt'), join(served, 'LICENCE.txt'));
  console.log(`${paths.length} font files (${(bytes / 1e6).toFixed(1)} MB) in ${served}${update ? '; lock rewritten' : ''}`);
}

// (Run as a script: not when its parts are used from elsewhere, as its tests do. Told by the
// file itself, whatever links lead to it.)
if (process.argv[1] && realpathSync(resolve(process.argv[1])) === realpathSync(fileURLToPath(import.meta.url))) await main();
