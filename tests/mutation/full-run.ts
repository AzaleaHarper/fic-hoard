// Every mutant of the whole codebase: what the Mutation workflow (.github/workflows/mutation.yml)
// runs, shared out between machines (parts.ts). `npm run mutate` is the same for the lines a change
// touches.
//   node tests/mutation/full-run.ts app-plan <group>/<groups>
//       writes reports/app-plan.json: the app's files of that group with their tests, for
//       `dart_mutant run --plan` (each group is then run in parts, with --shard)
//   node tests/mutation/full-run.ts server-files <part>/<parts>
//       that part's files of the server and the shared code, for Stryker's --mutate
//   node tests/mutation/full-run.ts report <folder> <groups> <shards> <parts>
//       puts together what the parts left in <folder> (app-<group>-<shard>/part.json from
//       dart_mutant, server-<part>/server.json from Stryker) into reports/mutation.json,
//       mutation.html (the page) and survivors.md. Exits 1 when the run is not whole (a part
//       missing, a file a part could not test), after writing what the rest found; survivors do
//       not fail it: finding them is what it is for.
import { spawnSync } from 'node:child_process';
import { appendFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { appCode, isApp, isServer, packageTexts, root, server, targetsOf } from './code.ts';
import { judge } from './judge.ts';
import type { Equivalent } from './judge.ts';
import { appGroups, joinServer, mergeParts, page, shareOut, summary, wholeReport } from './parts.ts';
import type { HeldFile, Part } from './parts.ts';

const reports = `${root}tests/mutation/reports`;
const git = (...a: string[]) => {
  const run = spawnSync('git', a, { cwd: root, encoding: 'utf8' });
  if (run.status !== 0) throw new Error(`git ${a.join(' ')}: ${run.stderr}`);
  return run.stdout;
};
/** The files git holds under [paths]: what a checkout of the commit has. */
const tracked = (paths: string[]) => git('ls-files', '--', ...paths).split('\n').filter(Boolean);

function number(text: string | undefined, what: string): number {
  if (!/^[1-9]\d*$/.test(text ?? '')) throw new Error(`${what} needs a number: ${text ?? 'nothing'} given`);
  return Number(text);
}
function partOf(text: string | undefined, what: string): { index: number; count: number } {
  const given = /^([1-9]\d*)\/([1-9]\d*)$/.exec(text ?? '');
  if (!given || Number(given[1]) > Number(given[2])) throw new Error(`${what} needs <part>/<parts>, as 2/6: ${text ?? 'nothing'} given`);
  return { index: Number(given[1]), count: Number(given[2]) };
}

function appIn(groups: number) {
  const texts = packageTexts();
  return appGroups(targetsOf(tracked([appCode]).filter(isApp), texts), (file) => (texts.get(file) ?? '').split('\n').length, groups);
}
const serverIn = (parts: number) => shareOut(tracked(server).filter(isServer), parts, (file) => readFileSync(`${root}${file}`, 'utf8').split('\n').length, (file) => file);
const read = (path: string) => (existsSync(path) ? (JSON.parse(readFileSync(path, 'utf8')) as Part) : undefined);

const [command, ...rest] = process.argv.slice(2);
if (command === 'app-plan') {
  const { index, count } = partOf(rest[0], 'app-plan');
  const targets = appIn(count).groups[index - 1]!;
  mkdirSync(reports, { recursive: true });
  writeFileSync(`${reports}/app-plan.json`, `${JSON.stringify({ version: 1, targets }, null, 2)}\n`);
  console.log(`Group ${index}/${count}: ${targets.length} files of the app\n${targets.map((t) => `  ${t.file} (${t.tests.length} test file(s))`).join('\n')}`);
} else if (command === 'server-files') {
  const { index, count } = partOf(rest[0], 'server-files');
  console.log(serverIn(count)[index - 1]!.join(','));
} else if (command === 'report') {
  const [folder, groupsGiven, shardsGiven, partsGiven] = rest;
  if (!folder) throw new Error('report needs the folder the parts are in');
  const groups = number(groupsGiven, 'report <groups>');
  const shards = number(shardsGiven, 'report <shards>');
  const parts = number(partsGiven, 'report <parts>');
  const { groups: planned, untested } = appIn(groups);
  const problems: string[] = [];
  const app: Record<string, HeldFile> = {};
  planned.forEach((targets, at) => {
    const given = Array.from({ length: shards }, (_, shard) => read(`${folder}/app-${at + 1}-${shard + 1}/part.json`));
    const merged = mergeParts(given);
    problems.push(...merged.problems.map((problem) => `app group ${at + 1}/${groups}: ${problem}`));
    // (A file that no part has, and that nothing above names: a part ran other files than planned.)
    const absent = targets.map((t) => t.file).filter((file) => !merged.files[file] && !merged.problems.some((problem) => problem.startsWith(`${file}: `)));
    if (given.some(Boolean) && absent.length) problems.push(`app group ${at + 1}/${groups}: no part has ${absent.join(', ')}`);
    Object.assign(app, merged.files);
  });
  const joined = joinServer(Array.from({ length: parts }, (_, part) => read(`${folder}/server-${part + 1}/server.json`)), serverIn(parts));
  problems.push(...joined.problems);
  const report = wholeReport([
    { prefix: 'apps/app/', language: 'dart', files: app },
    { prefix: '', language: 'typescript', files: joined.files },
  ]);
  const equivalents = JSON.parse(readFileSync(`${root}tests/mutation/equivalent.json`, 'utf8')) as Equivalent[];
  const { survivors, equivalent } = judge(Object.keys(report.files), report, '', equivalents);
  const commit = process.env.GITHUB_SHA ?? git('rev-parse', 'HEAD').trim();
  const title = `Mutation run of ${commit.slice(0, 7)}, ${new Date().toISOString().slice(0, 10)}`;
  const said = summary({ title, report, survivors, equivalent, problems, untested: untested.map((file) => `apps/app/${file}`) });
  mkdirSync(reports, { recursive: true });
  writeFileSync(`${reports}/mutation.json`, JSON.stringify(report));
  writeFileSync(`${reports}/mutation.html`, page(report, title));
  writeFileSync(`${reports}/survivors.md`, `${said.head}\n\n${said.table.join('\n')}\n\n${said.list}\n`);
  const shown = said.table.slice(0, 62);
  const more = said.table.length - shown.length;
  const step = `${said.head}\n\n${shown.join('\n')}\n${more > 0 ? `\nAnd ${more} more files: survivors.md in the artifact "mutation" has them all, with every survivor.\n` : ''}`;
  if (process.env.GITHUB_STEP_SUMMARY) appendFileSync(process.env.GITHUB_STEP_SUMMARY, step);
  console.log(step);
  process.exit(problems.length ? 1 : 0);
} else {
  throw new Error(`full-run.ts app-plan <group>/<groups> | server-files <part>/<parts> | report <folder> <groups> <shards> <parts>: ${command ?? 'nothing'} given`);
}
