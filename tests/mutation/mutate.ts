// `npm run mutate`: mutation testing. A mutant is a small change to the code (a `<` made `<=`, a
// condition made `true`, a call left out); the tests that run that code are run on it, and a
// mutant they all pass is a decision of the code that nothing checks. The server and the shared
// code are mutated by StrykerJS, the app by dart_mutant.
//   npm run mutate                                  the lines changed since origin/main, committed or not
//   npm run mutate -- --base HEAD~3                 ... since another commit
//   npm run mutate -- apps/server/src/discover.ts   whole files (the app's too: apps/app/lib/...),
//   npm run mutate -- apps/server/src/db.ts:40-60   or lines of them
//   npm run mutate -- --jobs 2                      how many mutants are tried at a time, by each tool
//   npm run mutate -- <files> -- --logLevel debug   what follows a second `--` is Stryker's
// Each is installed on its own, so that no other install fetches it:
//   npm ci --prefix tests/mutation                  StrykerJS
//   dart pub global activate dart_mutant 0.2.2      dart_mutant (a file's mutants are judged by
//                                                   its nearest test files: app-tests.ts)
// The reports: tests/mutation/reports/server.html and app.html. Exits 1 when a mutant of what was
// asked about survived. A survivor is a test to write, unless no test could ever tell it from the
// code (it is the same program): then it goes in equivalent.json, with why.
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { nearestTests } from './app-tests.ts';
import { changedLines, rangesOf } from './changed.ts';
import { judge, said } from './judge.ts';
import type { Equivalent, Report } from './judge.ts';

const root = new URL('../../', import.meta.url).pathname;
const reports = `${root}tests/mutation/reports`;
const stryker = `${root}tests/mutation/node_modules/.bin/stryker`;
const app = `${root}apps/app/`;
const DART_MUTANT = '0.2.2';
/** What is mutated: the code the tap runner's test files run (stryker.config.json), and the app's. */
const server = ['apps/server/src', 'packages/core/src', 'apps/server/tool/base-images.ts'];
const appCode = 'apps/app/lib';

const all = process.argv.slice(2);
const split = all.indexOf('--');
const args = split < 0 ? all : all.slice(0, split);
const passed = split < 0 ? [] : all.slice(split + 1);
const option = (name: string) => (args.includes(name) ? args[args.indexOf(name) + 1] ?? '' : undefined);
const base = option('--base') ?? 'origin/main';
if (!base) throw new Error('--base needs a commit');
const jobs = option('--jobs');
if (jobs !== undefined && !/^[1-9]\d*$/.test(jobs)) throw new Error('--jobs needs a number');
const named = args.filter((arg, at) => !['--base', '--jobs'].includes(arg) && !['--base', '--jobs'].includes(args[at - 1]!));

const git = (...a: string[]) => {
  const run = spawnSync('git', a, { cwd: root, encoding: 'utf8' });
  if (run.status !== 0) throw new Error(`git ${a.join(' ')}: ${run.stderr}`);
  return run.stdout;
};
const isServer = (file: string) => file.endsWith('.ts') && !file.endsWith('.test.ts') && server.some((c) => file === c || file.startsWith(`${c}/`));
// (Not what a generator writes: lib/generated, *.g.dart, *.freezed.dart.)
const isApp = (file: string) => file.startsWith(`${appCode}/`) && file.endsWith('.dart') && !/\.(g|freezed)\.dart$/.test(file) && !file.startsWith(`${appCode}/generated/`);

const fileOf = (spec: string) => spec.replace(/:\d+-\d+$/, '');

/** What to mutate, as `file` (all of it) or `file:first-last`. */
function asked(isCode: (file: string) => boolean, paths: string[]): string[] {
  if (named.length) return named.filter((spec) => isCode(fileOf(spec)));
  const lines = changedLines(git('diff', '-U0', '--no-color', base, '--', ...paths));
  for (const file of lines.keys()) if (!isCode(file)) lines.delete(file);
  // New files git does not know yet are new all through.
  const added = git('ls-files', '--others', '--exclude-standard', '--', ...paths).split('\n').filter(isCode);
  return [...rangesOf(lines), ...added];
}
const serverSpecs = asked(isServer, server);
const appSpecs = asked(isApp, [appCode]);
const unknown = named.filter((spec) => !isServer(fileOf(spec)) && !isApp(fileOf(spec)));
if (unknown.length) throw new Error(`Not code either tool mutates: ${unknown.join(' ')}`);
if (!serverSpecs.length && !appSpecs.length) {
  console.log(`Nothing changed since ${base} in the server, the shared code or the app.`);
  process.exit(0);
}
mkdirSync(reports, { recursive: true });

const equivalents = JSON.parse(readFileSync(`${root}tests/mutation/equivalent.json`, 'utf8')) as Equivalent[];
let failed = false;
const told: string[] = [];

/** Says what became of the mutants of what was asked about; a survivor fails the run. */
function tell(specs: string[], report: Report, prefix: string, page: string): void {
  const { asked, survivors, equivalent } = judge(specs, report, prefix, equivalents);
  told.push(`${asked.length} mutant(s) of what was asked about, ${survivors.length} that no test told from the code${equivalent.length ? ` (and ${equivalent.length} the same program, in equivalent.json)` : ''}: ${page}`);
  told.push(...survivors.map(said));
  if (survivors.length) failed = true;
}

if (serverSpecs.length) {
  if (!existsSync(stryker)) throw new Error('StrykerJS is not installed: npm ci --prefix tests/mutation');
  console.log(`StrykerJS: ${serverSpecs.join(' ')}`);
  const run = spawnSync(stryker, ['run', 'tests/mutation/stryker.config.json', '--mutate', serverSpecs.join(','), ...(jobs ? ['--concurrency', jobs] : []), ...passed], { cwd: root, stdio: 'inherit' });
  if (run.status !== 0) process.exit(run.status ?? 1);
  tell(serverSpecs, JSON.parse(readFileSync(`${reports}/server.json`, 'utf8')) as Report, '', 'tests/mutation/reports/server.html');
}

if (appSpecs.length) {
  const installed = spawnSync('dart', ['pub', 'global', 'list'], { cwd: app, encoding: 'utf8' });
  if (!installed.stdout?.split('\n').includes(`dart_mutant ${DART_MUTANT}`)) throw new Error(`dart_mutant ${DART_MUTANT} is not installed: dart pub global activate dart_mutant ${DART_MUTANT}`);
  const texts = new Map<string, string>();
  for (const dir of ['lib', 'test']) {
    for (const name of readdirSync(`${app}${dir}`, { recursive: true, encoding: 'utf8' })) {
      if (name.endsWith('.dart')) texts.set(`${dir}/${name}`, readFileSync(`${app}${dir}/${name}`, 'utf8'));
    }
  }
  const files = [...new Set(appSpecs.map(fileOf))];
  const targets = files.map((file) => {
    const inApp = file.slice('apps/app/'.length);
    return { file: inApp, tests: nearestTests(inApp, texts) };
  });
  const untested = targets.filter((t) => !t.tests.length);
  for (const { file } of untested) told.push(`apps/app/${file}: no test file reaches it (only the app's own start does), so nothing here judges its mutants`);
  const plan = targets.filter((t) => t.tests.length);
  if (plan.length) {
    writeFileSync(`${reports}/app-plan.json`, JSON.stringify({ version: 1, targets: plan }, null, 2));
    console.log(`dart_mutant: ${plan.map((t) => `${t.file} (${t.tests.length} test file(s))`).join(' ')}`);
    // Without --jobs, dart_mutant's own number: a quarter of the processors, 1 to 4. Each job is a
    // copy of the app (in .dart_tool/dart_mutant/work), a few hundred megabytes once its tests are built.
    const run = spawnSync('dart', ['pub', 'global', 'run', 'dart_mutant', 'run', '--plan', `${reports}/app-plan.json`, '--report', `${reports}/app.json`, '--html', `${reports}/app.html`, ...(jobs ? ['--jobs', jobs] : [])], { cwd: app, stdio: 'inherit' });
    // 1 is also a survivor, judged below for the lines asked about; a run that could not be made writes no report.
    if ((run.status !== 0 && run.status !== 1) || !existsSync(`${reports}/app.json`)) process.exit(run.status || 1);
    const report = JSON.parse(readFileSync(`${reports}/app.json`, 'utf8')) as Report;
    const missing = plan.filter((t) => !report.files[t.file]);
    if (missing.length) {
      told.push(`not mutation tested (see above): ${missing.map((t) => t.file).join(' ')}`);
      failed = true;
    }
    tell(appSpecs, report, 'apps/app/', 'tests/mutation/reports/app.html');
  }
}

console.log(`\n${told.join('\n')}`);
process.exit(failed ? 1 : 0);
