// The pictures the README shows. Each is a file of this repository, light enough for a phone's
// connection, and told in words to a reader who cannot see it. And the screens among them are
// the ones apps/app/tool/readme-pictures.sh draws, which the app's check holds to what it draws today:
// a screen shown that the script does not draw would stay as it is while the app moves on.
import assert from 'node:assert/strict';
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { test } from 'node:test';

const repository = new URL('../../../', import.meta.url);
const readme = readFileSync(new URL('README.md', repository), 'utf8');
const script = readFileSync(new URL('../../app/tool/readme-pictures.sh', import.meta.url), 'utf8');
const screensOfTheApp = readFileSync(new URL('../../app/test/helpers/screens.dart', import.meta.url), 'utf8');

/** Where the screens' pictures are kept, from the top of the repository. */
const kept = 'docs/pictures/';
/** The most a picture may weigh, and the fewest letters that say what it shows. */
const heaviest = 300_000;
const fewest = 60;

type Picture = { src: string; alt: string };

/** Every picture a Markdown page shows: an `<img>`, or `![words](file)`. */
function pictures(page: string): Picture[] {
  const tags = [...page.matchAll(/<img\b[^>]*>/g)].map(([tag]) => ({
    src: /\ssrc="([^"]*)"/.exec(tag)?.[1] ?? '',
    alt: /\salt="([^"]*)"/.exec(tag)?.[1] ?? '',
  }));
  const marks = [...page.matchAll(/!\[([^\]]*)\]\(([^)\s]*)[^)]*\)/g)].map(([, alt, src]) => ({ src: src!, alt: alt! }));
  return [...tags, ...marks];
}

/** The name the test that draws every screen gives a screen's picture (test/pictures_test.dart). */
const fileOf = (screen: string) => `${screen.toLowerCase().replace(/[^a-z0-9]+/g, '-')}.png`;

/** The screens a copy of tool/readme-pictures.sh draws: its `screens=(…)` line. */
function drawnBy(text: string): string[] {
  const list = /^screens=\((.*)\)$/m.exec(text)?.[1] ?? '';
  return [...list.matchAll(/'([^']*)'/g)].map(([, screen]) => screen!);
}

/**
 * What is wrong with the pictures `page` shows: `weighs` says how many bytes the file at a path
 * is (null: there is none), `drawn` are the screens the script draws, `lying` the files kept
 * for them.
 */
function wrong(page: string, weighs: (path: string) => number | null, drawn: string[], lying: string[]): string[] {
  const shown = pictures(page);
  const found: string[] = [];
  for (const { src, alt } of shown) {
    const bytes = /^[a-z]+:|^\/|\.\./.test(src) ? null : weighs(src);
    if (bytes === null) found.push(`${src}: not a file of this repository`);
    else if (bytes > heaviest) found.push(`${src}: ${bytes} bytes, more than ${heaviest}`);
    if (alt.trim().length < fewest) found.push(`${src}: fewer than ${fewest} letters for a reader who cannot see it`);
    if (shown.filter((other) => other.alt === alt).length > 1) found.push(`${src}: told in the same words as another picture`);
  }
  const screens = shown.filter(({ src }) => src.startsWith(kept)).map(({ src }) => src.slice(kept.length));
  const files = drawn.map(fileOf);
  for (const file of screens) if (!files.includes(file)) found.push(`${kept}${file}: shown, and not drawn by tool/readme-pictures.sh`);
  for (const file of files) if (!screens.includes(file)) found.push(`${kept}${file}: drawn by tool/readme-pictures.sh, and not shown`);
  for (const file of lying) if (!screens.includes(file)) found.push(`${kept}${file}: kept, and not shown`);
  return found;
}

const weighs = (path: string) => statSync(new URL(path, repository), { throwIfNoEntry: false })?.size ?? null;
const lying = readdirSync(new URL(kept, repository));
const asItIs = () => wrong(readme, weighs, drawnBy(script), lying);

test('the README shows the app: its mascot and three screens (this check reads them)', () => {
  assert.equal(pictures(readme).length, 4);
  assert.equal(drawnBy(script).length, 3);
  assert.deepEqual(lying.length, 3);
});

test('every picture in the README is a file here, light, told in words, and the screens are the ones held to the app', () => {
  assert.deepEqual(asItIs(), []);
});

test('a screen the script draws is a screen of the app, named as the app names it', () => {
  for (const screen of drawnBy(script)) {
    assert.ok(screensOfTheApp.includes(`\n  '${screen}': `), `"${screen}" is no screen in test/helpers/screens.dart`);
  }
  // (The script's own way to a picture's name is tried by running it: tool/check.sh.)
  assert.equal(fileOf('discover, what is suggested'), 'discover-what-is-suggested.png');
  assert.equal(fileOf('the reader, the site’s own page'), 'the-reader-the-site-s-own-page.png');
});

// The same check, on a README or a script that is wrong in one way: it says so, and only that.
const first = pictures(readme).find(({ src }) => src.startsWith(kept))!;

test('a picture nobody can be told of is found', () => {
  const page = readme.replace(first.alt, 'The hoard.');
  assert.notEqual(page, readme);
  assert.deepEqual(wrong(page, weighs, drawnBy(script), lying), [`${first.src}: fewer than ${fewest} letters for a reader who cannot see it`]);
  const none = readme.replace(` alt="${first.alt}"`, '');
  assert.notEqual(none, readme);
  assert.deepEqual(wrong(none, weighs, drawnBy(script), lying), [`${first.src}: fewer than ${fewest} letters for a reader who cannot see it`]);
});

test('two pictures told in the same words are found', () => {
  const [, second] = pictures(readme).filter(({ src }) => src.startsWith(kept));
  const page = readme.replace(second!.alt, first.alt);
  assert.deepEqual(wrong(page, weighs, drawnBy(script), lying), [first.src, second!.src].map((src) => `${src}: told in the same words as another picture`));
});

test('a picture that is no file here, or lies outside the repository, is found', () => {
  const gone = wrong(readme, (path) => (path === first.src ? null : weighs(path)), drawnBy(script), lying);
  assert.deepEqual(gone, [`${first.src}: not a file of this repository`]);
  for (const elsewhere of ['https://example.org/hoard.png', '/etc/hostname', '../hoard.png']) {
    const page = readme.replace('src="assets/icon-128.png"', `src="${elsewhere}"`);
    assert.notEqual(page, readme);
    assert.deepEqual(wrong(page, () => 1, drawnBy(script), lying), [`${elsewhere}: not a file of this repository`]);
  }
});

test('a picture too heavy is found, and one at the limit is let be', () => {
  const at = (bytes: number) => wrong(readme, (path) => (path === first.src ? bytes : weighs(path)), drawnBy(script), lying);
  assert.deepEqual(at(heaviest), []);
  assert.deepEqual(at(heaviest + 1), [`${first.src}: ${heaviest + 1} bytes, more than ${heaviest}`]);
});

test('a screen shown that the script does not draw, one drawn and not shown, one kept and not shown: each is found', () => {
  const [gone, ...rest] = drawnBy(script);
  assert.deepEqual(wrong(readme, weighs, rest, lying), [`${kept}${fileOf(gone!)}: shown, and not drawn by tool/readme-pictures.sh`]);
  assert.deepEqual(wrong(readme, weighs, [...drawnBy(script), 'privacy'], lying), [`${kept}privacy.png: drawn by tool/readme-pictures.sh, and not shown`]);
  assert.deepEqual(wrong(readme, weighs, drawnBy(script), [...lying, 'people.png']), [`${kept}people.png: kept, and not shown`]);
});

test('a picture written as Markdown writes one is read too', () => {
  assert.deepEqual(pictures('Before ![A dragon asleep on books](assets/icon.svg "Fluffnir") after'), [{ src: 'assets/icon.svg', alt: 'A dragon asleep on books' }]);
});
