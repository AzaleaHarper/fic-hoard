import { DatabaseSync } from 'node:sqlite';

export type Db = DatabaseSync;

/**
 * Schema steps, applied in order. Never edit a published step: add a new one.
 * Everything stored is listed in docs/DESIGN.md ("Data kept per person").
 */
const MIGRATIONS: string[] = [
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
];

export function openDb(path: string): Db {
  const db = new DatabaseSync(path);
  db.exec('PRAGMA journal_mode = WAL; PRAGMA foreign_keys = ON; PRAGMA busy_timeout = 5000;');
  const row = db.prepare('PRAGMA user_version').get() as { user_version: number };
  for (let v = row.user_version; v < MIGRATIONS.length; v++) {
    tx(db, () => {
      db.exec(MIGRATIONS[v]!);
      db.exec(`PRAGMA user_version = ${v + 1}`);
    });
  }
  return db;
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
