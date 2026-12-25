// What a mutation report says about the lines asked about. The report may hold more: what earlier
// runs found, and the rest of a file that was mutated whole.

export interface Mutant {
  mutatorName: string;
  replacement?: string;
  status: string;
  location: { start: { line: number; column: number }; end: { line: number; column: number } };
}
export interface Report {
  files: Record<string, { source: string; mutants: Mutant[] }>;
}
/**
 * A mutant no test could ever tell from the code (an equivalent mutant: the two are the same
 * program), and why. Named by its file, its line as written, the place in it and the change, so
 * that it is still known when the lines around it move, and is not taken for the same change in
 * another place of its line.
 */
export interface Equivalent {
  file: string;
  line: string;
  /** Where in that line the change begins: 1 is its first character, the space before it not counted. */
  at: number;
  mutator: string;
  replacement: string;
  why: string;
}
/** A mutant of the lines asked about. */
export interface Found {
  file: string;
  /** Its line as written (without the space around it). */
  line: string;
  at: string;
  /** Where in that line it begins, as in Equivalent. */
  place: number;
  mutator: string;
  replacement: string;
  status: string;
  /** The line with the mutant in it. */
  changed: string;
}

/** The mutants of [specs] (`file` or `file:first-last`), and which of them no test told from the code. */
export function judge(specs: string[], report: Report, prefix: string, equivalents: Equivalent[]) {
  const wanted = specs.map((spec) => {
    const range = /^(.*):(\d+)-(\d+)$/.exec(spec);
    return range ? { file: range[1]!, first: Number(range[2]), last: Number(range[3]) } : { file: spec, first: 1, last: Infinity };
  });
  const asked = Object.entries(report.files).flatMap(([name, { source, mutants }]): Found[] => {
    const file = prefix + name;
    const lines = source.split('\n');
    return mutants
      .filter((m) => wanted.some((w) => w.file === file && m.location.start.line >= w.first && m.location.start.line <= w.last))
      .map(({ location: { start, end }, mutatorName, replacement = '', status }) => {
        const line = lines[start.line - 1] ?? '';
        const changed = start.line === end.line ? line.slice(0, start.column - 1) + replacement + line.slice(end.column - 1) : `${line.slice(0, start.column - 1)}${replacement} …`;
        return { file, line: line.trim(), at: `${file}:${start.line}:${start.column}`, place: start.column - line.search(/\S|$/), mutator: mutatorName, replacement, status, changed: changed.trim() };
      });
  });
  const known = (m: Found) => equivalents.some((e) => e.file === m.file && e.line === m.line && e.at === m.place && e.mutator === m.mutator && e.replacement === m.replacement);
  const unseen = asked.filter((m) => m.status === 'Survived' || m.status === 'NoCoverage');
  return { asked, survivors: unseen.filter((m) => !known(m)), equivalent: unseen.filter(known) };
}

/** A survivor as the wrapper says it: where, which change, the line before and after. */
export function said(m: Found): string {
  return `  ${m.at} ${m.mutator} (${m.status}; at ${m.place} of the line)\n    - ${m.line}\n    + ${m.changed}`;
}
