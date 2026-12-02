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
 */
import { createHash } from 'node:crypto';
import { cpSync, existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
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

async function fetched(from: string, path: string): Promise<Buffer> {
  const kept = join(cache, path);
  if (existsSync(kept)) return readFileSync(kept);
  const answer = await fetch(from + path);
  if (!answer.ok) throw new Error(`${from}${path}: HTTP ${answer.status}`);
  const body = Buffer.from(await answer.arrayBuffer());
  mkdirSync(dirname(kept), { recursive: true });
  // Whole or not at all: a fetch cut short never looks like a kept file.
  writeFileSync(`${kept}.part`, body);
  renameSync(`${kept}.part`, kept);
  return body;
}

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
