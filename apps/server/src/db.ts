import { readdirSync, rmSync, statSync } from 'node:fs';
import { basename, dirname, join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { NAMES_VERSION, firstTitleKey, nameKey } from '@fic-hoard/core';

export type Db = DatabaseSync;

/**
 * Schema steps, applied in order. Never edit a published step: add a new one.
 * Everything stored about a person is listed in docs/HOW-IT-WORKS.md.
 */
export const MIGRATIONS: string[] = [
  `
  CREATE TABLE users (
    id          INTEGER PRIMARY KEY,
    username    TEXT NOT NULL UNIQUE COLLATE NOCASE,
    pw_hash     TEXT NOT NULL,
    email       TEXT,
    rec_opt_in  INTEGER NOT NULL DEFAULT 0,
    created_at  TEXT NOT NULL
  );

  -- Sign-in sessions and named API tokens for devices and bridges. Only a hash is kept.
  CREATE TABLE tokens (
    id            INTEGER PRIMARY KEY,
    user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    kind          TEXT NOT NULL CHECK (kind IN ('session', 'api')),
    name          TEXT NOT NULL,
    hash          TEXT NOT NULL UNIQUE,
    created_at    TEXT NOT NULL,
    last_used_at  TEXT
  );

  -- The shared catalogue: one row per work, however many people track it.
  CREATE TABLE works (
    id               INTEGER PRIMARY KEY,
    site             TEXT NOT NULL,
    site_work_id     TEXT NOT NULL,
    url              TEXT NOT NULL,
    title            TEXT NOT NULL DEFAULT '',
    meta             TEXT NOT NULL DEFAULT '{}',
    chapters_posted  INTEGER,
    chapters_planned INTEGER,
    words            INTEGER,
    complete         INTEGER NOT NULL DEFAULT 0,
    site_updated_at  TEXT,
    observed_at      TEXT,
    UNIQUE (site, site_work_id)
  );

  -- Every time a work's size or completion changed, so updates can be summarised.
  CREATE TABLE work_events (
    id               INTEGER PRIMARY KEY,
    work_id          INTEGER NOT NULL REFERENCES works(id) ON DELETE CASCADE,
    at               TEXT NOT NULL,
    chapters_posted  INTEGER,
    words            INTEGER,
    complete         INTEGER NOT NULL
  );
  CREATE INDEX work_events_work ON work_events (work_id, id);

  CREATE TABLE library (
    user_id        INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    work_id        INTEGER NOT NULL REFERENCES works(id),
    status         TEXT NOT NULL CHECK (status IN ('to_read', 'reading', 'finished', 'dropped', 'waiting')),
    last_chapter   INTEGER NOT NULL DEFAULT 0,
    progress_at    TEXT,
    added_at       TEXT NOT NULL,
    started_at     TEXT,
    finished_at    TEXT,
    rating         INTEGER CHECK (rating BETWEEN 1 AND 5),
    note           TEXT,
    -- What the reader has already been told about: drives "new since you last looked".
    seen_chapters  INTEGER NOT NULL DEFAULT 0,
    seen_complete  INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (user_id, work_id)
  );
  CREATE INDEX library_work ON library (work_id);

  -- Reading log: each forward (or re-read) move, for stats.
  CREATE TABLE reads (
    id            INTEGER PRIMARY KEY,
    user_id       INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    work_id       INTEGER NOT NULL REFERENCES works(id),
    at            TEXT NOT NULL,
    from_chapter  INTEGER NOT NULL,
    to_chapter    INTEGER NOT NULL,
    client        TEXT
  );
  CREATE INDEX reads_user ON reads (user_id, at);
  `,
  `
  -- Invite codes for instances that are not open to everyone. Only a hash is kept.
  CREATE TABLE invites (
    id          INTEGER PRIMARY KEY,
    hash        TEXT NOT NULL UNIQUE,
    note        TEXT,
    created_at  TEXT NOT NULL,
    used_at     TEXT,
    used_by     INTEGER REFERENCES users(id) ON DELETE SET NULL
  );
  `,
  `
  -- Every tag of every catalogued work, one row each, so fics can be found and
  -- compared by fandom, pairing, character, trope and author. Rebuilt from works.meta.
  CREATE TABLE work_tags (
    work_id  INTEGER NOT NULL REFERENCES works(id) ON DELETE CASCADE,
    kind     TEXT NOT NULL,
    tag      TEXT NOT NULL COLLATE NOCASE,
    PRIMARY KEY (work_id, kind, tag)
  ) WITHOUT ROWID;
  CREATE INDEX work_tags_tag ON work_tags (kind, tag);

  -- What a reader has told the recommender about a fic. Private to them.
  --   signal:  more = more like this, less = less like this, exclude = do not learn from this one
  --   aspects: JSON list narrowing more/less to parts of the fic (pairing, tropes, fandom, author, length)
  --   hidden:  never suggest this fic to me
  CREATE TABLE signals (
    user_id     INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    work_id     INTEGER NOT NULL REFERENCES works(id),
    signal      TEXT CHECK (signal IN ('more', 'less', 'exclude')),
    aspects     TEXT,
    hidden      INTEGER NOT NULL DEFAULT 0,
    updated_at  TEXT NOT NULL,
    PRIMARY KEY (user_id, work_id)
  );

  -- Tags a reader never wants suggested, whatever else matches.
  CREATE TABLE exclusions (
    user_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    tag      TEXT NOT NULL COLLATE NOCASE,
    PRIMARY KEY (user_id, tag)
  ) WITHOUT ROWID;
  `,
  `
  -- Who let whom in, so that access given by one account can be traced and withdrawn;
  -- and a way to suspend an account without deleting it.
  ALTER TABLE invites ADD COLUMN created_by INTEGER REFERENCES users(id) ON DELETE SET NULL;
  ALTER TABLE users ADD COLUMN invited_by INTEGER REFERENCES users(id) ON DELETE SET NULL;
  ALTER TABLE users ADD COLUMN disabled_at TEXT;
  `,
  `
  -- One name for one thing, whatever a site calls it: beside each tag as its site wrote it,
  -- a key that comes out the same on every site (packages/core/src/names.ts). Searching,
  -- the fandom filter and suggestions compare keys; the site's own wording is what is shown.
  ALTER TABLE work_tags ADD COLUMN norm TEXT NOT NULL DEFAULT '';
  CREATE INDEX work_tags_norm ON work_tags (kind, norm);

  -- Small facts the server keeps about its own data (which rules its keys were built with).
  CREATE TABLE app_state (
    key    TEXT PRIMARY KEY,
    value  TEXT NOT NULL
  ) WITHOUT ROWID;
  `,
  `
  -- Where the reader stopped inside a chapter they have not finished: which chapter, and how
  -- far through its text (0 to 1). Gone once that chapter is read.
  ALTER TABLE library ADD COLUMN place_chapter INTEGER;
  ALTER TABLE library ADD COLUMN place_fraction REAL;
  ALTER TABLE library ADD COLUMN place_at TEXT;
  `,
  `
  -- The searches a reader saved in Browse to come back to, on any device they sign in on: the
  -- name they gave each one (one search to a name, whatever its capitals: name_key is the name
  -- in small letters), where it stands among the others, and what it asks for (its words, its
  -- filter line, its order, and where it searches, on a device that searches the sites itself:
  -- a JSON list of places).
  CREATE TABLE saved_searches (
    user_id   INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name_key  TEXT NOT NULL,
    name      TEXT NOT NULL,
    position  INTEGER NOT NULL,
    q         TEXT NOT NULL,
    filters   TEXT NOT NULL,
    sort      TEXT NOT NULL,
    places    TEXT NOT NULL,
    PRIMARY KEY (user_id, name_key)
  ) WITHOUT ROWID;
  `,
  `
  -- What the sites call the things a fic can be tagged with, kept as readers come across them,
  -- so that one thing can be found on every site, whatever each calls it: for now FanFiction.Net's
  -- fandoms (from its lists of a section's fandoms) and the languages and characters each one's
  -- own form offers, with the code the site's addresses take for each. Nothing here says who
  -- came across what.
  --   source:  the site (ffn, ao3, ...)
  --   kind:    fandom, character, language, ...
  --   within:  the fandom (a row here) whose own list or form it is in; none for a fandom
  --   code:    what the site's addresses take for it: a fandom's page (/cartoon/Owl-House/),
  --            a character's or a language's number in its fandom's form (176858)
  --   key:     its key by the rules of packages/core/src/names.ts, made again when they change
  --   also:    a second key it is looked up by, and only looked up by: a FanFiction.Net fandom's
  --            first title alone ("Gundam Wing/AC" is "Gundam Wing" elsewhere)
  --   offered: whether the site's own list or form had it when last read
  CREATE TABLE names (
    id       INTEGER PRIMARY KEY,
    source   TEXT NOT NULL,
    kind     TEXT NOT NULL,
    within   INTEGER REFERENCES names(id) ON DELETE CASCADE,
    name     TEXT NOT NULL,
    code     TEXT NOT NULL DEFAULT '',
    key      TEXT NOT NULL,
    also     TEXT,
    offered  INTEGER NOT NULL DEFAULT 1
  );
  CREATE UNIQUE INDEX names_each ON names (source, kind, ifnull(within, 0), name, code);
  CREATE INDEX names_key ON names (source, kind, key);
  CREATE INDEX names_also ON names (source, kind, also) WHERE also IS NOT NULL;
  CREATE INDEX names_within ON names (within, kind);

  -- When a site's whole list of something was last read (FanFiction.Net's list of a section's
  -- fandoms: anime, book, cartoon, ...): what is not in it is not there.
  CREATE TABLE name_lists (
    source   TEXT NOT NULL,
    list     TEXT NOT NULL,
    read_at  TEXT NOT NULL,
    PRIMARY KEY (source, list)
  ) WITHOUT ROWID;
  `,
  `
  -- The places a person has signed in from, each kept for some days from the last time they did
  -- (src/places.ts says how many, and forgets them): wrong passwords sent under their name from
  -- elsewhere then cannot keep them out of a place they are known at. A place is the network
  -- address a sign-in came from, and what is kept of it is a note that says whether an address
  -- is that one, not which it is: the address scrambled as a password is, with whose place it is
  -- and with a value this server made for itself (app_state, place_salt). The address itself is
  -- not kept.
  --   note:  the scrambled address
  --   at:    when the person last signed in from it
  CREATE TABLE sign_in_places (
    user_id  INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    note     TEXT NOT NULL,
    at       TEXT NOT NULL,
    PRIMARY KEY (user_id, note)
  ) WITHOUT ROWID;
  `,
];

/** The days a copy kept before a change of layout stays: time to find out whether the new release is to be kept. */
export const COPY_DAYS = 30;

/** The file the database is in; none for one in memory. */
export function fileOf(db: Db): string | undefined {
  return (db.prepare("SELECT file FROM pragma_database_list WHERE name = 'main'").get() as { file: string }).file || undefined;
}

/**
 * Where the copy of the database in [file] at [layout], made [at], is kept: next to it, named by
 * the layout it holds and the time, to the second (fic-hoard.layout-7.2026-12-12T183000Z.db).
 */
export function copyPath(file: string, layout: number, at: Date): string {
  return `${file.replace(/\.db$/, '')}.layout-${layout}.${at.toISOString().slice(0, 19).replace(/:/g, '')}Z.db`;
}

/** The copies kept next to the database in [file]: each one's file, the layout it holds and when it was made. */
export function keptCopies(file: string): { path: string; layout: number; at: Date }[] {
  const stem = basename(file).replace(/\.db$/, '').replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const named = new RegExp(`^${stem}\\.layout-(\\d+)\\.(\\d{4}-\\d{2}-\\d{2})T(\\d{2})(\\d{2})(\\d{2})Z\\.db$`);
  return readdirSync(dirname(file)).flatMap((name) => {
    const m = named.exec(name);
    return m ? [{ path: join(dirname(file), name), layout: Number(m[1]), at: new Date(`${m[2]}T${m[3]}:${m[4]}:${m[5]}Z`) }] : [];
  });
}

/** Removes a kept copy, with what SQLite may have left beside it. */
function removeCopy(path: string): void {
  for (const part of ['', '-wal', '-shm', '-journal']) rmSync(`${path}${part}`, { force: true });
}

/**
 * Removes the copies kept next to [db] that were made before [before], or all of them, each on its
 * own: what went, and what could not be removed and why. Each holds everyone as they were (README,
 * "Upgrading and going back").
 */
export function removeCopies(db: Db, before?: Date): { path: string; error?: string }[] {
  const file = fileOf(db);
  if (!file) return [];
  return keptCopies(file).filter((copy) => !before || copy.at < before).map(({ path }) => {
    try {
      removeCopy(path);
      return { path };
    } catch (error) {
      return { path, error: (error as Error).message };
    }
  });
}

/**
 * Opens the database, bringing it up to this release's layout. No release changes a database back
 * to an older layout: before this one changes it, a copy of it as it was is kept next to it, for
 * going back to the release before (the newest copy of each layout; one older is removed). A
 * database whose copy cannot be kept is left as it is.
 */
export function openDb(path: string, options: { now?: () => Date; told?: (line: string) => void } = {}): Db {
  const db = new DatabaseSync(path);
  db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000;');
  const row = db.prepare('PRAGMA user_version').get() as { user_version: number };
  if (row.user_version > MIGRATIONS.length) {
    throw new Error(`${path} was last opened by a newer Fic Hoard (its layout is version ${row.user_version}, this release knows ${MIGRATIONS.length}). Run that release, or go back with the copy of the database it kept before the upgrade, or a backup (README, "Upgrading and going back").`);
  }
  const file = fileOf(db);
  if (file && row.user_version > 0 && row.user_version < MIGRATIONS.length) {
    const copy = copyPath(file, row.user_version, (options.now ?? (() => new Date()))());
    try {
      // One there already was made from this layout within this second: of the same rows, since
      // bringing a database up to a layout either ends at it or changes nothing.
      if (!statSync(copy, { throwIfNoEntry: false })?.isFile()) db.exec(`VACUUM INTO '${copy.replace(/'/g, "''")}'`);
    } catch (error) {
      db.close();
      throw new Error(`${path} is left at layout ${row.user_version}: a copy of it could not be kept at ${copy} before it was brought up to layout ${MIGRATIONS.length} (${(error as Error).message}). Make room for it there, about as much as the database takes, and start again.`);
    }
    const told = options.told ?? console.log;
    // (An older copy that cannot be removed stays; it is no reason not to start.)
    try {
      for (const older of keptCopies(file)) if (older.layout === row.user_version && older.path !== copy) removeCopy(older.path);
    } catch (error) {
      told(`could not remove the older copies of layout ${row.user_version} beside it: ${(error as Error).message}`);
    }
    told(`kept a copy of the database as it was at layout ${row.user_version}, before bringing it up to layout ${MIGRATIONS.length}: ${copy} (removed after ${COPY_DAYS} days, or when an account is deleted)`);
  }
  for (let v = row.user_version; v < MIGRATIONS.length; v++) {
    tx(db, () => {
      db.exec(MIGRATIONS[v]!);
      db.exec(`PRAGMA user_version = ${v + 1}`);
    });
  }
  reindexIfEmpty(db);
  rekeyIfStale(db);
  return db;
}

/** The tags of one work, as (kind, tag) pairs. `meta` is the stored WorkMeta. */
export function tagsOf(meta: { fandoms?: string[]; relationships?: string[]; characters?: string[]; tags?: string[]; categories?: string[]; warnings?: string[]; authors?: { name: string }[] }): [string, string][] {
  const out: [string, string][] = [];
  const add = (kind: string, list: (string | undefined)[] | undefined) => {
    for (const t of list ?? []) if (t && t.trim()) out.push([kind, t.trim()]);
  };
  add('fandom', meta.fandoms);
  add('relationship', meta.relationships);
  add('character', meta.characters);
  add('tag', meta.tags);
  add('author', meta.authors?.map((a) => a.name));
  // Archive of Our Own's categories and warnings, for the filters that ask for them (names v2).
  add('category', meta.categories);
  add('warning', meta.warnings);
  return out;
}

export function indexTags(db: Db, workId: number, meta: Parameters<typeof tagsOf>[0]): void {
  db.prepare('DELETE FROM work_tags WHERE work_id = ?').run(workId);
  const insert = db.prepare('INSERT OR IGNORE INTO work_tags (work_id, kind, tag, norm) VALUES (?, ?, ?, ?)');
  for (const [kind, tag] of tagsOf(meta)) insert.run(workId, kind, tag, nameKey(kind, tag));
}

/** Keys built with older rules (or none) are rebuilt once, on start. */
function rekeyIfStale(db: Db): void {
  const held = db.prepare("SELECT value FROM app_state WHERE key = 'names_version'").get() as { value: string } | undefined;
  if (held?.value === String(NAMES_VERSION)) return;
  const works = db.prepare('SELECT id, meta FROM works WHERE observed_at IS NOT NULL').all() as unknown as { id: number; meta: string }[];
  const names = db.prepare('SELECT id, kind, name FROM names').all() as unknown as { id: number; kind: string; name: string }[];
  tx(db, () => {
    for (const w of works) indexTags(db, w.id, JSON.parse(w.meta));
    const rekey = db.prepare('UPDATE names SET key = ?, also = ? WHERE id = ?');
    for (const n of names) rekey.run(nameKey(n.kind, n.name), n.kind === 'fandom' ? firstTitleKey(n.name) : null, n.id);
    db.prepare("INSERT INTO app_state (key, value) VALUES ('names_version', ?) ON CONFLICT (key) DO UPDATE SET value = excluded.value").run(String(NAMES_VERSION));
  });
}

/** A catalogue that predates the tag index gets it built once, on start. */
function reindexIfEmpty(db: Db): void {
  const has = db.prepare('SELECT 1 FROM work_tags LIMIT 1').get();
  if (has) return;
  const works = db.prepare("SELECT id, meta FROM works WHERE observed_at IS NOT NULL").all() as unknown as { id: number; meta: string }[];
  if (!works.length) return;
  tx(db, () => {
    for (const w of works) indexTags(db, w.id, JSON.parse(w.meta));
  });
}

/** Run `fn` in one transaction; roll back if it throws. */
export function tx<T>(db: Db, fn: () => T): T {
  db.exec('BEGIN IMMEDIATE');
  try {
    const out = fn();
    db.exec('COMMIT');
    return out;
  } catch (e) {
    db.exec('ROLLBACK');
    throw e;
  }
}
