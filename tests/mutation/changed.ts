// Which lines a mutation run is about: the ones a diff adds or changes, as Stryker's ranges.

/** The lines `git diff -U0` gives as added or changed, file by file, joined where they touch. */
export function changedLines(diff: string): Map<string, [number, number][]> {
  const files = new Map<string, [number, number][]>();
  let file: string | undefined;
  for (const line of diff.split('\n')) {
    const to = /^\+\+\+ (?:b\/(.*)|\/dev\/null)$/.exec(line);
    if (to) {
      file = to[1];
      continue;
    }
    const hunk = /^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/.exec(line);
    if (!hunk || file === undefined) continue;
    const start = Number(hunk[1]);
    const count = hunk[2] === undefined ? 1 : Number(hunk[2]);
    // Only taken away: nothing is left there to change.
    if (count === 0) continue;
    const ranges = files.get(file) ?? [];
    const last = ranges.at(-1);
    if (last && start <= last[1] + 1) last[1] = Math.max(last[1], start + count - 1);
    else ranges.push([start, start + count - 1]);
    files.set(file, ranges);
  }
  return files;
}

/** Stryker's way of naming them: `file:first-last`, a range at a time. */
export function rangesOf(files: Map<string, [number, number][]>): string[] {
  return [...files].flatMap(([file, ranges]) => ranges.map(([first, last]) => `${file}:${first}-${last}`));
}
