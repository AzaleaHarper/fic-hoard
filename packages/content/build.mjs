// Build the content script.
//   node packages/content/build.mjs
//   node packages/content/build.mjs --check   (changes nothing; fails if the app's page reader is stale)
// Writes packages/content/dist/fic-hoard.user.js (the userscript), content.test.js (for tests/script),
// and the page reader the apps carry: apps/android/app/src/main/assets/reader-page.js, and
// apps/app/assets/reader-page.js, which is committed (the Flutter app is tested and built without Node).
import { build } from 'esbuild';
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { adapters } from '../core/src/index.ts';

const dir = new URL('.', import.meta.url);
const { version } = JSON.parse(readFileSync(new URL('./package.json', dir), 'utf8'));
const REPO = 'https://github.com/AzaleaHarper/fic-hoard';

// Every site there is an adapter for, by name: "A, B and C". (A site added to the adapters is in
// what the script says of itself without being written here; where it runs is the @match lines.)
const names = adapters.map((adapter) => adapter.name);
const sites = names.length > 1 ? `${names.slice(0, -1).join(', ')} and ${names.at(-1)}` : names.join('');

const header = `// ==UserScript==
// @name         Fic Hoard
// @namespace    ${REPO}
// @version      ${version}
// @description  Tracks your reading on ${sites} in your Fic Hoard: progress as you read, and your shelves shown on listings. Sends what describes a fic (title, tags, counts, the author's summary), never fic text.
// @homepageURL  ${REPO}
// @supportURL   ${REPO}/issues
// @downloadURL  ${REPO}/releases/latest/download/fic-hoard.user.js
// @updateURL    ${REPO}/releases/latest/download/fic-hoard.user.js
// @license      AGPL-3.0-only
// @match        https://archiveofourown.org/*
// @match        https://www.fanfiction.net/*
// @match        https://m.fanfiction.net/*
// @match        https://forums.spacebattles.com/*
// @match        https://forum.spacebattles.com/*
// @match        https://forums.sufficientvelocity.com/*
// @grant        GM_getValue
// @grant        GM_setValue
// @grant        GM_deleteValue
// @grant        GM_registerMenuCommand
// @grant        GM_xmlhttpRequest
// @connect      *
// @sandbox      DOM
// @inject-into  content
// @run-at       document-idle
// @noframes
// ==/UserScript==
`;

const common = { bundle: true, format: 'iife', target: 'es2020', legalComments: 'none', logLevel: 'warning' };
const at = (path) => fileURLToPath(new URL(path, dir)); // (a folder with a space in its name is still a folder)
const pageReader = { ...common, entryPoints: [at('./src/page.ts')], minify: true };
const inApp = at('../../apps/app/assets/reader-page.js');
const { outputFiles } = await build({ ...pageReader, write: false });
if (process.argv.includes('--check')) {
  let carried = '';
  try { carried = readFileSync(inApp, 'utf8'); } catch { /* not built yet */ }
  if (carried !== outputFiles[0].text) {
    console.error('apps/app/assets/reader-page.js is not what packages/content builds now. Run: node packages/content/build.mjs');
    process.exit(1);
  }
  process.exit(0);
}
await build({ ...common, entryPoints: [at('./src/userscript.ts')], outfile: at('./dist/fic-hoard.user.js'), banner: { js: header } });
await build({ ...common, entryPoints: [at('./src/testing.ts')], outfile: at('./dist/content.test.js') });
await build({ ...pageReader, outfile: at('../../apps/android/app/src/main/assets/reader-page.js') });
writeFileSync(inApp, outputFiles[0].text);
console.log(`built fic-hoard.user.js and the apps' page reader ${version}`);
