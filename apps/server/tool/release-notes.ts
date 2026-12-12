/** How the line starts in which a release says what it does to the database. */
const SAYS = '- **Database:**';

/**
 * What release notes say of the server's database. A release that brings it up to a new layout
 * says so in its section of CHANGELOG.md, in a line that starts "- **Database:** layout N", N being
 * the layout it brings it up to; a release that leaves it as it is has no such line. The layout
 * this code makes is named by a section: that of the release that shipped it or, until one has,
 * that of the release to come, above the last release's. Each layout named is newer than the one
 * named below it, and none is newer than the code's. A section is a line "## <title>" and what
 * follows it, matched as exactly as the release gate matches "## <version>".
 */
export function releaseNotesProblems(changelog: string, version: string, layout: number): string[] {
  const lines = changelog.split(/\r?\n/);
  const starts = lines.flatMap((line, i) => (line.startsWith('## ') ? [i] : []));
  const sections = starts.map((start, k) => ({
    title: lines[start]!.slice(3),
    said: lines.slice(start + 1, starts[k + 1]).filter((line) => line.startsWith(SAYS)),
  }));
  const problems: string[] = [];
  if (!sections.some((section) => section.title === version)) problems.push(`CHANGELOG.md has no "## ${version}" section, for the version in package.json`);
  for (const { title, said } of sections) {
    if (said.length > 1) problems.push(`## ${title} has ${said.length} Database lines: a release says once what it does to the database`);
  }
  const read = sections.filter((section) => section.said.length > 0).map(({ title, said }) => ({ title, n: /^ layout (\d+)\b/.exec(said[0]!.slice(SAYS.length)) }));
  for (const { title, n } of read) {
    if (!n) problems.push(`## ${title}: its Database line does not start with "layout N", the layout the release brings the database up to`);
  }
  const named = read.filter((one) => one.n).map(({ title, n }) => ({ title, layout: Number(n![1]) }));
  for (const [i, { title, layout: was }] of named.entries()) {
    if (was > layout) problems.push(`## ${title} names layout ${was}, which this code does not make (it makes layout ${layout})`);
    const below = named[i + 1];
    if (below && below.layout >= was) problems.push(`## ${title} names layout ${was}, and ## ${below.title} below it names layout ${below.layout}: a release names a layout only when it brings the database up to it, and each is newer than the last`);
  }
  if (!named.some((one) => one.layout === layout)) {
    problems.push(`this code brings the database up to layout ${layout}, and no release's notes say so: the release that ships it says "${SAYS} layout ${layout}: ..." in its section (## ${version} itself if that release is being made now; otherwise a section above it, for the release to come)`);
  }
  return problems;
}
