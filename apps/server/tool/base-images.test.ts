// The images the server's image is built on are named in the Dockerfile by what their tags held
// on the day they were written there: a tag is moved whenever its image is built again, and a
// build from the same checkout would otherwise be of something else every time.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { bases, digestToday, held, run } from './base-images.ts';

const a = `sha256:${'a'.repeat(64)}`;
const b = `sha256:${'b'.repeat(64)}`;
const c = `sha256:${'c'.repeat(64)}`;

const dockerfile = [
  '# How it is built.',
  'ARG FLUTTER_VERSION=3.50.1',
  '',
  `FROM debian:bookworm-slim@${a} AS flutter`,
  'RUN git clone https://github.com/flutter/flutter.git /flutter',
  'FROM node:22-alpine AS web-fonts',
  'COPY --from=flutter /src/build/web build/web',
  'FROM scratch AS web',
  'COPY --from=web-fonts /src/build/web /',
  'FROM flutter AS again',
  `FROM --platform=linux/amd64 node:22-alpine@${b}`,
  'CMD ["node", "main.ts"]',
  '',
].join('\n');

test('the images a Dockerfile is built on: not the stages it names itself, not "scratch"', () => {
  assert.deepEqual(bases(dockerfile), [
    { image: 'debian', tag: 'bookworm-slim', digest: a },
    { image: 'node', tag: '22-alpine', digest: null },
    { image: 'node', tag: '22-alpine', digest: b },
  ]);
});

test('each is held at the digest given for its tag; nothing else in the file is touched', () => {
  const now = held(dockerfile, new Map([['node:22-alpine', c]]));

  assert.deepEqual(bases(now), [
    { image: 'debian', tag: 'bookworm-slim', digest: a },
    { image: 'node', tag: '22-alpine', digest: c },
    { image: 'node', tag: '22-alpine', digest: c },
  ]);
  const lines = now.split('\n');
  assert.equal(lines[5], `FROM node:22-alpine@${c} AS web-fonts`);
  assert.equal(lines[10], `FROM --platform=linux/amd64 node:22-alpine@${c}`);
  // (Every other line as it was.)
  assert.deepEqual(
    lines.filter((_, at) => at !== 5 && at !== 10),
    dockerfile.split('\n').filter((_, at) => at !== 5 && at !== 10),
  );
});

test('what a tag holds today is asked of Docker Hub: the list of its images for every kind of machine', async () => {
  const asks: { url: string; method: string; accept: string | null; token: string | null }[] = [];
  const hub = async (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    const headers = new Headers(init?.headers);
    asks.push({ url, method: init?.method ?? 'GET', accept: headers.get('accept'), token: headers.get('authorization') });
    if (url.startsWith('https://auth.docker.io/')) return Response.json({ token: 'let-in' });
    return new Response(null, { status: 200, headers: { 'docker-content-digest': c } });
  };

  assert.equal(await digestToday('node', '22-alpine', hub), c);
  assert.equal(asks.length, 2);
  assert.match(asks[0]!.url, /scope=repository(:|%3A)library(\/|%2F)node(:|%3A)pull/);
  assert.equal(asks[1]!.url, 'https://registry-1.docker.io/v2/library/node/manifests/22-alpine');
  assert.equal(asks[1]!.method, 'HEAD');
  assert.equal(asks[1]!.token, 'Bearer let-in');
  assert.match(asks[1]!.accept ?? '', /application\/vnd\.oci\.image\.index\.v1\+json/);
  assert.match(asks[1]!.accept ?? '', /application\/vnd\.docker\.distribution\.manifest\.list\.v2\+json/);
});

test('a tag the registry does not have, or an answer with no digest, is an error that names the image', async () => {
  const gone = async (input: string | URL | Request) =>
    String(input).startsWith('https://auth.docker.io/') ? Response.json({ token: 't' }) : new Response(null, { status: 404 });
  const mute = async (input: string | URL | Request) =>
    String(input).startsWith('https://auth.docker.io/') ? Response.json({ token: 't' }) : new Response(null, { status: 200 });

  await assert.rejects(digestToday('node', '99-alpine', gone), /node:99-alpine.*404/);
  await assert.rejects(digestToday('node', '22-alpine', mute), /node:22-alpine.*no digest/);
});

test('an image that is not Docker Hub’s own is not guessed at', async () => {
  await assert.rejects(digestToday('ghcr.io/someone/thing', '1', async () => new Response(null)), /ghcr\.io\/someone\/thing/);
});

// How it is run: `node apps/server/tool/base-images.ts [--write] [Dockerfile]`.
const told = () => {
  const said: string[] = [];
  return { said, say: (line: string) => void said.push(line) };
};
const today = (digests: Record<string, string>) => async (image: string, tag: string) => digests[`${image}:${tag}`]!;

test('run with every base as its tag is today: says so, and ends well', async () => {
  const { said, say } = told();
  const file = held(dockerfile, new Map([['node:22-alpine', b]]));

  const ended = await run([], { read: () => file, write: () => assert.fail('nothing to write'), today: today({ 'debian:bookworm-slim': a, 'node:22-alpine': b }), say });

  assert.equal(ended, 0);
  assert.deepEqual(said, ['debian:bookworm-slim: as its tag is today', 'node:22-alpine: as its tag is today']);
});

test('run with a tag moved on, or a base held at nothing: says which and what it is now, and ends badly; nothing is written', async () => {
  const { said, say } = told();

  const ended = await run([], { read: () => dockerfile, write: () => assert.fail('not asked to write'), today: today({ 'debian:bookworm-slim': c, 'node:22-alpine': b }), say });

  assert.equal(ended, 1);
  assert.deepEqual(said, [
    `debian:bookworm-slim: its tag has moved on, to ${c}`,
    `node:22-alpine: not held at what its tag is today, ${b}`,
    'Write them in with --write, then build the image and try it.',
  ]);
});

test('run with --write: the Dockerfile is written with what the tags are today', async () => {
  const { said, say } = told();
  const written: string[] = [];

  const ended = await run(['--write', 'some/Dockerfile'], {
    read: (path) => (path === 'some/Dockerfile' ? dockerfile : assert.fail(path)),
    write: (path, text) => void written.push(path, text),
    today: today({ 'debian:bookworm-slim': c, 'node:22-alpine': b }),
    say,
  });

  assert.equal(ended, 0);
  assert.deepEqual(written, ['some/Dockerfile', held(dockerfile, new Map([['debian:bookworm-slim', c], ['node:22-alpine', b]]))]);
  assert.deepEqual(said, [`debian:bookworm-slim: now ${c}`, `node:22-alpine: now ${b}`]);
});

test('this repository’s own Dockerfile: every image it is built on is held at a digest, and its Flutter at a commit', () => {
  const ours = readFileSync(new URL('../../../Dockerfile', import.meta.url), 'utf8');
  const named = bases(ours);

  assert.deepEqual([...new Set(named.map((base) => `${base.image}:${base.tag}`))], ['debian:bookworm-slim', 'node:22-alpine']);
  assert.deepEqual(
    named.filter((base) => base.digest === null).map((base) => `${base.image}:${base.tag}`),
    [],
    'named by a tag alone',
  );
  // (One image under one tag is one image: not two builds of it in one Dockerfile.)
  assert.equal(new Set(named.filter((base) => base.image === 'node').map((base) => base.digest)).size, 1);
  assert.match(ours, /^ARG FLUTTER_COMMIT=[0-9a-f]{40}$/m);
});
