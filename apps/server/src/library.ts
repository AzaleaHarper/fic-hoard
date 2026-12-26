import { adapterFor } from '@fic-hoard/core';
import type { WorkRef } from '@fic-hoard/core';
import { ensureWork, unreadWords } from './catalogue.ts';
import type { WorkRow } from './catalogue.ts';
import type { Db } from './db.ts';
import { getSavedSearches } from './discover.ts';
import { bad, notFound } from './http.ts';
import { placesOf } from './places.ts';

export const STATUSES = ['to_read', 'reading', 'finished', 'dropped', 'waiting'] as const;
export type Status = (typeof STATUSES)[number];

interface LibraryRow {
  user_id: number;
  work_id: number;
  status: Status;
  last_chapter: number;
  progress_at: string | null;
  added_at: string;
  started_at: string | null;
  finished_at: string | null;
  rating: number | null;
  note: string | null;
  seen_chapters: number;
  seen_complete: number;
  place_chapter: number | null;
  place_fraction: number | null;
  place_at: string | null;
}

/** What the API returns for one work in someone's library. */
export interface Entry {
  work: {
    site: string;
    siteWorkId: string;
    url: string;
    /** Where to open the fic to carry on reading: the next unread chapter where the site allows it. */
    readUrl: string;
    title: string;
    chaptersPosted: number | null;
    chaptersPlanned: number | null;
    words: number | null;
    complete: boolean;
    updatedAt: string | null;
    /** When the catalogue last heard about this work; null = never observed. */
    observedAt: string | null;
    meta: unknown;
  };
  status: Status;
  lastChapter: number;
  /**
   * Where the reader stopped inside a chapter they have not finished: the chapter, and how far
   * through its text (0 to 1). Null when they stopped nowhere, or have since read that chapter.
   */
  place: { chapter: number; fraction: number; at: string } | null;
  unreadChapters: number;
  unreadWords?: number;
  /** Chapters posted since the reader last acknowledged updates. */
  newChapters: number;
  /** Words in those new chapters, when the catalogue's history allows it. */
  newWords?: number;
  /** True when the work finished since the reader last acknowledged updates. */
  newlyComplete: boolean;
  rating: number | null;
  note: string | null;
  /** What the reader has told the recommender about this fic: more | less | exclude, or null. */
  signal: string | null;
  /** Parts of the fic a more / less signal is narrowed to; empty = all of it. */
  aspects: string[];
  addedAt: string;
  startedAt: string | null;
  finishedAt: string | null;
  progressAt: string | null;
}

function toEntry(db: Db, lib: LibraryRow, work: WorkRow): Entry {
  const posted = work.chapters_posted ?? 0;
  const sig = db.prepare('SELECT signal, aspects FROM signals WHERE user_id = ? AND work_id = ?').get(lib.user_id, work.id) as { signal: string | null; aspects: string | null } | undefined;
  return {
    work: {
      site: work.site,
      siteWorkId: work.site_work_id,
      url: work.url,
      readUrl: adapterFor(work.site)?.readUrl(work.site_work_id, posted ? Math.min(lib.last_chapter + 1, posted) : lib.last_chapter + 1) ?? work.url,
      title: work.title,
      chaptersPosted: work.chapters_posted,
      chaptersPlanned: work.chapters_planned,
      words: work.words,
      complete: work.complete === 1,
      updatedAt: work.site_updated_at,
      observedAt: work.observed_at,
      meta: JSON.parse(work.meta),
    },
    status: lib.status,
    lastChapter: lib.last_chapter,
    place: lib.place_chapter != null && lib.place_chapter > lib.last_chapter ? { chapter: lib.place_chapter, fraction: lib.place_fraction ?? 0, at: lib.place_at ?? lib.added_at } : null,
    unreadChapters: Math.max(0, posted - lib.last_chapter),
    unreadWords: unreadWords(db, work, lib.last_chapter),
    newChapters: Math.max(0, posted - lib.seen_chapters),
    newWords: posted > lib.seen_chapters && lib.seen_chapters > 0 ? unreadWords(db, work, lib.seen_chapters) : undefined,
    newlyComplete: work.complete === 1 && lib.seen_complete === 0,
    rating: lib.rating,
    note: lib.note,
    signal: sig?.signal ?? null,
    aspects: sig?.aspects ? JSON.parse(sig.aspects) : [],
    addedAt: lib.added_at,
    startedAt: lib.started_at,
    finishedAt: lib.finished_at,
    progressAt: lib.progress_at,
  };
}

function getRow(db: Db, userId: number, workId: number): LibraryRow | undefined {
  return db.prepare('SELECT * FROM library WHERE user_id = ? AND work_id = ?').get(userId, workId) as LibraryRow | undefined;
}

function workById(db: Db, id: number): WorkRow {
  return db.prepare('SELECT * FROM works WHERE id = ?').get(id) as unknown as WorkRow;
}

export function getEntry(db: Db, userId: number, ref: WorkRef): Entry {
  const work = db.prepare('SELECT * FROM works WHERE site = ? AND site_work_id = ?').get(ref.site, ref.siteWorkId) as WorkRow | undefined;
  const lib = work && getRow(db, userId, work.id);
  if (!work || !lib) throw notFound('That fic is not in your hoard.');
  return toEntry(db, lib, work);
}

export function listLibrary(db: Db, userId: number, status?: Status): Entry[] {
  const rows = db
    .prepare(`SELECT * FROM library WHERE user_id = ? ${status ? 'AND status = ?' : ''} ORDER BY COALESCE(progress_at, added_at) DESC`)
    .all(...(status ? [userId, status] : [userId])) as unknown as LibraryRow[];
  return rows.map((lib) => toEntry(db, lib, workById(db, lib.work_id)));
}

/** The library entries, if any, for a list of works: one query for a whole listing page. */
export function lookupEntries(db: Db, userId: number, refs: WorkRef[]): Entry[] {
  const out: Entry[] = [];
  const find = db.prepare('SELECT * FROM works WHERE site = ? AND site_work_id = ?');
  for (const ref of refs) {
    const work = find.get(ref.site, ref.siteWorkId) as WorkRow | undefined;
    const lib = work && getRow(db, userId, work.id);
    if (work && lib) out.push(toEntry(db, lib, work));
  }
  return out;
}

/**
 * Add a work, or change the status of one already there. Adding marks everything
 * currently posted as "seen", so a new entry does not announce itself as an update.
 */
export function upsertEntry(db: Db, userId: number, ref: WorkRef, status: Status | undefined, now: string): Entry {
  const work = ensureWork(db, ref);
  const existing = getRow(db, userId, work.id);
  if (!existing) {
    db.prepare('INSERT INTO library (user_id, work_id, status, added_at, seen_chapters, seen_complete) VALUES (?, ?, ?, ?, ?, ?)').run(
      userId, work.id, status ?? 'to_read', now, work.chapters_posted ?? 0, work.complete,
    );
    if (status) applyStatus(db, userId, work, status, now);
  } else if (status && status !== existing.status) {
    applyStatus(db, userId, work, status, now);
  }
  return toEntry(db, getRow(db, userId, work.id)!, work);
}

/** Set a status and the dates that go with it. */
function applyStatus(db: Db, userId: number, work: WorkRow, status: Status, now: string): void {
  db.prepare(
    `UPDATE library SET status = ?,
       started_at  = CASE WHEN ? IN ('reading', 'finished') THEN COALESCE(started_at, ?) ELSE started_at END,
       finished_at = CASE WHEN ? = 'finished' THEN COALESCE(finished_at, ?) ELSE NULL END
     WHERE user_id = ? AND work_id = ?`,
  ).run(status, status, now, status, now, userId, work.id);
  // Putting a fic on the Finished shelf says "I have read all of it": everything posted counts as read.
  if (status === 'finished' && work.chapters_posted != null) {
    db.prepare('UPDATE library SET last_chapter = MAX(last_chapter, ?), seen_chapters = MAX(seen_chapters, ?), seen_complete = ?, progress_at = COALESCE(progress_at, ?) WHERE user_id = ? AND work_id = ?')
      .run(work.chapters_posted, work.chapters_posted, work.complete, now, userId, work.id);
  }
}

export interface ProgressInput {
  ref: WorkRef;
  /** Chapter the reader has reached (1-based; 0 = not started). */
  chapter?: number;
  /** Position through the reader's copy, 0..1. Used when the client cannot name a chapter. */
  fraction?: number;
  /** How many chapters the reader's copy holds (an e-reader file may be behind the site). */
  chaptersInCopy?: number;
  /** The reader reached the end of what they have. */
  finished?: boolean;
  /** Allow moving backwards (a deliberate re-read). */
  reread?: boolean;
  /** Only for a fic already in the hoard: one that is not is refused (404), not added. */
  ifHoarded?: boolean;
  at: string;
  client?: string;
}

export interface ProgressResult extends Entry {
  /** False when the report changed nothing (already at or past that point). */
  moved: boolean;
}

/**
 * The single way reading progress enters the system. Every client reports
 * here: the web app, the browser script, the Android app, e-reader bridges.
 *
 * Rules:
 *  - Progress only moves forward unless `reread` is set, so a device that syncs
 *    late cannot rewind a position reached elsewhere.
 *  - Reports are idempotent: sending the same one twice changes nothing.
 *  - A work not yet in the library is added as "reading".
 *  - Reaching the last posted chapter of a complete work marks it finished.
 */
export function reportProgress(db: Db, userId: number, input: ProgressInput): ProgressResult {
  const work = ensureWork(db, input.ref);
  const posted = work.chapters_posted;

  let chapter = input.chapter;
  if (chapter === undefined && input.fraction !== undefined) {
    const base = input.chaptersInCopy ?? posted;
    if (!base) throw bad('Send "chapter", or send "chaptersInCopy" with "fraction": this work\'s chapter count is not known yet.');
    // 99.5% counts as the end: e-readers rarely report exactly 100%.
    chapter = input.fraction >= 0.995 ? base : Math.floor(input.fraction * base + 1e-9);
  }
  if (chapter === undefined && input.finished) chapter = input.chaptersInCopy ?? posted ?? undefined;
  if (chapter === undefined) throw bad('Send "chapter", "fraction" or "finished".');
  if (input.chaptersInCopy !== undefined && chapter > input.chaptersInCopy) throw bad('"chapter" is beyond "chaptersInCopy".');
  // A position beyond what the catalogue knows is kept: the catalogue may simply be behind.

  let lib = getRow(db, userId, work.id);
  // (Told late, from a device that read with no connection: a fic unhoarded since stays unhoarded.)
  if (!lib && input.ifHoarded) throw notFound('That fic is not in your hoard.');
  if (!lib) {
    upsertEntry(db, userId, input.ref, chapter > 0 ? 'reading' : 'to_read', input.at);
    lib = getRow(db, userId, work.id)!;
  }

  const forward = chapter > lib.last_chapter;
  // Going back is meant only as of when it was done: a re-read told late (by a device that read with
  // no connection) does not undo reading reported since, from anywhere.
  const back = chapter < lib.last_chapter && input.reread === true && !(lib.progress_at && input.at < lib.progress_at);
  const moved = forward || back;
  if (moved) {
    // (The newest time stays: a forward move told late does not make the last reading look older.)
    db.prepare('UPDATE library SET last_chapter = ?, progress_at = MAX(COALESCE(progress_at, ?), ?) WHERE user_id = ? AND work_id = ?').run(chapter, input.at, input.at, userId, work.id);
    db.prepare('INSERT INTO reads (user_id, work_id, at, from_chapter, to_chapter, client) VALUES (?, ?, ?, ?, ?, ?)').run(
      userId, work.id, input.at, lib.last_chapter, chapter, input.client ?? null,
    );
    // Reading past a chapter means the reader has seen that it exists.
    db.prepare('UPDATE library SET seen_chapters = MAX(seen_chapters, ?) WHERE user_id = ? AND work_id = ?').run(chapter, userId, work.id);
    // A place inside a chapter that is now read is no longer a place to come back to.
    db.prepare('UPDATE library SET place_chapter = NULL, place_fraction = NULL, place_at = NULL WHERE user_id = ? AND work_id = ? AND place_chapter <= ?').run(userId, work.id, chapter);
  }

  const atEnd = posted != null && chapter >= posted;
  let status: Status | undefined;
  // A report that moves nothing changes nothing, with one exception: "finished" for a fic still being
  // read. It never takes a fic back off a shelf the reader has since chosen by hand (Dropped, Waiting).
  if (work.complete === 1 && atEnd && (moved || (input.finished && (lib.status === 'reading' || lib.status === 'to_read')))) status = 'finished';
  else if (back && lib.status === 'finished') status = 'reading';
  else if (forward && (lib.status === 'to_read' || lib.status === 'dropped')) status = 'reading';
  if (status && status !== lib.status) applyStatus(db, userId, work, status, input.at);
  if (status === 'finished') db.prepare('UPDATE library SET seen_complete = 1 WHERE user_id = ? AND work_id = ?').run(userId, work.id);

  return { ...toEntry(db, getRow(db, userId, work.id)!, work), moved };
}

/**
 * Remember where the reader stopped inside a chapter. Unlike progress this is not forward
 * only: scrolling back is as real as scrolling on, so the newest report wins. A place in a
 * chapter already read is not kept (a device that reports late), and nothing is kept for a
 * fic that is not in the hoard.
 */
export function setPlace(db: Db, userId: number, ref: WorkRef, chapter: number, fraction: number, at: string): Entry {
  const work = db.prepare('SELECT * FROM works WHERE site = ? AND site_work_id = ?').get(ref.site, ref.siteWorkId) as WorkRow | undefined;
  const lib = work && getRow(db, userId, work.id);
  if (!work || !lib) throw notFound('That fic is not in your hoard.');
  // `at` is when the reader was there: a report held back by a device that was offline does not undo a newer one.
  if (chapter > lib.last_chapter && (lib.place_at == null || at >= lib.place_at)) {
    db.prepare('UPDATE library SET place_chapter = ?, place_fraction = ?, place_at = ? WHERE user_id = ? AND work_id = ?').run(chapter, fraction, at, userId, work.id);
  }
  return toEntry(db, getRow(db, userId, work.id)!, work);
}

/** One fic to bring into a hoard, with whatever the place it comes from knew about the reading of it. */
export interface ImportItem {
  ref: WorkRef;
  status?: Status;
  chapter?: number;
  rating?: number;
  note?: string;
}

/**
 * Bring many fics into a hoard at once: a list of links, or what another tracker (or another
 * Fic Hoard) exported. A fic already in the hoard is left exactly as it is: an import adds, it
 * never moves, rewinds or overwrites.
 */
export function importEntries(db: Db, userId: number, items: ImportItem[], shelf: Status, now: string): { added: number; already: number } {
  let added = 0;
  let already = 0;
  const seen = new Set<string>();
  for (const item of items) {
    const key = `${item.ref.site}:${item.ref.siteWorkId}`;
    if (seen.has(key)) continue;
    seen.add(key);
    const work = ensureWork(db, item.ref);
    if (getRow(db, userId, work.id)) {
      already++;
      continue;
    }
    upsertEntry(db, userId, item.ref, item.status ?? shelf, now);
    if (item.chapter) {
      reportProgress(db, userId, { ref: item.ref, chapter: item.chapter, at: now, client: 'import' });
      // Reaching a chapter moves a fic between shelves by itself; the shelf it came with has the last word.
      if (item.status) applyStatus(db, userId, work, item.status, now);
    }
    if (item.rating !== undefined || item.note !== undefined) patchEntry(db, userId, item.ref, { rating: item.rating, note: item.note }, now);
    added++;
  }
  return { added, already };
}

/** What an import would do, without doing it: which of these fics are new to the hoard, and which are in it. */
export function previewImport(db: Db, userId: number, items: ImportItem[]): { new: string[]; have: string[] } {
  const mine = db.prepare('SELECT 1 FROM library l JOIN works w ON w.id = l.work_id WHERE l.user_id = ? AND w.site = ? AND w.site_work_id = ?');
  const fresh = new Set<string>();
  const have = new Set<string>();
  for (const item of items) (mine.get(userId, item.ref.site, item.ref.siteWorkId) ? have : fresh).add(`${item.ref.site}:${item.ref.siteWorkId}`);
  return { new: [...fresh], have: [...have] };
}

export function patchEntry(
  db: Db, userId: number, ref: WorkRef,
  patch: { status?: Status; rating?: number | null; note?: string | null }, now: string,
): Entry {
  const work = db.prepare('SELECT * FROM works WHERE site = ? AND site_work_id = ?').get(ref.site, ref.siteWorkId) as WorkRow | undefined;
  if (!work || !getRow(db, userId, work.id)) throw notFound('That fic is not in your hoard.');
  if (patch.status) applyStatus(db, userId, work, patch.status, now);
  if (patch.rating !== undefined) db.prepare('UPDATE library SET rating = ? WHERE user_id = ? AND work_id = ?').run(patch.rating, userId, work.id);
  if (patch.note !== undefined) db.prepare('UPDATE library SET note = ? WHERE user_id = ? AND work_id = ?').run(patch.note, userId, work.id);
  return toEntry(db, getRow(db, userId, work.id)!, work);
}

export function removeEntry(db: Db, userId: number, ref: WorkRef): void {
  const work = db.prepare('SELECT id FROM works WHERE site = ? AND site_work_id = ?').get(ref.site, ref.siteWorkId) as { id: number } | undefined;
  if (!work) throw notFound('That fic is not in your hoard.');
  const r = db.prepare('DELETE FROM library WHERE user_id = ? AND work_id = ?').run(userId, work.id);
  if (r.changes === 0) throw notFound('That fic is not in your hoard.');
  db.prepare('DELETE FROM reads WHERE user_id = ? AND work_id = ?').run(userId, work.id);
}

/** Works with something new since the reader last acknowledged: new chapters, or newly finished. */
export function listUpdates(db: Db, userId: number): Entry[] {
  return listLibrary(db, userId).filter((e) => e.status !== 'dropped' && e.status !== 'finished' && (e.newChapters > 0 || e.newlyComplete));
}

/** Acknowledge updates for the given works, or for everything when `refs` is omitted. */
export function markSeen(db: Db, userId: number, refs?: WorkRef[]): void {
  const sql = `UPDATE library SET
      seen_chapters = COALESCE((SELECT chapters_posted FROM works w WHERE w.id = library.work_id), seen_chapters),
      seen_complete = (SELECT complete FROM works w WHERE w.id = library.work_id)
    WHERE user_id = ?`;
  if (!refs) {
    db.prepare(sql).run(userId);
    return;
  }
  const one = db.prepare(`${sql} AND work_id = (SELECT id FROM works WHERE site = ? AND site_work_id = ?)`);
  for (const r of refs) one.run(userId, r.site, r.siteWorkId);
}

/**
 * The reader's own reading log: every move of their place in a fic they keep, in the order told,
 * and since when there has been one (the day their account was made).
 */
export function readingLog(db: Db, userId: number): { since: string; moves: unknown[] } {
  const { since } = db.prepare('SELECT created_at AS since FROM users WHERE id = ?').get(userId) as { since: string };
  const moves = db
    .prepare(
      `SELECT w.site, w.site_work_id AS siteWorkId, r.at, r.from_chapter AS fromChapter, r.to_chapter AS toChapter, r.client
       FROM reads r JOIN works w ON w.id = r.work_id WHERE r.user_id = ? ORDER BY r.id`,
    )
    .all(userId);
  return { since, moves };
}

/** Everything held about one person, for export. */
export function exportAccount(db: Db, userId: number): unknown {
  const user = db.prepare('SELECT u.username, u.email, u.rec_opt_in AS recOptIn, u.created_at AS createdAt, i.username AS invitedBy FROM users u LEFT JOIN users i ON i.id = u.invited_by WHERE u.id = ?').get(userId);
  const invites = db.prepare('SELECT i.note, i.created_at AS createdAt, i.used_at AS usedAt, u.username AS usedBy FROM invites i LEFT JOIN users u ON u.id = i.used_by WHERE i.created_by = ? ORDER BY i.id').all(userId);
  const tokens = db.prepare('SELECT kind, name, created_at AS createdAt, last_used_at AS lastUsedAt FROM tokens WHERE user_id = ?').all(userId);
  const signals = db
    .prepare('SELECT w.site, w.site_work_id AS siteWorkId, s.signal, s.aspects, s.hidden, s.updated_at AS updatedAt FROM signals s JOIN works w ON w.id = s.work_id WHERE s.user_id = ?')
    .all(userId);
  const exclusions = (db.prepare('SELECT tag FROM exclusions WHERE user_id = ?').all(userId) as { tag: string }[]).map((r) => r.tag);
  const reads = readingLog(db, userId).moves;
  // (When each place still known was last signed in from; its note is of no use to its person.)
  return { user, tokens, invites, library: listLibrary(db, userId), reads, signals, exclusions, savedSearches: getSavedSearches(db, userId), signedInFrom: placesOf(db, userId) };
}
