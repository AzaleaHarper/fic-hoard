// Build the content script.
//   node packages/content/build.mjs
// Writes packages/content/dist/fic-hoard.user.js (the userscript), content.test.js (for the UI suite),
// and the page reader the Android app carries (apps/android/app/src/main/assets/reader-page.js).
import { build } from 'esbuild';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const dir = new URL('.', import.meta.url);
const { version } = JSON.parse(readFileSync(new URL('./package.json', dir), 'utf8'));
const REPO = 'https://github.com/AzaleaHarper/fic-hoard';

const header = `// ==UserScript==
// @name         Fic Hoard
// @namespace    ${REPO}
// @version      ${version}
// @description  Tracks your reading on Archive of Our Own and FanFiction.Net in your Fic Hoard: progress as you read, and your shelves shown on listings. Sends what describes a fic (title, tags, counts, the author's summary), never fic text.
// @homepageURL  ${REPO}
// @supportURL   ${REPO}/issues
// @downloadURL  ${REPO}/releases/latest/download/fic-hoard.user.js
// @updateURL    ${REPO}/releases/latest/download/fic-hoard.user.js
// @license      AGPL-3.0-only
// @match        https://archiveofourown.org/*
// @match        https://www.fanfiction.net/*
// @match        https://m.fanfiction.net/*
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
await build({ ...common, entryPoints: [at('./src/userscript.ts')], outfile: at('./dist/fic-hoard.user.js'), banner: { js: header } });
await build({ ...common, entryPoints: [at('./src/testing.ts')], outfile: at('./dist/content.test.js') });
await build({ ...common, entryPoints: [at('./src/page.ts')], outfile: at('../../apps/android/app/src/main/assets/reader-page.js'), minify: true });
console.log(`built fic-hoard.user.js and the Android page reader ${version}`);
