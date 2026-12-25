import assert from 'node:assert/strict';
import { test } from 'node:test';
import { judge } from './judge.ts';
import { appGroups, joinServer, mergeParts, page, shareOut, summary, wholeReport } from './parts.ts';
import type { Held, HeldFile, Part } from './parts.ts';

const at = (line: number, column: number, end: number): Held['location'] => ({ start: { line, column }, end: { line, column: end } });
const mutant = (k: number, status: string): Held => ({ id: `lib/a.dart#${k}`, mutatorName: 'BooleanLiteral', replacement: `m${k}`, status, location: at(1, k + 1, k + 2) });
/** A file of five mutants as part [index] of [count] holds it: its own with [statuses], the others Pending. */
function copy(index: number, count: number, statuses: string[], source = 'abcdef\n'): HeldFile {
  return { language: 'dart', source, mutants: statuses.map((status, k) => mutant(k, k % count === index - 1 ? status : 'Pending')) };
}
const statuses = ['Killed', 'Survived', 'Killed', 'Timeout', 'CompileError'];
const part = (index: number, count: number, files: Record<string, HeldFile>, notTested: string[] = []): Part => ({ files, config: { shard: { index, count, notTested } } });

test('shared out by work, the heaviest first, each to the list with the least so far: the same items make the same lists whatever their order', () => {
  const items = [['a', 5], ['b', 4], ['c', 3], ['d', 3], ['e', 1]] as const;
  const lists = shareOut([...items], 2, ([, work]) => work, ([name]) => name);
  assert.deepEqual(lists.map((list) => list.map(([name]) => name)), [['a', 'd'], ['b', 'c', 'e']]);
  assert.deepEqual(shareOut([...items].reverse(), 2, ([, work]) => work, ([name]) => name), lists);
  assert.deepEqual(shareOut([...items], 7, ([, work]) => work, ([name]) => name).map((list) => list.length), [1, 1, 1, 1, 1, 0, 0], 'more lists than items: some are empty');
});

test("the app's groups: a file no test reaches is in none, and is named", () => {
  const targets = [
    { file: 'lib/big.dart', tests: ['test/big_test.dart'] },
    { file: 'lib/wide.dart', tests: ['test/a_test.dart', 'test/b_test.dart', 'test/c_test.dart'] },
    { file: 'lib/small.dart', tests: ['test/small_test.dart'] },
    { file: 'lib/main.dart', tests: [] },
  ];
  const lines: Record<string, number> = { 'lib/big.dart': 100, 'lib/wide.dart': 70, 'lib/small.dart': 10, 'lib/main.dart': 50 };
  const { groups, untested } = appGroups(targets, (file) => lines[file]!, 2);
  assert.deepEqual(groups.map((group) => group.map((t) => t.file)), [['lib/wide.dart'], ['lib/big.dart', 'lib/small.dart']], '70 lines with three test files are more work than 100 with one');
  assert.deepEqual(untested, ['lib/main.dart']);
});

test('the parts of a group put together as dart_mutant merge does: mutant k is part (k mod n) + 1\'s', () => {
  const parts = [1, 2, 3].map((index) => part(index, 3, { 'lib/a.dart': copy(index, 3, statuses) }));
  const { files, problems } = mergeParts(parts);
  assert.deepEqual(problems, []);
  assert.deepEqual(files['lib/a.dart']!.mutants.map((m) => m.status), statuses);
  assert.deepEqual(files['lib/a.dart']!.mutants.map((m) => m.id), statuses.map((_, k) => `lib/a.dart#${k}`));
});

test("a missing part leaves its own mutants Pending, says so, and the rest of each file counts", () => {
  const { files, problems } = mergeParts([part(1, 3, { 'lib/a.dart': copy(1, 3, statuses) }), undefined, part(3, 3, { 'lib/a.dart': copy(3, 3, statuses) })]);
  assert.deepEqual(files['lib/a.dart']!.mutants.map((m) => m.status), ['Killed', 'Pending', 'Killed', 'Timeout', 'Pending']);
  assert.deepEqual(problems, ['part 2/3 is missing: its share of the mutants of each file of the group was not tried']);
});

test('a part that says it is another part is left out as missing', () => {
  const { files, problems } = mergeParts([part(1, 2, { 'lib/a.dart': copy(1, 2, statuses) }), part(1, 2, { 'lib/a.dart': copy(1, 2, statuses) })]);
  assert.deepEqual(problems, ['part 2/2 says it is part 1/2: left out']);
  assert.deepEqual(files['lib/a.dart']!.mutants.map((m) => m.status), ['Killed', 'Pending', 'Killed', 'Pending', 'CompileError']);
});

test('a file a part could not test is set aside, and only that file: merge would refuse the whole group', () => {
  const b = (index: number) => ({ ...copy(index, 2, statuses, 'b\n'), mutants: copy(index, 2, statuses, 'b\n').mutants.map((m) => ({ ...m, id: m.id.replace('a.dart', 'b.dart') })) });
  const { files, problems } = mergeParts([part(1, 2, { 'lib/b.dart': b(1) }, ['lib/a.dart']), part(2, 2, { 'lib/a.dart': copy(2, 2, statuses), 'lib/b.dart': b(2) })]);
  assert.deepEqual(Object.keys(files), ['lib/b.dart']);
  assert.deepEqual(problems, ['lib/a.dart: part 1/2 could not test it']);
});

test('a file the parts do not agree on is set aside, with why', () => {
  const two = (other: HeldFile) => mergeParts([part(1, 2, { 'lib/a.dart': copy(1, 2, statuses) }), part(2, 2, { 'lib/a.dart': other })]);
  assert.deepEqual(two(copy(2, 2, statuses, 'another\n')).problems, ['lib/a.dart: part 2/2 has another source of it; set aside']);
  const fewer = copy(2, 2, statuses);
  assert.deepEqual(two({ ...fewer, mutants: fewer.mutants.slice(1) }).problems, ['lib/a.dart: part 2/2 has other mutants of it; set aside']);
  const moved = copy(2, 2, statuses);
  moved.mutants[0] = { ...moved.mutants[0]!, replacement: 'other' };
  assert.deepEqual(two(moved).problems, ['lib/a.dart: part 2/2 has other mutants of it; set aside']);
  const notRun = copy(2, 2, statuses);
  notRun.mutants[1] = { ...notRun.mutants[1]!, status: 'Pending' };
  assert.deepEqual(two(notRun).problems, ['lib/a.dart: mutant 1 is Pending in part 2/2, whose own it is; set aside']);
  const runTwice = copy(2, 2, statuses);
  runTwice.mutants[0] = { ...runTwice.mutants[0]!, status: 'Killed' };
  assert.deepEqual(two(runTwice).problems, ['lib/a.dart: mutant 0 is Killed in part 2/2, which is not its part; set aside']);
  assert.deepEqual(two(copy(2, 2, statuses)).problems, []);
  assert.deepEqual(mergeParts([part(1, 2, { 'lib/a.dart': copy(1, 2, statuses) }), part(2, 2, {})]).problems, ['lib/a.dart: not in part 2/2; set aside']);
});

test("the server's parts put together, each with the files it was given", () => {
  const file = (name: string): HeldFile => ({ language: 'typescript', source: `${name}\n`, mutants: [{ id: '1', mutatorName: 'StringLiteral', replacement: '""', status: 'Survived', location: at(1, 1, 2) }] });
  const server = (mutate: string[], files: string[]): Part => ({ files: Object.fromEntries(files.map((name) => [name, file(name)])), config: { mutate } });
  const expected = [['apps/server/src/app.ts'], ['apps/server/src/db.ts', 'packages/core/src/ffn.ts']];
  const whole = joinServer([server(['apps/server/src/app.ts'], ['apps/server/src/app.ts']), server(['packages/core/src/ffn.ts', 'apps/server/src/db.ts'], ['apps/server/src/db.ts'])], expected);
  assert.deepEqual(Object.keys(whole.files), ['apps/server/src/app.ts', 'apps/server/src/db.ts'], 'a file with no mutant is in no report');
  assert.deepEqual(whole.problems, []);
  assert.deepEqual(joinServer([undefined, server(expected[1]!, [])], expected).problems, ['server part 1/2 is missing: apps/server/src/app.ts not tried']);
  assert.deepEqual(joinServer([server(['apps/server/src/db.ts'], []), server(expected[1]!, [])], expected).problems, ['server part 1/2 was given other files (apps/server/src/db.ts): left out']);
  assert.deepEqual(joinServer([server(expected[0]!, ['apps/server/src/db.ts']), server(expected[1]!, [])], expected).problems, ['server part 1/2 has apps/server/src/db.ts, not one of its files: left out']);
});

test('one report of the whole codebase: paths of the repository, an id for each mutant of its file and number, what the schema has and no more', () => {
  const stryker: HeldFile = { language: 'typescript', source: 'x\n', mutants: [{ id: '7', mutatorName: 'StringLiteral', replacement: '""', status: 'Killed', location: at(1, 1, 2), ...{ coveredBy: ['3'], killedBy: ['3'] } }] };
  const report = wholeReport([
    { prefix: 'apps/app/', language: 'dart', files: { 'lib/a.dart': { source: 'abcdef\n', mutants: [mutant(0, 'Survived'), { ...mutant(1, 'Timeout'), statusReason: 'ended' }] } } },
    { prefix: '', language: 'typescript', files: { 'apps/server/src/app.ts': stryker } },
  ]);
  assert.deepEqual(Object.keys(report.files), ['apps/app/lib/a.dart', 'apps/server/src/app.ts']);
  assert.equal(report.files['apps/app/lib/a.dart']!.language, 'dart', 'the language a tool did not name');
  assert.deepEqual(report.files['apps/app/lib/a.dart']!.mutants.map((m) => [m.id, m.statusReason]), [['apps/app/lib/a.dart#0', undefined], ['apps/app/lib/a.dart#1', 'ended']]);
  assert.deepEqual(report.files['apps/server/src/app.ts']!.mutants[0], { id: 'apps/server/src/app.ts#0', mutatorName: 'StringLiteral', replacement: '""', location: at(1, 1, 2), status: 'Killed' });
  assert.deepEqual(report.thresholds, { high: 100, low: 100 });
});

test('the page holds the report, and nothing in a source can end its script', () => {
  const report = wholeReport([{ prefix: '', language: 'dart', files: { 'lib/a.dart': { source: "print('</script><b>');\n", mutants: [mutant(0, 'Killed')] } } }]);
  const html = page(report, 'Mutation run of "abc" <1>');
  assert.equal(html.match(/<\/script>/g)?.length, 2, "only the page's own two scripts end");
  const held = /app\.report = (.*);\n/.exec(html)?.[1];
  assert.deepEqual(JSON.parse(held!), report);
  assert.match(html, /<title>Mutation run of &quot;abc&quot; &lt;1><\/title>/);
  assert.match(html, /integrity="sha384-[A-Za-z0-9+/]{64}" crossorigin="anonymous"/);
});

test("what the run found, for a person: the counts, what is not whole, what no test reaches, each survivor under its file", () => {
  const report = wholeReport([{ prefix: 'apps/app/', language: 'dart', files: { 'lib/a.dart': { source: 'abcdef\n', mutants: statuses.map((status, k) => mutant(k, status)) } } }]);
  const { survivors, equivalent } = judge(Object.keys(report.files), report, '', []);
  const said = summary({ title: 'Mutation run of abc1234', report, survivors, equivalent, problems: ['part 2/3 is missing'], untested: ['apps/app/lib/main.dart'] });
  assert.equal(
    said.head,
    [
      '# Mutation run of abc1234',
      '',
      '5 mutants: 1 CompileError, 2 Killed, 1 Survived, 1 Timeout.',
      '1 no test told from the code, in 1 files.',
      '',
      '## Not whole',
      '',
      '- part 2/3 is missing',
      '',
      "## No test reaches these (only the app's own start does)",
      '',
      '- apps/app/lib/main.dart',
    ].join('\n'),
  );
  assert.deepEqual(said.table.slice(2), ['| apps/app/lib/a.dart | 5 | 1 |']);
  assert.equal(said.list, ['## apps/app/lib/a.dart', '', '```', '  apps/app/lib/a.dart:1:2 BooleanLiteral (Survived; at 2 of the line)', '    - abcdef', '    + am1cdef', '```'].join('\n'));
});
