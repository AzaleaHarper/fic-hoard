// The Android app is released as one file for each kind of processor. What signs them names
// them and hands back all of them or none (apps/app/tool/sign-apks.sh); what attaches them to a
// release (.github/release-app.sh) attaches every one or none; the build a release makes is the
// build CI makes; and the README names each file a reader may have to choose. Tried here on
// made-up files, with Android's tools and `gh` played by scripts that do only what a test needs
// of them (CI's App run signs the real files with the real tools, on every push).
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';

const root = new URL('../../../', import.meta.url);
const at = (path: string): string => fileURLToPath(new URL(path, root));
const text = (path: string): string => readFileSync(at(path), 'utf8');

const kinds = ['armeabi-v7a', 'arm64-v8a', 'x86_64'];
const names = (version: string): string[] => kinds.map((kind) => `fic-hoard-${version}-${kind}.apk`);

/** A release's publishing step, with `kept` in the folder of signed files. What it said, how it ended, what it asked of gh. */
function attach(kept: string[], repository: string): { status: number | null; said: string; asked: string[] } {
  const work = mkdtempSync(join(tmpdir(), 'release-app-'));
  const signed = join(work, 'app');
  mkdirSync(signed);
  for (const name of kept) writeFileSync(join(signed, name), 'not an app');
  const bin = join(work, 'bin');
  mkdirSync(bin);
  writeFileSync(join(bin, 'gh'), `#!/usr/bin/env bash\nprintf '%s\\n' "$*" >> "${join(work, 'asked')}"\n`);
  chmodSync(join(bin, 'gh'), 0o755);
  const run = spawnSync('bash', [at('.github/release-app.sh'), '9.8.7', signed], {
    encoding: 'utf8',
    env: { PATH: `${bin}:${process.env.PATH}`, GITHUB_REF_NAME: 'v9.8.7', GITHUB_REPOSITORY: repository, GH_TOKEN: 'none' },
  });
  const asked = existsSync(join(work, 'asked')) ? readFileSync(join(work, 'asked'), 'utf8').trim().split('\n') : [];
  return { status: run.status, said: `${run.stdout}${run.stderr}`, asked: asked.map((line) => line.replaceAll(`${signed}/`, '')) };
}

const ours = 'AzaleaHarper/fic-hoard';

/** What a made-up built file is, where it is not what a release's file should be. */
type Built = { number?: number; version?: string; holds?: string[] };
const key = 'ab'.repeat(32);

/**
 * The signing of a release's files (apps/app/tool/sign-apks.sh, version 9.8.7), with Android's
 * tools played by scripts: a made-up built file holds what `aapt2 dump badging` says of a real
 * one, "signing" copies it, and the signed file's certificate is `signedWith`. What it said, how
 * it ended, the files it handed back, and whether anything was signed at all.
 */
function sign(built: Record<string, Built>, signedWith = key, version = '9.8.7'): { status: number | null; said: string; handed: string[]; signed: boolean } {
  const work = mkdtempSync(join(tmpdir(), 'sign-apks-'));
  const tools = join(work, 'sdk', 'build-tools', '36.0.0');
  mkdirSync(tools, { recursive: true });
  const tool = (name: string, script: string): void => {
    writeFileSync(join(tools, name), `#!/usr/bin/env bash\n${script}\n`);
    chmodSync(join(tools, name), 0o755);
  };
  tool('zipalign', 'exit 0');
  tool('apksigner', [
    'echo "$1" >> "$FAKE_LOG"',
    'if [ "$1" = sign ]; then',
    '  while [ $# -gt 1 ]; do [ "$1" = --out ] && out="$2"; shift; done',
    '  cp "$1" "$out"',
    'else',
    '  echo "Signer #1 certificate DN: CN=made up"',
    '  echo "Signer #1 certificate SHA-256 digest: $FAKE_SIGNED_WITH"',
    'fi',
  ].join('\n'));
  tool('aapt2', 'cat "$3"');
  const from = join(work, 'built');
  mkdirSync(from);
  for (const [kind, { number = 90807, version: named = '9.8.7', holds = [kind] }] of Object.entries(built)) {
    const code = holds.length ? `native-code: ${holds.map((one) => `'${one}'`).join(' ')}\n` : '';
    writeFileSync(
      join(from, `app-${kind}-release.apk`),
      `package: name='app.fichoard' versionCode='${number}' versionName='${named}' platformBuildVersionName='15' platformBuildVersionCode='35' compileSdkVersion='35' compileSdkVersionCodename='15'\nsdkVersion:'26'\ntargetSdkVersion:'35'\n${code}`,
    );
  }
  const to = join(work, 'signed');
  const run = spawnSync('bash', [at('apps/app/tool/sign-apks.sh'), from, to, version], {
    encoding: 'utf8',
    env: {
      PATH: process.env.PATH,
      ANDROID_HOME: join(work, 'sdk'),
      ANDROID_KEYSTORE_FILE: join(work, 'no.keystore'),
      ANDROID_KEYSTORE_PASSWORD: 'made-up',
      ANDROID_KEY_ALIAS: 'fichoard',
      ANDROID_KEY_PASSWORD: 'made-up',
      SIGNER: key,
      FAKE_SIGNED_WITH: signedWith,
      FAKE_LOG: join(work, 'log'),
    },
  });
  return { status: run.status, said: `${run.stdout}${run.stderr}`, handed: existsSync(to) ? readdirSync(to).sort() : [], signed: existsSync(join(work, 'log')) };
}

const right = (): Record<string, Built> => Object.fromEntries(kinds.map((kind) => [kind, {}]));

test('the app is three files, named by version and kind of processor', () => {
  const run = spawnSync('bash', [at('apps/app/tool/sign-apks.sh'), '--names', '1.2.3'], { encoding: 'utf8' });
  assert.equal(run.status, 0, run.stderr);
  assert.deepEqual(run.stdout.trim().split('\n'), names('1.2.3'));
});

test('every file of the app is signed, and handed back under its name in the release', () => {
  const run = sign(right());
  assert.equal(run.status, 0, run.said);
  assert.deepEqual(run.handed, names('9.8.7').sort());
  for (const kind of kinds) assert.ok(run.said.includes(`fic-hoard-9.8.7-${kind}.apk: ${kind}, version 9.8.7, build 90807, `), run.said);
});

test('a file with another build number than the version gives is refused, and no file is handed back', () => {
  // What a build split by processor gives a file when left to itself: a thousand or more on top, another amount for each kind.
  for (const [kind, more] of [['armeabi-v7a', 1000], ['arm64-v8a', 2000], ['x86_64', 4000]] as const) {
    const run = sign({ ...right(), [kind]: { number: 90807 + more } });
    assert.equal(run.status, 1, kind);
    assert.deepEqual(run.handed, [], kind);
    assert.ok(run.said.endsWith(`fic-hoard-9.8.7-${kind}.apk has build number ${90807 + more}, not 90807\n`), run.said);
  }
  // The version's own number, digit by digit: 9 × 10000 + 8 × 100 + 7, and 10.0.0 after 9.99.99.
  assert.equal(sign({ ...right(), 'x86_64': { number: 9807 } }).status, 1);
  const ten = Object.fromEntries(kinds.map((kind) => [kind, { number: 100000, version: '10.0.0' }]));
  assert.equal(sign(ten, key, '10.0.0').status, 0);
  const eights = Object.fromEntries(kinds.map((kind) => [kind, { number: 808, version: '0.08.08' }]));
  assert.equal(sign(eights, key, '0.08.08').status, 0, 'a part written with a nought before it is still a number in tens');
});

test('a file that holds the code of another kind of processor, or of more than its own, is refused', () => {
  for (const [holds, says] of [
    [['arm64-v8a', 'x86_64'], "holds the code of 'arm64-v8a' 'x86_64', not of arm64-v8a alone"],
    [['x86_64'], "holds the code of 'x86_64', not of arm64-v8a alone"],
    [[], 'holds the code of no processor, not of arm64-v8a alone'],
  ] as const) {
    const run = sign({ ...right(), 'arm64-v8a': { holds: [...holds] } });
    assert.equal(run.status, 1, says);
    assert.deepEqual(run.handed, [], says);
    assert.ok(run.said.endsWith(`fic-hoard-9.8.7-arm64-v8a.apk ${says}\n`), run.said);
  }
});

test('a file of another version than the release is refused', () => {
  const run = sign({ ...right(), 'armeabi-v7a': { version: '9.8.6' } });
  assert.equal(run.status, 1);
  assert.deepEqual(run.handed, []);
  assert.ok(run.said.endsWith('fic-hoard-9.8.7-armeabi-v7a.apk is version 9.8.6, not 9.8.7\n'), run.said);
  const none = sign(right(), key, '9.8');
  assert.equal(none.status, 1);
  assert.equal(none.signed, false);
  assert.equal(none.said, 'not a version: 9.8\n');
});

test('a kind of processor that was not built, or one built that is not known, is refused before anything is signed', () => {
  for (const kind of kinds) {
    const run = sign(Object.fromEntries(kinds.filter((one) => one !== kind).map((one) => [one, {}])));
    assert.equal(run.status, 1, kind);
    assert.equal(run.signed, false, kind);
    assert.match(run.said, new RegExp(`^the app was not built for ${kind}: there is no .*/app-${kind}-release\\.apk\\n$`), kind);
  }
  const more = sign({ ...right(), riscv64: {} });
  assert.equal(more.status, 1);
  assert.equal(more.signed, false);
  assert.equal(more.said, 'the app was built for a kind of processor that is not known here: app-riscv64-release.apk\n');
});

test('files signed with another key than the project\'s are not handed back', () => {
  const run = sign(right(), 'cd'.repeat(32));
  assert.equal(run.status, 1);
  assert.deepEqual(run.handed, []);
  assert.ok(run.said.endsWith("the app is not signed with the project's key\n"), run.said);
});

test('a release attaches every file of the app, in one go', () => {
  const all = attach(names('9.8.7'), ours);
  assert.equal(all.status, 0, all.said);
  assert.deepEqual(all.asked, [`release upload v9.8.7 ${names('9.8.7').join(' ')} --clobber`]);
  // What else is in the folder is not the app.
  const more = attach([...names('9.8.7'), 'fic-hoard-9.8.7.apk', 'fic-hoard-9.8.6-arm64-v8a.apk', 'fic-hoard-9.8.7-riscv64.apk'], ours);
  assert.deepEqual(more.asked, [`release upload v9.8.7 ${names('9.8.7').join(' ')} --clobber`]);
});

test('with one file of the app missing, a release attaches none of it and fails, saying which', () => {
  for (const missing of names('9.8.7')) {
    const run = attach(names('9.8.7').filter((name) => name !== missing), ours);
    assert.equal(run.status, 1, missing);
    assert.deepEqual(run.asked, [], missing);
    assert.match(run.said, new RegExp(`no signed app to attach: ${missing.replaceAll('.', '\\.')}\\n$`), missing);
  }
  const none = attach([], ours);
  assert.equal(none.status, 1);
  assert.deepEqual(none.asked, []);
  assert.match(none.said, new RegExp(`no signed app to attach: ${names('9.8.7').join(' ').replaceAll('.', '\\.')}\\n$`));
});

test('a fork, with no signing key and so no app, releases the browser script alone; a part of the app is a fault there too', () => {
  const none = attach([], 'someone/fic-hoard');
  assert.equal(none.status, 0, none.said);
  assert.deepEqual(none.asked, []);
  const part = attach(names('9.8.7').slice(0, 2), 'someone/fic-hoard');
  assert.equal(part.status, 1);
  assert.deepEqual(part.asked, []);
});

test('the app CI builds and signs is the app a release builds and signs', () => {
  const built = (workflow: string): string[] => [...text(`.github/workflows/${workflow}`).matchAll(/flutter build apk --release[^\n]*/g)].map((found) => found[0]);
  const release = built('release.yml');
  assert.deepEqual(release, ['flutter build apk --release --split-per-abi -P force-version-code-ignoring-abi=true']);
  assert.deepEqual(built('app.yml'), release);
  for (const workflow of ['release.yml', 'app.yml']) assert.match(text(`.github/workflows/${workflow}`), /tool\/sign-apks\.sh/, workflow);
  // Every file the build makes goes to the job that signs, which refuses a kind it does not know.
  assert.match(text('.github/workflows/release.yml'), /path: apps\/app\/build\/app\/outputs\/flutter-apk\/app-\*-release\.apk\n/);
  assert.match(text('.github/workflows/release.yml'), /bash \.github\/release-app\.sh "\$version" app\n/);
});

test('the README names the file for each kind of processor', () => {
  const readme = text('README.md').replace(/\s+/g, ' ');
  for (const name of names('<version>')) assert.ok(readme.includes(`\`${name}\``), name);
  assert.ok(!readme.includes('`fic-hoard-<version>.apk`'), 'the one file there used to be');
});
