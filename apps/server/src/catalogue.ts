import type { WorkMeta, WorkRef } from '@fic-hoard/core';
import { indexTags } from './db.ts';
import type { Db } from './db.ts';

export interface WorkRow {
  id: number;
  site: string;
  site_work_id: string;
  url: string;
  title: string;
  meta: string;
  chapters_posted: number | null;
  chapters_planned: number | null;
  words: number | null;
  complete: number;
  site_updated_at: string | null;
  observed_at: string | null;
}

export function findWork(db: Db, ref: Pick<WorkRef, 'site' | 'siteWorkId'>): WorkRow | undefined {
  return db.prepare('SELECT * FROM works WHERE site = ? AND site_work_id = ?').get(ref.site, ref.siteWorkId) as WorkRow | undefined;
}

/** Make sure a work has a catalogue row, even before anyone has seen its metadata. */
export function ensureWork(db: Db, ref: WorkRef): WorkRow {
  db.prepare('INSERT OR IGNORE INTO works (site, site_work_id, url) VALUES (?, ?, ?)').run(ref.site, ref.siteWorkId, ref.url);
  return findWork(db, ref)!;
}

/**
 * Record what a client (or the server) just saw for a work.
 *
 * The newest observation wins, with one exception: sites serve signed-out
 * visitors cached pages, so an observation whose own "updated" date is older
 * than the one already stored is stale and is ignored. A lower chapter count
 * with the same or a newer date is accepted, because authors delete chapters.
 *
 * Once a dated report is held, one that gives no date cannot say the fic has moved on: its
 * chapters, words and whether it is finished are not taken (it may fill what is not known).
 * Otherwise a report that leaves its date out would always win, and could say a fic has 96 new
 * chapters for everyone who hoards it.
 */
export function observe(db: Db, meta: WorkMeta, now: string): WorkRow {
  const before = ensureWork(db, meta);
  // A date held that is ahead of today (a site east of here, or one sent to shut real reports out)
  // counts as today's: a report dated today is never stale.
  const today = now.slice(0, 10);
  const heldDate = before.site_updated_at && before.site_updated_at > today ? today : before.site_updated_at;
  if (heldDate && meta.updatedAt && meta.updatedAt < heldDate) return before;

  // Not every client sees everything. A listing has no publish date and, on a fandom's own
  // page, no fandom; an e-reader bridge has no summary, categories or series. What a report does
  // not say is not thereby gone: the value already held is kept. (The cost: a writer who removes
  // every tag of one kind is not noticed. A report saying less is far more often a narrower view.)
  const held = JSON.parse(before.meta || '{}') as Partial<WorkMeta>;
  const keep: Partial<WorkMeta> = {};
  for (const k of ['summary', 'rating', 'language', 'publishedAt', 'words', 'chaptersPosted'] as const) {
    if ((meta[k] === undefined || meta[k] === '') && held[k] != null) (keep as Record<string, unknown>)[k] = held[k];
  }
  // (`null` for the planned count is something said: "the writer does not know how many". Only silence keeps the old one.)
  if (meta.chaptersPlanned === undefined && held.chaptersPlanned !== undefined) keep.chaptersPlanned = held.chaptersPlanned;
  // Nor is a finished fic made unfinished by a report that says nothing of how many chapters are to
  // be (a forum's later reader pages and its lists do not say whether a story is complete).
  if (meta.chaptersPlanned === undefined && !meta.complete && before.complete === 1) keep.complete = true;
  for (const k of ['authors', 'fandoms', 'relationships', 'characters', 'tags', 'warnings', 'categories', 'series'] as const) {
    if (!meta[k]?.length && held[k]?.length) (keep as Record<string, unknown>)[k] = held[k];
  }
  // An author named again without their page (an e-reader bridge knows names only) keeps the
  // page held for that name: the same writer, seen from further away.
  const pages = new Map((held.authors ?? []).flatMap((a) => (a.url ? [[a.name, a.url] as const] : [])));
  if (pages.size && meta.authors.some((a) => !a.url && pages.has(a.name))) {
    keep.authors = meta.authors.map((a) => (a.url || !pages.has(a.name) ? a : { ...a, url: pages.get(a.name) }));
  }
  if (heldDate && !meta.updatedAt) {
    for (const k of ['chaptersPosted', 'chaptersPlanned', 'words', 'wordsRounded'] as const) {
      if (held[k] !== undefined) (keep as Record<string, unknown>)[k] = held[k];
    }
    keep.complete = before.complete === 1;
  }
  if (keep.words !== undefined && held.wordsRounded) keep.wordsRounded = true;
  if (Object.keys(keep).length) meta = { ...meta, ...keep };

  // A phone page gives a rounded count ("13k+", at least 13,000). A count already held that
  // fits it is the better one: keep it (rounded or exact, as it was), so that a rounded report
  // is not taken for a change.
  if (meta.wordsRounded && before.words != null && meta.words != null && before.words >= meta.words) {
    const { wordsRounded: _, ...rest } = meta;
    meta = { ...rest, words: before.words, ...(held.wordsRounded ? { wordsRounded: true } : {}) };
  }

  const chapters = meta.chaptersPosted ?? null;
  const words = meta.words ?? null;
  const complete = meta.complete ? 1 : 0;
  db.prepare(
    `UPDATE works SET title = ?, meta = ?, chapters_posted = ?, chapters_planned = ?, words = ?, complete = ?,
       site_updated_at = COALESCE(?, site_updated_at), observed_at = ? WHERE id = ?`,
  ).run(meta.title, JSON.stringify(meta), chapters, meta.chaptersPlanned ?? null, words, complete, meta.updatedAt ?? null, now, before.id);

  if (before.observed_at === null) {
    // Learning about a work for the first time is not an update: people who added it
    // by link before anything was known should not be told every chapter is new.
    db.prepare('UPDATE library SET seen_chapters = MAX(seen_chapters, ?), seen_complete = ? WHERE work_id = ?').run(chapters ?? 0, complete, before.id);
    // Whoever shelved it as Finished before its length was known has read all of it.
    if (chapters != null) db.prepare("UPDATE library SET last_chapter = MAX(last_chapter, ?), progress_at = COALESCE(progress_at, ?) WHERE work_id = ? AND status = 'finished'").run(chapters, now, before.id);
  }

  indexTags(db, before.id, meta);

  const changed = before.observed_at === null || before.chapters_posted !== chapters || before.words !== words || before.complete !== complete;
  if (changed) {
    db.prepare('INSERT INTO work_events (work_id, at, chapters_posted, words, complete) VALUES (?, ?, ?, ?, ?)').run(before.id, now, chapters, words, complete);
  }
  return findWork(db, meta)!;
}

/**
 * Forgets what has been reported of a work (by the people who run the server, when what is held is
 * wrong, or was sent to mislead): its details, tags and history of changes. Nobody's hoard changes.
 * The next report fills it in afresh, and, as for a work first learned of, is not news to anyone
 * (see `observe`). False: no such work is known.
 */
export function resetWork(db: Db, ref: Pick<WorkRef, 'site' | 'siteWorkId'>): boolean {
  const work = findWork(db, ref);
  if (!work) return false;
  db.prepare(
    `UPDATE works SET title = '', meta = '{}', chapters_posted = NULL, chapters_planned = NULL, words = NULL, complete = 0,
       site_updated_at = NULL, observed_at = NULL WHERE id = ?`,
  ).run(work.id);
  db.prepare('DELETE FROM work_tags WHERE work_id = ?').run(work.id);
  db.prepare('DELETE FROM work_events WHERE work_id = ?').run(work.id);
  return true;
}

/**
 * Words posted after the reader's position, when history allows it: the word
 * count now, minus the word count when the work had `lastChapter` chapters.
 */
export function unreadWords(db: Db, work: WorkRow, lastChapter: number): number | undefined {
  if (work.chapters_posted == null) return undefined;
  if (lastChapter >= work.chapters_posted) return 0;
  if (work.words == null) return undefined;
  if (lastChapter === 0) return work.words;
  const then = db
    .prepare('SELECT words FROM work_events WHERE work_id = ? AND chapters_posted = ? AND words IS NOT NULL ORDER BY id DESC LIMIT 1')
    .get(work.id, lastChapter) as { words: number } | undefined;
  return then ? Math.max(0, work.words - then.words) : undefined;
}
