// What the workflows run is not this repository's: each action is someone else's program, given
// the checkout and, in the release, the right to publish. An action named by a tag is whatever
// that tag is moved to; named by a commit it is what was read. The version beside the commit says
// which release that was, for whoever reads the notes of the next one.
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { test } from 'node:test';

const folder = new URL('../../../.github/workflows/', import.meta.url);

/** Every action the workflows use: where, which, at what, and what is said beside it. */
const used = readdirSync(folder)
  .filter((name) => /\.ya?ml$/.test(name))
  .flatMap((name) =>
    readFileSync(new URL(name, folder), 'utf8')
      .split('\n')
      .flatMap((line, at) => {
        const uses = /^\s*(?:-\s+)?uses:\s*(\S+)\s*(.*)$/.exec(line);
        if (!uses) return [];
        const [action = '', held = ''] = uses[1]!.split('@');
        return [{ where: `${name}:${at + 1}`, action, held, beside: uses[2]! }];
      }),
  );

test('the workflows use actions at all (this check reads them)', () => {
  assert.ok(used.length > 20, `${used.length} found`);
});

test('every action a workflow uses is named by a whole commit, with the release that commit is beside it', () => {
  assert.deepEqual(
    used.filter((one) => !/^[0-9a-f]{40}$/.test(one.held)).map((one) => `${one.where} ${one.action}@${one.held}`),
    [],
    'named by a tag or a branch',
  );
  assert.deepEqual(
    used.filter((one) => !/^# v\d+\.\d+\.\d+$/.test(one.beside)).map((one) => `${one.where} ${one.action} ${one.beside}`),
    [],
    'without its release (as "# v1.2.3") beside it',
  );
});

test('an action is held at one commit wherever it is used: one release of it to read, not several', () => {
  const commits = new Map<string, Set<string>>();
  for (const one of used) commits.set(one.action, (commits.get(one.action) ?? new Set()).add(`${one.held} ${one.beside}`));
  assert.deepEqual(
    [...commits].filter(([, held]) => held.size > 1).map(([action, held]) => `${action}: ${[...held].join(' | ')}`),
    [],
  );
});
