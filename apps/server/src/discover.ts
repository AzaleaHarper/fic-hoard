/**
 * Finding stories: searching the shared catalogue, and suggesting stories a
 * reader may like. Everything here works from tags, counts and the reader's
 * own shelves and signals. Nothing leaves the reader's account, and nothing a
 * reader says here counts for or against a story for anyone else.
 */
import { adapterFor } from '@fic-hoard/core';
import type { WorkRef } from '@fic-hoard/core';
import { ensureWork } from './catalogue.ts';
import type { WorkRow } from './catalogue.ts';
import type { Db } from './db.ts';
import { notFound } from './http.ts';

export const SIGNALS = ['more', 'less', 'exclude'] as const;
export type Signal = (typeof SIGNALS)[number];
export const ASPECTS = ['pairing', 'tropes', 'fandom', 'author', 'length'] as const;
export type Aspect = (typeof ASPECTS)[number];

/** A catalogued story as shown outside the library. */
export interface Found {
  site: string;
  siteWorkId: string;
  url: string;
  title: string;
  chaptersPosted: number | null;
  chaptersPlanned: number | null;
  words: number | null;
  complete: boolean;
  updatedAt: string | null;
  meta: unknown;
  /** The reader's shelf for it, when it is in their library. */
  shelf: string | null;
  signal: Signal | null;
  aspects: Aspect[];
  hidden: boolean;
}

interface SignalRow {
  work_id: number;
  signal: Signal | null;
  aspects: string | null;
  hidden: number;
}

function found(db: Db, userId: number, w: WorkRow): Found {
  const lib = db.prepare('SELECT status FROM library WHERE user_id = ? AND work_id = ?').get(userId, w.id) as { status: string } | undefined;
  const sig = db.prepare('SELECT signal, aspects, hidden FROM signals WHERE user_id = ? AND work_id = ?').get(userId, w.id) as unknown as SignalRow | undefined;
  return {
    site: w.site, siteWorkId: w.site_work_id, url: adapterFor(w.site)?.readUrl(w.site_work_id, 1) ?? w.url, title: w.title,
    chaptersPosted: w.chapters_posted, chaptersPlanned: w.chapters_planned, words: w.words, complete: w.complete === 1,
    updatedAt: w.site_updated_at, meta: JSON.parse(w.meta),
    shelf: lib?.status ?? null, signal: sig?.signal ?? null, aspects: sig?.aspects ? JSON.parse(sig.aspects) : [], hidden: sig?.hidden === 1,
  };
}

// --- signals and exclusions ---------------------------------------------------------

export function setSignal(db: Db, userId: number, ref: WorkRef, change: { signal?: Signal | null; aspects?: Aspect[]; hidden?: boolean }, now: string): Found {
  const work = ensureWork(db, ref);
  const cur = db.prepare('SELECT signal, aspects, hidden FROM signals WHERE user_id = ? AND work_id = ?').get(userId, work.id) as unknown as SignalRow | undefined;
  const signal = change.signal === undefined ? (cur?.signal ?? null) : change.signal;
  // Narrowing only means something for "more" and "less".
  const aspects = signal === 'more' || signal === 'less' ? (change.aspects ?? (cur?.aspects ? JSON.parse(cur.aspects) : [])) : [];
  const hidden = change.hidden === undefined ? (cur?.hidden ?? 0) : change.hidden ? 1 : 0;
  if (signal === null && !hidden) db.prepare('DELETE FROM signals WHERE user_id = ? AND work_id = ?').run(userId, work.id);
  else {
    db.prepare(
      `INSERT INTO signals (user_id, work_id, signal, aspects, hidden, updated_at) VALUES (?, ?, ?, ?, ?, ?)
       ON CONFLICT (user_id, work_id) DO UPDATE SET signal = excluded.signal, aspects = excluded.aspects, hidden = excluded.hidden, updated_at = excluded.updated_at`,
    ).run(userId, work.id, signal, aspects.length ? JSON.stringify(aspects) : null, hidden, now);
  }
  return found(db, userId, work);
}

export function clearSignal(db: Db, userId: number, ref: WorkRef): void {
  const work = db.prepare('SELECT id FROM works WHERE site = ? AND site_work_id = ?').get(ref.site, ref.siteWorkId) as { id: number } | undefined;
  if (!work || db.prepare('DELETE FROM signals WHERE user_id = ? AND work_id = ?').run(userId, work.id).changes === 0) throw notFound('You have said nothing about that story.');
}

/** Everything the reader has told the recommender, newest first. */
export function listSignals(db: Db, userId: number): Found[] {
  const rows = db.prepare('SELECT w.* FROM signals s JOIN works w ON w.id = s.work_id WHERE s.user_id = ? ORDER BY s.updated_at DESC').all(userId) as unknown as WorkRow[];
  return rows.map((w) => found(db, userId, w));
}

export function getExclusions(db: Db, userId: number): string[] {
  return (db.prepare('SELECT tag FROM exclusions WHERE user_id = ? ORDER BY tag').all(userId) as { tag: string }[]).map((r) => r.tag);
}

export function setExclusions(db: Db, userId: number, tags: string[]): string[] {
  db.prepare('DELETE FROM exclusions WHERE user_id = ?').run(userId);
  const insert = db.prepare('INSERT OR IGNORE INTO exclusions (user_id, tag) VALUES (?, ?)');
  for (const t of tags) insert.run(userId, t);
  return getExclusions(db, userId);
}

// --- searching the catalogue ----------------------------------------------------------

export interface SearchOptions {
  q?: string;
  fandom?: string;
  site?: string;
  complete?: boolean;
  sort?: 'updated' | 'longest' | 'shortest' | 'title';
  /** Leave out stories already on the reader's shelves (and count them in `inLibrary`). */
  hideMine?: boolean;
  limit: number;
  offset: number;
}

export function searchCatalogue(db: Db, userId: number, o: SearchOptions): { total: number; inLibrary: number; works: Found[] } {
  const where = ["w.observed_at IS NOT NULL", "w.title <> ''"];
  const args: (string | number)[] = [];
  for (const word of (o.q ?? '').trim().split(/\s+/).filter(Boolean).slice(0, 8)) {
    const like = `%${word.replace(/[\\%_]/g, '\\$&')}%`;
    where.push("(w.title LIKE ? ESCAPE '\\' OR EXISTS (SELECT 1 FROM work_tags t WHERE t.work_id = w.id AND t.tag LIKE ? ESCAPE '\\'))");
    args.push(like, like);
  }
  if (o.fandom) {
    where.push("EXISTS (SELECT 1 FROM work_tags t WHERE t.work_id = w.id AND t.kind = 'fandom' AND t.tag = ?)");
    args.push(o.fandom);
  }
  if (o.site) {
    where.push('w.site = ?');
    args.push(o.site);
  }
  if (o.complete !== undefined) {
    where.push('w.complete = ?');
    args.push(o.complete ? 1 : 0);
  }
  const order = { updated: 'w.site_updated_at DESC', longest: 'w.words DESC', shortest: 'w.words ASC', title: 'w.title COLLATE NOCASE ASC' }[o.sort ?? 'updated'];
  const mine = 'EXISTS (SELECT 1 FROM library l WHERE l.user_id = ? AND l.work_id = w.id)';
  const matching = `FROM works w WHERE ${where.join(' AND ')}`;
  const inLibrary = (db.prepare(`SELECT COUNT(*) AS n ${matching} AND ${mine}`).get(...args, userId) as { n: number }).n;
  const sql = o.hideMine ? `${matching} AND NOT ${mine}` : matching;
  if (o.hideMine) args.push(userId);
  const total = (db.prepare(`SELECT COUNT(*) AS n ${sql}`).get(...args) as { n: number }).n;
  const rows = db.prepare(`SELECT w.* ${sql} ORDER BY ${order} NULLS LAST, w.id DESC LIMIT ? OFFSET ?`).all(...args, o.limit, o.offset) as unknown as WorkRow[];
  return { total, inLibrary, works: rows.map((w) => found(db, userId, w)) };
}

/** Fandoms in the catalogue, most stories first: for the browse filter. */
export function listFandoms(db: Db): { fandom: string; works: number }[] {
  return db.prepare("SELECT tag AS fandom, COUNT(*) AS works FROM work_tags WHERE kind = 'fandom' GROUP BY tag ORDER BY works DESC, tag LIMIT 200").all() as unknown as { fandom: string; works: number }[];
}

// --- recommendations ----------------------------------------------------------------------

/** How much each kind of tag says about taste. */
const KIND_WEIGHT: Record<string, number> = { relationship: 1.2, fandom: 1.0, author: 0.8, tag: 0.6, length: 0.3, character: 0.3 };
const ASPECT_KINDS: Record<Aspect, string> = { pairing: 'relationship', tropes: 'tag', fandom: 'fandom', author: 'author', length: 'length' };

function lengthBucket(words: number | null): string | null {
  if (words == null) return null;
  return words < 5000 ? 'short' : words < 30_000 ? 'medium' : words < 100_000 ? 'long' : 'very long';
}

export interface Reason {
  /** fandom | relationship | tag | author | character | length */
  kind: string;
  tag: string;
  /** The story on the reader's side that this match comes from. */
  because: string;
  /** True when it comes from an explicit "more like this". */
  explicit: boolean;
}

export interface Recommendation {
  work: Found;
  reasons: Reason[];
}

/**
 * Suggest catalogued stories the reader does not have, by what they share with
 * the reader's shelves.
 *
 * Weight of each story on the reader's side, strongest first:
 *   1. what they said: "more like this" +3, "less like this" -3 (optionally only
 *      for the chosen parts); "do not learn from this" leaves it out entirely;
 *   2. their private rating: 5 stars +2 ... 1 star -2;
 *   3. what they did: finished +1, reading or waiting +0.5, to read +0.25, dropped -1.
 * Rare tags count for more than common ones. A story is suggested only when it shares a
 * fandom, pairing or author, or at least two tags, or matches something asked for outright.
 * Stories carrying a tag the reader
 * has excluded, and stories marked "not interested", are never suggested.
 */
export function recommend(db: Db, userId: number, opts: { limit: number; offset?: number; complete?: boolean }): { catalogue: number; total: number; recommendations: Recommendation[] } {
  const sources = db
    .prepare(
      `SELECT w.id, w.title, w.words, l.status, l.rating, s.signal, s.aspects
       FROM works w
       LEFT JOIN library l ON l.work_id = w.id AND l.user_id = ?1
       LEFT JOIN signals s ON s.work_id = w.id AND s.user_id = ?1
       WHERE l.work_id IS NOT NULL OR s.signal IS NOT NULL`,
    )
    .all(userId) as unknown as { id: number; title: string; words: number | null; status: string | null; rating: number | null; signal: Signal | null; aspects: string | null }[];

  const tagsFor = db.prepare('SELECT kind, tag FROM work_tags WHERE work_id = ?');
  const featuresOf = (id: number, words: number | null): [string, string][] => {
    const f = (tagsFor.all(id) as unknown as { kind: string; tag: string }[]).map((t) => [t.kind, t.tag] as [string, string]);
    const bucket = lengthBucket(words);
    if (bucket) f.push(['length', bucket]);
    return f;
  };
  const key = (kind: string, tag: string) => `${kind}\n${tag.toLowerCase()}`;

  // The reader's taste: a score per tag, remembering the strongest story behind it.
  const taste = new Map<string, { score: number; because: string; strength: number; explicit: boolean }>();
  for (const s of sources) {
    if (s.signal === 'exclude') continue;
    const explicit = s.signal === 'more' || s.signal === 'less';
    const weight = s.signal === 'more' ? 3 : s.signal === 'less' ? -3
      : s.rating != null ? s.rating - 3
      : ({ finished: 1, reading: 0.5, waiting: 0.5, to_read: 0.25, dropped: -1 } as Record<string, number>)[s.status ?? ''] ?? 0;
    if (!weight) continue;
    const only = explicit && s.aspects ? new Set((JSON.parse(s.aspects) as Aspect[]).map((a) => ASPECT_KINDS[a])) : null;
    for (const [kind, tag] of featuresOf(s.id, s.words)) {
      if (only && only.size && !only.has(kind)) continue;
      const k = key(kind, tag);
      const cur = taste.get(k) ?? { score: 0, because: s.title, strength: 0, explicit: false };
      cur.score += weight * (KIND_WEIGHT[kind] ?? 0.3);
      if (weight > cur.strength) Object.assign(cur, { because: s.title, strength: weight, explicit });
      taste.set(k, cur);
    }
  }

  const catalogue = (db.prepare("SELECT COUNT(*) AS n FROM works WHERE observed_at IS NOT NULL AND title <> ''").get() as { n: number }).n;
  if (!taste.size) return { catalogue, total: 0, recommendations: [] };

  // How common each tag is, so that a rare shared tag counts for more than a ubiquitous one.
  const df = new Map<string, number>();
  for (const r of db.prepare('SELECT kind, tag, COUNT(*) AS n FROM work_tags GROUP BY kind, tag').all() as unknown as { kind: string; tag: string; n: number }[]) df.set(key(r.kind, r.tag), r.n);
  const rarity = (k: string) => Math.log(1 + catalogue / (df.get(k) ?? 1));

  const excluded = new Set(getExclusions(db, userId).map((t) => t.toLowerCase()));
  const candidates = db
    .prepare(
      `SELECT w.* FROM works w
       WHERE w.observed_at IS NOT NULL AND w.title <> ''
         AND NOT EXISTS (SELECT 1 FROM library l WHERE l.work_id = w.id AND l.user_id = ?1)
         AND NOT EXISTS (SELECT 1 FROM signals s WHERE s.work_id = w.id AND s.user_id = ?1 AND (s.hidden = 1 OR s.signal IS NOT NULL))
         ${opts.complete === undefined ? '' : `AND w.complete = ${opts.complete ? 1 : 0}`}
       ORDER BY w.observed_at DESC LIMIT 5000`,
    )
    .all(userId) as unknown as WorkRow[];

  const scored: { work: WorkRow; score: number; reasons: Reason[] }[] = [];
  for (const w of candidates) {
    const features = featuresOf(w.id, w.words);
    if (features.some(([, tag]) => excluded.has(tag.toLowerCase()))) continue;
    let score = 0;
    const hits: { kind: string; tag: string; part: number; because: string; explicit: boolean }[] = [];
    for (const [kind, tag] of features) {
      const k = key(kind, tag);
      const t = taste.get(k);
      if (!t) continue;
      const part = t.score * (kind === 'length' ? 1 : rarity(k));
      score += part;
      if (part > 0 && kind !== 'length') hits.push({ kind, tag, part, because: t.because, explicit: t.explicit });
    }
    // A long tag list should not win just by being long.
    score /= Math.sqrt(Math.max(1, features.length));
    if (score <= 0 || !hits.length) continue;
    // One shared trope is not a reason to suggest a story. It takes a shared fandom, pairing
    // or author, or two shared tags, or something the reader asked for outright.
    const strong = hits.some((h) => h.explicit || h.kind === 'fandom' || h.kind === 'relationship' || h.kind === 'author');
    if (!strong && hits.filter((h) => h.kind === 'tag').length < 2) continue;
    hits.sort((a, b) => b.part - a.part);
    scored.push({ work: w, score, reasons: hits.slice(0, 3).map(({ kind, tag, because, explicit }) => ({ kind, tag, because, explicit })) });
  }
  scored.sort((a, b) => b.score - a.score);
  const from = opts.offset ?? 0;
  return { catalogue, total: scored.length, recommendations: scored.slice(from, from + opts.limit).map((s) => ({ work: found(db, userId, s.work), reasons: s.reasons })) };
}
