import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { MIGRATIONS } from '../src/db.ts';
import { releaseNotesProblems } from './release-notes.ts';

const root = new URL('../../../', import.meta.url);

test('the release notes say what each release does to the database (README, "Upgrading and going back")', () => {
  const { version } = JSON.parse(readFileSync(new URL('package.json', root), 'utf8')) as { version: string };
  assert.deepEqual(releaseNotesProblems(readFileSync(new URL('CHANGELOG.md', root), 'utf8'), version, MIGRATIONS.length), []);
});

/** A changelog of these sections, newest first: [title, its Database line or none]. */
const changelog = (...sections: [string, string?][]) =>
  ['# Changelog', '', ...sections.flatMap(([title, line]) => [`## ${title}`, '', 'What it brought.', '', '- **Fandoms.** Kept on the server.', ...(line ? [line, '  and how to go back.'] : []), ''])].join('\n');
const released = changelog(['0.21.0', '- **Database:** layout 8: the fandoms,'], ['0.20.0', '- **Database:** layout 7: saved searches,'], ['0.19.0']);

test('a release that changes the database names the layout it brings it up to', () => {
  assert.deepEqual(releaseNotesProblems(released, '0.21.0', 8), [], 'the last release made it');
  assert.deepEqual(releaseNotesProblems(changelog(['0.22.0'], ...[['0.21.0', '- **Database:** layout 8: the fandoms,'] as [string, string]]), '0.22.0', 8), [], 'a release that leaves it as it is says nothing');
  const coming = (title: string) => changelog([title, '- **Database:** layout 9: the shelves,'], ['0.21.0', '- **Database:** layout 8: the fandoms,'], ['0.20.0', '- **Database:** layout 7: saved searches,']);
  assert.deepEqual(releaseNotesProblems(coming('Unreleased'), '0.21.0', 9), [], 'a layout not yet released, in the section of the release to come');
  assert.deepEqual(releaseNotesProblems(coming('0.22.0'), '0.21.0', 9), [], 'the same, under the version it will have');
  assert.deepEqual(releaseNotesProblems(coming('0.22.0'), '0.22.0', 9), [], 'and as that release is made');
});

test('a layout no release names is refused, whether the release is being made or still to come', () => {
  const missing = 'this code brings the database up to layout 9, and no release\'s notes say so: the release that ships it says "- **Database:** layout 9: ..." in its section';
  for (const [notes, version] of [
    [released, '0.21.0'],
    [changelog(['Unreleased'], ['0.21.0', '- **Database:** layout 8: the fandoms,']), '0.21.0'],
    [changelog(['0.22.0'], ['0.21.0', '- **Database:** layout 8: the fandoms,']), '0.22.0'],
    [changelog(['0.22.0'], ['0.21.0']), '0.22.0'],
  ] as const) {
    const problems = releaseNotesProblems(notes, version, 9);
    assert.equal(problems.length, 1, problems.join('\n'));
    assert.ok(problems[0]!.startsWith(missing), problems[0]);
    assert.ok(problems[0]!.includes(`(## ${version} itself if that release is being made now; otherwise a section above it, for the release to come)`), problems[0]);
  }
  assert.deepEqual(releaseNotesProblems(changelog(['0.22.0', '- **Database:** layout 9: the shelves,'], ['0.21.0', '- **Database:** layout 8: the fandoms,']), '0.21.0', 9), [], 'the release to come names it');
  assert.equal(releaseNotesProblems(changelog(['0.22.0', '- **Database:** layout 9: the shelves,'], ['0.21.0']), '0.22.0', 9).length, 0, 'the first release to say so');
});

test('release notes that say the wrong thing of the database are refused', () => {
  assert.deepEqual(releaseNotesProblems(released, '0.22.0', 8), ['CHANGELOG.md has no "## 0.22.0" section, for the version in package.json']);
  assert.deepEqual(releaseNotesProblems(released.replace('## 0.21.0', '## 0.21.0 '), '0.21.0', 8), ['CHANGELOG.md has no "## 0.21.0" section, for the version in package.json'], 'a heading as exact as the release gate reads it');
  assert.deepEqual(releaseNotesProblems(released, '0.22.0', 9), [
    'CHANGELOG.md has no "## 0.22.0" section, for the version in package.json',
    'this code brings the database up to layout 9, and no release\'s notes say so: the release that ships it says "- **Database:** layout 9: ..." in its section (## 0.22.0 itself if that release is being made now; otherwise a section above it, for the release to come)',
  ]);
  assert.deepEqual(releaseNotesProblems(changelog(['0.21.0', '- **Database:** layout 9: the shelves,'], ['0.20.0', '- **Database:** layout 7: saved searches,']), '0.21.0', 8), [
    '## 0.21.0 names layout 9, which this code does not make (it makes layout 8)',
    'this code brings the database up to layout 8, and no release\'s notes say so: the release that ships it says "- **Database:** layout 8: ..." in its section (## 0.21.0 itself if that release is being made now; otherwise a section above it, for the release to come)',
  ]);
  assert.deepEqual(releaseNotesProblems(changelog(['Unreleased', '- **Database:** layout 10: too far,'], ['0.21.0', '- **Database:** layout 8: the fandoms,']), '0.21.0', 9), [
    '## Unreleased names layout 10, which this code does not make (it makes layout 9)',
    'this code brings the database up to layout 9, and no release\'s notes say so: the release that ships it says "- **Database:** layout 9: ..." in its section (## 0.21.0 itself if that release is being made now; otherwise a section above it, for the release to come)',
  ]);
  assert.deepEqual(releaseNotesProblems(changelog(['0.21.0', '- **Database:** layout 7: again,'], ['0.20.0', '- **Database:** layout 7: saved searches,']), '0.21.0', 7), [
    '## 0.21.0 names layout 7, and ## 0.20.0 below it names layout 7: a release names a layout only when it brings the database up to it, and each is newer than the last',
  ]);
  assert.deepEqual(releaseNotesProblems(changelog(['0.21.0', '- **Database:** layout 7: back,'], ['0.20.0', '- **Database:** layout 8: the fandoms,']), '0.21.0', 8), [
    '## 0.21.0 names layout 7, and ## 0.20.0 below it names layout 8: a release names a layout only when it brings the database up to it, and each is newer than the last',
  ]);
  for (const wording of ['- **Database:** unchanged.', '- **Database:** as in layout 7.', '- **Database:** layout 7a: the shelves,', '- **Database:**layout 9: the shelves,']) {
    assert.deepEqual(releaseNotesProblems(changelog(['0.21.0', wording], ['0.20.0', '- **Database:** layout 8: the fandoms,']), '0.21.0', 8), [
      '## 0.21.0: its Database line does not start with "layout N", the layout the release brings the database up to',
    ], wording);
  }
  const twice = released.replace('- **Database:** layout 8: the fandoms,', '- **Database:** layout 8: the fandoms,\n- **Database:** layout 8: again,');
  assert.deepEqual(releaseNotesProblems(twice, '0.21.0', 8), ['## 0.21.0 has 2 Database lines: a release says once what it does to the database']);
  assert.deepEqual(releaseNotesProblems(released.replace('layout 8: the fandoms', 'layout 80: the fandoms'), '0.21.0', 8), [
    '## 0.21.0 names layout 80, which this code does not make (it makes layout 8)',
    'this code brings the database up to layout 8, and no release\'s notes say so: the release that ships it says "- **Database:** layout 8: ..." in its section (## 0.21.0 itself if that release is being made now; otherwise a section above it, for the release to come)',
  ]);
});

test('release notes are read as the release gate reads them: by their "## " lines alone, whatever ends a line', () => {
  const details = released.replace('- **Fandoms.** Kept on the server.\n- **Database:** layout 8', '### For whoever runs a server\n\n- **Database:** layout 8');
  assert.ok(details.includes('### For whoever runs a server'));
  assert.deepEqual(releaseNotesProblems(details, '0.21.0', 8), [], 'a heading inside a section is part of it');
  assert.deepEqual(releaseNotesProblems(released.replace(/\n/g, '\r\n'), '0.21.0', 8), [], 'lines ended as Windows ends them');
  const close = ['# Changelog', '## 0.22.0', '- **Database:** layout 9: the shelves.', '## 0.21.0', '- **Database:** layout 8: the fandoms.', '## 0.20.0'].join('\n');
  assert.deepEqual(releaseNotesProblems(close, '0.22.0', 9), [], 'a line just before the next heading is its own section\'s');
});

