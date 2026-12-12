// A run over the whole codebase in parts (full-run.ts): the files shared out between the machines
// that run them, and what the parts found put together again into one report.
import type { Target } from './code.ts';
import { said } from './judge.ts';
import type { Found, Mutant } from './judge.ts';

/** A mutant as the reports hold it (the schema of mutation-testing-elements, version 2). */
export interface Held extends Mutant {
  id: string;
  statusReason?: string;
}
export interface HeldFile {
  language?: string;
  source: string;
  mutants: Held[];
}
/** The report of one part: dart_mutant's with `--shard` (config.shard), or Stryker's (config.mutate). */
export interface Part {
  files: Record<string, HeldFile>;
  config?: { shard?: { index: number; count: number; notTested?: string[] }; mutate?: string[] };
}
/** What putting parts together gave: the files it could, and what was missing or set aside, and why. */
export interface Joined {
  files: Record<string, HeldFile>;
  problems: string[];
}

const byName = (a: string, b: string) => (a < b ? -1 : a > b ? 1 : 0);

/**
 * [items] shared out into [count] lists of about the same [work]: the heaviest first, each to the
 * list with the least so far (the first of them). The same items always make the same lists, each
 * in the order of the names.
 */
export function shareOut<T>(items: T[], count: number, work: (item: T) => number, name: (item: T) => string): T[][] {
  const lists = Array.from({ length: count }, () => ({ items: [] as T[], work: 0 }));
  for (const item of [...items].sort((a, b) => work(b) - work(a) || byName(name(a), name(b)))) {
    const least = lists.reduce((less, list) => (list.work < less.work ? list : less));
    least.items.push(item);
    least.work += work(item);
  }
  return lists.map((list) => list.items.sort((a, b) => byName(name(a), name(b))));
}

/**
 * A guess at the work of a file of the app, only to share the files out: its mutants grow with its
 * lines, and each of them runs the file's test files.
 */
export const appWork = (lines: number, tests: number) => lines * (2 + tests);

/** The files of the app that a test reaches, in [count] groups of about the same work; and the files none reaches. */
export function appGroups(targets: Target[], lines: (file: string) => number, count: number) {
  return {
    groups: shareOut(targets.filter((t) => t.tests.length), count, (t) => appWork(lines(t.file), t.tests.length), (t) => t.file),
    untested: targets.filter((t) => !t.tests.length).map((t) => t.file),
  };
}

/** Why the parts' copies of a file (undefined where a part has none, or the part is missing) do not fit together. */
function misfit(copies: (HeldFile | undefined)[], given: (Part | undefined)[]): string | undefined {
  const count = copies.length;
  const lacking = given.flatMap((part, at) => (part && !copies[at] ? [`${at + 1}/${count}`] : []));
  if (lacking.length) return `not in part ${lacking.join(', ')}`;
  const present = copies.flatMap((copy, at) => (copy ? [{ copy, at }] : []));
  const first = present[0]!.copy;
  for (const { copy, at } of present) {
    if (copy.source !== first.source) return `part ${at + 1}/${count} has another source of it`;
    if (copy.mutants.length !== first.mutants.length) return `part ${at + 1}/${count} has other mutants of it`;
    for (const [k, mutant] of copy.mutants.entries()) {
      const same = first.mutants[k]!;
      if (mutant.id !== same.id || mutant.mutatorName !== same.mutatorName || mutant.replacement !== same.replacement || JSON.stringify(mutant.location) !== JSON.stringify(same.location)) {
        return `part ${at + 1}/${count} has other mutants of it`;
      }
      const own = k % count === at;
      if (own === (mutant.status === 'Pending')) return `mutant ${k} is ${mutant.status} in part ${at + 1}/${count}, ${own ? 'whose own it is' : 'which is not its part'}`;
    }
  }
  return undefined;
}

/**
 * One group's parts, from dart_mutant `--shard` (in the order 1/n to n/n; a missing part is
 * undefined), put together as `dart_mutant merge` puts them: mutant k of a file is part
 * (k mod n) + 1's, and Pending in every other. Where merge refuses the whole run, this sets aside
 * only the file in question, and says why: a file a part could not test, one the parts do not agree
 * on. The mutants of a missing part stay Pending, and the rest of each file counts.
 */
export function mergeParts(parts: (Part | undefined)[]): Joined {
  const count = parts.length;
  const problems: string[] = [];
  const given = parts.map((part, at) => {
    if (!part) {
      problems.push(`part ${at + 1}/${count} is missing: its share of the mutants of each file of the group was not tried`);
      return undefined;
    }
    const shard = part.config?.shard;
    if (shard?.index !== at + 1 || shard.count !== count) {
      problems.push(`part ${at + 1}/${count} says it is ${shard ? `part ${shard.index}/${shard.count}` : 'no part'}: left out`);
      return undefined;
    }
    return part;
  });
  const setAside = new Set<string>();
  given.forEach((part, at) => {
    for (const path of part?.config?.shard?.notTested ?? []) {
      problems.push(`${path}: part ${at + 1}/${count} could not test it`);
      setAside.add(path);
    }
  });
  const files: Record<string, HeldFile> = {};
  for (const path of [...new Set(given.flatMap((part) => Object.keys(part?.files ?? {})))].sort(byName)) {
    if (setAside.has(path)) continue;
    const copies = given.map((part) => part?.files[path]);
    const why = misfit(copies, given);
    if (why) {
      problems.push(`${path}: ${why}; set aside`);
      continue;
    }
    const first = copies.find((copy) => copy)!;
    files[path] = { ...first, mutants: first.mutants.map((mutant, k) => copies[k % count]?.mutants[k] ?? { ...mutant, status: 'Pending' }) };
  }
  return { files, problems };
}

/** The server's parts put together, each with the files it was given (its report says which). */
export function joinServer(parts: (Part | undefined)[], expected: string[][]): Joined {
  const count = parts.length;
  const problems: string[] = [];
  const files: Record<string, HeldFile> = {};
  parts.forEach((part, at) => {
    const wanted = expected[at] ?? [];
    if (!part) {
      problems.push(`server part ${at + 1}/${count} is missing: ${wanted.join(', ')} not tried`);
      return;
    }
    const given = [...(part.config?.mutate ?? [])].sort(byName);
    if (given.join('\n') !== [...wanted].sort(byName).join('\n')) {
      problems.push(`server part ${at + 1}/${count} was given other files (${given.join(', ')}): left out`);
      return;
    }
    for (const [path, file] of Object.entries(part.files)) {
      if (wanted.includes(path)) files[path] = file;
      else problems.push(`server part ${at + 1}/${count} has ${path}, not one of its files: left out`);
    }
  });
  return { files, problems };
}

/** A report in the schema of mutation-testing-elements, the one both tools write. */
export interface Whole {
  schemaVersion: '2';
  thresholds: { high: number; low: number };
  files: Record<string, HeldFile>;
}

/**
 * One report of [sets] of files (each with the prefix that makes its paths the repository's): each
 * mutant as the schema has it, its id its file and its number (each tool numbers its own way, and
 * Stryker's parts each from 1). As dart_mutant's thresholds are: anything short of all is not passed.
 */
export function wholeReport(sets: { prefix: string; language: string; files: Record<string, HeldFile> }[]): Whole {
  const files: Record<string, HeldFile> = {};
  for (const { prefix, language, files: some } of sets) {
    for (const [name, file] of Object.entries(some)) {
      const path = prefix + name;
      files[path] = {
        language: file.language ?? language,
        source: file.source,
        mutants: file.mutants.map(({ mutatorName, replacement, location, status, statusReason }, k) => ({
          id: `${path}#${k}`,
          mutatorName,
          ...(replacement === undefined ? {} : { replacement }),
          location,
          status,
          ...(statusReason === undefined ? {} : { statusReason }),
        })),
      };
    }
  }
  return { schemaVersion: '2', thresholds: { high: 100, low: 100 }, files: Object.fromEntries(Object.entries(files).sort(([a], [b]) => byName(a, b))) };
}

const VIEWER = 'https://cdn.jsdelivr.net/npm/mutation-testing-elements@3.9.0/dist/mutation-test-elements.js';
// (What dart_mutant 0.2.2's page loads, with its hash; the hash was also taken of the file itself, 12 December 2026.)
const VIEWER_HASH = 'sha384-/dXYuoYRvO6rJ0FNtdKR+Hmq5iGrkkSDpc/TGgbSoReog26ZqhLhpSt4l+0Wwew2';

/**
 * The report as a page, as dart_mutant writes one: the viewer of mutation-testing-elements, loaded
 * in one version and only with its hash, shows the report, which is in the page (every `<` of it
 * written `<`, so that nothing in a source can end the script).
 */
export function page(report: Whole, title: string): string {
  const json = JSON.stringify(report).replace(/</g, '\\u003c');
  const attribute = title.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;');
  return `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${attribute}</title>
<style>
  body { margin: 0; }
  #viewer-missing { font: 16px/1.5 sans-serif; margin: 2em; max-width: 40em; }
</style>
</head>
<body>
<mutation-test-report-app title-postfix="${attribute}"></mutation-test-report-app>
<script src="${VIEWER}" integrity="${VIEWER_HASH}" crossorigin="anonymous"></script>
<script>
  const app = document.querySelector('mutation-test-report-app');
  app.addEventListener('theme-changed', (event) => {
    document.body.style.backgroundColor = event.detail.themeBackgroundColor;
  });
  app.report = ${json};
  if (!customElements.get('mutation-test-report-app')) {
    const note = document.createElement('p');
    note.id = 'viewer-missing';
    note.textContent =
      'The viewer of this report could not be loaded from ${VIEWER}. ' +
      'Open the page with a connection to that address. The report itself ' +
      'is in this file, and in the JSON file next to it.';
    document.body.append(note);
  }
</script>
</body>
</html>
`;
}

/** What the run found, for a person: the counts, what is not whole, what no test reaches, and every survivor by file. */
export function summary(run: {
  title: string;
  report: Whole;
  survivors: Found[];
  equivalent: Found[];
  problems: string[];
  untested: string[];
}): { head: string; table: string[]; list: string } {
  const counts = new Map<string, number>();
  let total = 0;
  for (const file of Object.values(run.report.files)) {
    for (const mutant of file.mutants) {
      counts.set(mutant.status, (counts.get(mutant.status) ?? 0) + 1);
      total += 1;
    }
  }
  const byFile = new Map<string, Found[]>();
  for (const survivor of run.survivors) byFile.set(survivor.file, [...(byFile.get(survivor.file) ?? []), survivor]);
  const files = [...byFile].sort(([a, x], [b, y]) => y.length - x.length || byName(a, b));
  const head = [
    `# ${run.title}`,
    '',
    `${total} mutants: ${[...counts].sort(([a], [b]) => byName(a, b)).map(([status, n]) => `${n} ${status}`).join(', ')}.`,
    `${run.survivors.length} no test told from the code, in ${files.length} files${run.equivalent.length ? ` (and ${run.equivalent.length} the same program as the code: tests/mutation/equivalent.json)` : ''}.`,
    ...(run.problems.length ? ['', '## Not whole', '', ...run.problems.map((problem) => `- ${problem}`)] : []),
    ...(run.untested.length ? ['', '## No test reaches these (only the app\'s own start does)', '', ...run.untested.map((file) => `- ${file}`)] : []),
  ].join('\n');
  const mutantsOf = (file: string) => run.report.files[file]?.mutants.length ?? 0;
  const table = ['| File | Mutants | No test told |', '| --- | ---: | ---: |', ...files.map(([file, found]) => `| ${file} | ${mutantsOf(file)} | ${found.length} |`)];
  const list = files.map(([file, found]) => [`## ${file}`, '', '```', ...found.map(said), '```'].join('\n')).join('\n\n');
  return { head, table, list };
}
