// The fetching of the web app's fonts: hundreds of files from one host, at every build of the
// server's image. One of them let down by the network must not fail the build.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { asked, patiently, Refused } from './web-fonts.ts';

const atOnce = async () => {};

test('a fetch the network let down is asked for again, after a pause that grows', async () => {
  const pauses: number[] = [];
  let asks = 0;
  const got = await patiently(
    async () => {
      if (++asks < 3) throw new TypeError('fetch failed');
      return 'the file';
    },
    { pause: async (attempt) => void pauses.push(attempt) },
  );

  assert.equal(got, 'the file');
  assert.equal(asks, 3);
  assert.deepEqual(pauses, [1, 2]);
});

test('it is not asked for for ever: the last failure is the answer', async () => {
  let asks = 0;
  const failing = patiently(
    async () => {
      asks++;
      throw new Error(`no answer, ask ${asks}`);
    },
    { tries: 4, pause: atOnce },
  );

  await assert.rejects(failing, /no answer, ask 4/);
  assert.equal(asks, 4);
});

test('what the server refused for good is not asked for again', async () => {
  let asks = 0;
  const refused = patiently(
    async () => {
      asks++;
      throw new Refused('https://fonts.example/a.woff2: HTTP 404');
    },
    { pause: atOnce },
  );

  await assert.rejects(refused, Refused);
  assert.equal(asks, 1);
});

test('"not now" from the server (429, 500, 503) is worth asking again; "no" (404, 403) is not', async () => {
  const answering = (status: number) => async () => new Response('x', { status });

  for (const status of [403, 404]) {
    await assert.rejects(asked('https://fonts.example/a.woff2', answering(status)), Refused, `${status}`);
  }
  for (const status of [429, 500, 503]) {
    await assert.rejects(
      asked('https://fonts.example/a.woff2', answering(status)),
      (failure: unknown) => !(failure instanceof Refused) && String(failure).includes(`HTTP ${status}`),
      `${status}`,
    );
  }
  assert.deepEqual(await asked('https://fonts.example/a.woff2', async () => new Response('font')), Buffer.from('font'));
});

test('a file that stops arriving half way is asked for again from the start', async () => {
  let asks = 0;
  const cutShort = () =>
    new Response(
      new ReadableStream({
        start(stream) {
          stream.enqueue(new TextEncoder().encode('half a fo'));
          stream.error(new Error('terminated'));
        },
      }),
    );
  const got = await patiently(() => asked('https://fonts.example/a.woff2', async () => (++asks < 2 ? cutShort() : new Response('font'))), {
    pause: atOnce,
  });

  assert.deepEqual(got, Buffer.from('font'));
  assert.equal(asks, 2);
});
