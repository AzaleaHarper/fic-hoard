// Build the content script.
//   node packages/content/build.mjs
// Writes packages/content/dist/fic-hoard.user.js (the userscript) and content.test.js (for the UI suite).
import { build } from 'esbuild';
import { readFileSync } from 'node:fs';

const dir = new URL('.', import.meta.url);
const { version } = JSON.parse(readFileSync(new URL('./package.json', dir), 'utf8'));
const REPO = 'https://github.com/AzaleaHarper/fic-hoard';

const header = `// ==UserScript==
// @name         Fic Hoard
// @namespace    ${REPO}
// @version      ${version}
// @description  Tracks your reading on Archive of Our Own and FanFiction.Net in your Fic Hoard: progress as you read, and your shelves shown on listings. Sends titles, tags and counts only, never story text.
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
// @run-at       document-idle
// @noframes
// ==/UserScript==
`;

const common = { bundle: true, format: 'iife', target: 'es2020', legalComments: 'none', logLevel: 'warning' };
await build({ ...common, entryPoints: [new URL('./src/userscript.ts', dir).pathname], outfile: new URL('./dist/fic-hoard.user.js', dir).pathname, banner: { js: header } });
await build({ ...common, entryPoints: [new URL('./src/testing.ts', dir).pathname], outfile: new URL('./dist/content.test.js', dir).pathname });
console.log(`built fic-hoard.user.js ${version}`);
