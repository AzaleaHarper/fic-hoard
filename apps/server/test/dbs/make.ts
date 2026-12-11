// Makes a database as each released layout left it, by that release's own code, with a row in
// every table: the test "a database from every earlier release opens" opens copies of them with
// this release and checks that every row is still there. Run from the repository's top, once
// for each new layout released (add its tag to RELEASES, in releases.ts):
//
//   node apps/server/test/dbs/make.ts
//
// The files are kept in the repository: a change to a migration already released cannot then
// remake them to agree with it.
import { execFileSync } from 'node:child_process';
import { rmSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { RELEASES } from './releases.ts';

const here = 'apps/server/test/dbs';

type Db = { exec(sql: string): void; prepare(sql: string): { all(...a: unknown[]): unknown[]; run(...a: unknown[]): unknown }; close(): void };

/** What a column holds, where any value of its type would not do. */
const VALUES: Record<string, Record<string, unknown>> = {
  tokens: { kind: 'session' },
  library: { status: 'reading', rating: 4 },
  signals: { signal: 'more', aspects: '["pairing"]' },
  // (Tags are made again from the fic's details when the rules for names change: the same tag.)
  works: { meta: JSON.stringify({ title: 'Kept', tags: ['Kept Tag'] }), observed_at: '2026-01-01T00:00:00.000Z' },
  work_tags: { kind: 'tag', tag: 'Kept Tag' },
  saved_searches: { places: '["ao3"]' },
  // (A name in no other: a fandom's section is a name too, and refers to nothing here.)
  names: { within: null },
};

function fill(db: Db): void {
  db.exec('PRAGMA foreign_keys = OFF');
  const tables = (db.prepare("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'").all() as { name: string }[])
    .map((t) => t.name)
    // (The ones others refer to first.)
    .sort((a, b) => Number(b === 'users' || b === 'works') - Number(a === 'users' || a === 'works') || a.localeCompare(b));
  for (const table of tables) {
    const columns = db.prepare(`PRAGMA table_info(${table})`).all() as { name: string; type: string; pk: number }[];
    const values = columns.map((c) => {
      const given = VALUES[table]?.[c.name];
      if (given !== undefined) return given;
      if (c.pk) return c.type.toUpperCase() === 'INTEGER' ? 1 : `${table}.${c.name}`;
      if (/(_id|_by)$/.test(c.name)) return 1;
      const type = c.type.toUpperCase();
      if (type.includes('INT')) return 7;
      if (type.includes('REAL')) return 0.5;
      return `${table}.${c.name}`;
    });
    db.prepare(`INSERT INTO ${table} (${columns.map((c) => c.name).join(', ')}) VALUES (${columns.map(() => '?').join(', ')})`).run(...values);
  }
  const broken = db.prepare('PRAGMA foreign_key_check').all();
  if (broken.length) throw new Error(`rows that refer to nothing: ${JSON.stringify(broken)}`);
}

for (const tag of RELEASES) {
  const code = `${here}/.db-${tag}.ts`;
  writeFileSync(code, execFileSync('git', ['show', `${tag}:apps/server/src/db.ts`]));
  const out = `${here}/${tag}.db`;
  rmSync(out, { force: true });
  try {
    const { openDb } = (await import(pathToFileURL(code).href)) as { openDb: (path: string) => Db };
    const db = openDb(out);
    fill(db);
    db.close();
    console.log(`${out}: made by ${tag}`);
  } finally {
    rmSync(code, { force: true });
  }
}
