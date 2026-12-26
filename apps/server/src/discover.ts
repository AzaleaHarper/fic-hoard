/**
 * Finding fics: searching the shared catalogue, and suggesting fics a
 * reader may like. Everything here works from tags, counts and the reader's
 * own shelves and signals. Nothing leaves the reader's account, and nothing a
 * reader says here counts for or against a fic for anyone else.
 */
import { adapterFor, fandomKey, fold, nameKey, personKey } from '@fic-hoard/core';
import type { WorkRef } from '@fic-hoard/core';
import { ensureWork } from './catalogue.ts';
import type { WorkRow } from './catalogue.ts';
import type { Db } from './db.ts';
import { bad, notFound } from './http.ts';

export const SIGNALS = ['more', 'less', 'exclude'] as const;
export type Signal = (typeof SIGNALS)[number];
export const ASPECTS = ['pairing', 'tropes', 'fandom', 'author', 'length'] as const;
export type Aspect = (typeof ASPECTS)[number];

/** A catalogued fic as shown outside the library. */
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

// --- the next part of a series ------------------------------------------------------

/** A series' own number, from its address on Archive of Our Own (the one site with series). */
const seriesId = (url: unknown): string | null => (typeof url === 'string' ? (/^[^?#]*\/series\/(\d{1,12})(?=$|[/?#])/.exec(url)?.[1] ?? null) : null);

export interface NextPart {
  /** The series' number on Archive of Our Own. */
  series: string;
  position: number;
  work: Found;
}

/**
 * The parts that come next in the series the reader has finished a part of (the 100 finished last),
 * of those the catalogue holds and the reader does not. What it does not hold is not listed: the
 * catalogue knows a series only from the pages of its parts.
 */
export function nextParts(db: Db, userId: number): NextPart[] {
  // (Compared as numbers and names here, not in the query: a series' address is as its page wrote it.)
  const parts = (json: string | null) => (JSON.parse(json ?? '[]') as { url?: string; position?: number }[])
    .flatMap((s) => { const id = seriesId(s.url); return id && s.position ? [{ id, position: s.position }] : []; });
  const finished = db
    .prepare(`SELECT json_extract(w.meta, '$.series') AS series FROM library l JOIN works w ON w.id = l.work_id
      WHERE l.user_id = ? AND l.status = 'finished' AND w.site = 'ao3' AND json_array_length(w.meta, '$.series') > 0
      ORDER BY l.finished_at DESC LIMIT 100`)
    .all(userId) as unknown as { series: string }[];
  const wanted = new Set(finished.flatMap((f) => parts(f.series).map((p) => `${p.id} ${p.position + 1}`)));
  if (wanted.size === 0) return [];
  const others = db
    .prepare(`SELECT w.id, json_extract(w.meta, '$.series') AS series FROM works w
      WHERE w.site = 'ao3' AND w.observed_at IS NOT NULL AND w.title <> '' AND json_array_length(w.meta, '$.series') > 0
        AND NOT EXISTS (SELECT 1 FROM library l WHERE l.user_id = ? AND l.work_id = w.id)
      ORDER BY w.observed_at, w.id`)
    .all(userId) as unknown as { id: number; series: string }[];
  // Two fics said to be the same part (a series put in another order since one was seen): the one seen last.
  const next = new Map<string, { series: string; position: number; id: number }>();
  for (const w of others) {
    for (const p of parts(w.series)) if (wanted.has(`${p.id} ${p.position}`)) next.set(`${p.id} ${p.position}`, { series: p.id, position: p.position, id: w.id });
  }
  const row = db.prepare('SELECT * FROM works WHERE id = ?');
  return [...next.values()].map((n) => ({ series: n.series, position: n.position, work: found(db, userId, row.get(n.id) as unknown as WorkRow) }));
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
  if (!work || db.prepare('DELETE FROM signals WHERE user_id = ? AND work_id = ?').run(userId, work.id).changes === 0) throw notFound('You have said nothing about that fic.');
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

// --- saved searches -------------------------------------------------------------------

/** A search a reader saved in Browse, as the app writes it: its name, words, filter line, order and places. */
export interface SavedSearch {
  name: string;
  q: string;
  filters: string;
  sort: string;
  places: string[];
}

/** The most searches a reader can keep saved. (docs/API.md says it too: a test holds the two together.) */
export const MOST_SAVED = 100;

/** The reader's saved searches, in the order they were saved. */
export function getSavedSearches(db: Db, userId: number): SavedSearch[] {
  const rows = db.prepare('SELECT name, q, filters, sort, places FROM saved_searches WHERE user_id = ? ORDER BY position').all(userId) as {
    name: string;
    q: string;
    filters: string;
    sort: string;
    places: string;
  }[];
  return rows.map((r) => ({ name: r.name, q: r.q, filters: r.filters, sort: r.sort, places: JSON.parse(r.places) as string[] }));
}

/**
 * Keeps [search]: in the place of the one saved under the same name, whatever its capitals (the
 * name takes the capitals given now), or after all the others. Answers all that are now kept.
 * One device saving while another does loses neither: each says only what it keeps.
 */
export function keepSavedSearch(db: Db, userId: number, search: SavedSearch): SavedSearch[] {
  const key = nameKeyOf(search.name);
  const values = [search.name, search.q, search.filters, search.sort, JSON.stringify(search.places)];
  const replaced = db
    .prepare('UPDATE saved_searches SET name = ?, q = ?, filters = ?, sort = ?, places = ? WHERE user_id = ? AND name_key = ?')
    .run(...values, userId, key);
  if (Number(replaced.changes) === 0) {
    const { n, last } = db.prepare('SELECT COUNT(*) AS n, MAX(position) AS last FROM saved_searches WHERE user_id = ?').get(userId) as { n: number; last: number | null };
    if (n >= MOST_SAVED) throw bad(`At most ${MOST_SAVED} searches can be saved: forget one first.`);
    db.prepare('INSERT INTO saved_searches (user_id, name_key, position, name, q, filters, sort, places) VALUES (?, ?, ?, ?, ?, ?, ?, ?)').run(userId, key, (last ?? 0) + 1, ...values);
  }
  return getSavedSearches(db, userId);
}

/** Keeps the search saved under [name] (whatever its capitals) no longer, if there is one. Answers all that are now kept. */
export function forgetSavedSearch(db: Db, userId: number, name: string): SavedSearch[] {
  db.prepare('DELETE FROM saved_searches WHERE user_id = ? AND name_key = ?').run(userId, nameKeyOf(name));
  return getSavedSearches(db, userId);
}

/** A saved search's name as it is compared: in small letters, as the app compares it. */
function nameKeyOf(name: string): string {
  return name.toLowerCase();
}

// --- searching the catalogue ----------------------------------------------------------

/**
 * The orders the catalogue can be searched in: newest update or newest posted, the most liked,
 * followed, commented on or read (by the counts its site shows: kudos or favs, bookmarks or
 * follows, comments or reviews, hits or views), the longest, the shortest, by title.
 */
export const SORTS = ['updated', 'published', 'liked', 'followed', 'commented', 'read', 'longest', 'shortest', 'title'] as const;
export type Sort = (typeof SORTS)[number];

export interface SearchOptions {
  q?: string;
  fandom?: string;
  site?: string;
  complete?: boolean;
  sort?: Sort;
  /** Leave out fics already on the reader's shelves (and count them in `inLibrary`). */
  hideMine?: boolean;
  limit: number;
  offset: number;
}

/** What a reader typed into the search box, taken apart. */
export interface ParsedQuery {
  /** Plain words: each must be somewhere in the title, a tag or the summary. `not` reverses it. */
  words: { text: string; not: boolean }[];
  /** "fandom:x", "pairing:a/b", "character:x", "tag:x", "author:x": each must match a tag of that kind. */
  fields: { kind: string; value: string; not: boolean }[];
  site?: string;
  /** Sites left out ("-site:ffn"). */
  sitesNot: string[];
  complete?: boolean;
  minWords?: number;
  maxWords?: number;
  /** Ratings asked for (any of them), and ratings left out, as each site writes them. */
  ratings: string[];
  ratingsNot: string[];
  language?: string;
}

const FIELD_KINDS: Record<string, string> = {
  fandom: 'fandom', pairing: 'relationship', ship: 'relationship', relationship: 'relationship',
  character: 'character', char: 'character', tag: 'tag', author: 'author', by: 'author',
  // FanFiction.Net's genres are its tags; on Archive of Our Own the same words are tags too.
  genre: 'tag',
  // Archive of Our Own's categories (F/M, Gen, ...) and warnings.
  category: 'category', warning: 'warning',
};

/**
 * One rating, as both sites write it: "rating:teen" is Archive of Our Own's "Teen And Up
 * Audiences" and FanFiction.Net's "T". FanFiction.Net's K and K+ are general audiences.
 */
export const RATINGS: Record<string, string[]> = {
  general: ['General Audiences', 'K', 'K+'],
  teen: ['Teen And Up Audiences', 'T'],
  mature: ['Mature', 'M'],
  explicit: ['Explicit', 'MA'],
  unrated: ['Not Rated'],
};
const RATING_WORDS: Record<string, string> = { g: 'general', t: 'teen', m: 'mature', e: 'explicit', 'not rated': 'unrated', notrated: 'unrated', none: 'unrated' };

/**
 * One language, as both sites write it: Archive of Our Own in the language's own words, FanFiction.Net
 * in English ("language:spanish" is "Español" and "Spanish").
 */
export const LANGUAGES: Record<string, string[]> = {
  english: ['English'],
  spanish: ['Español', 'Spanish'],
  french: ['Français', 'French'],
  german: ['Deutsch', 'German'],
  portuguese: ['Português brasileiro', 'Português europeu', 'Portuguese'],
  italian: ['Italiano', 'Italian'],
  russian: ['Русский', 'Russian'],
  chinese: ['中文-普通话 國語', '中文-广东话 粵語', '中文-客家话', '中文-吴语', '中文-闽南话 臺語', 'Chinese'],
  japanese: ['日本語', 'Japanese'],
  polish: ['Polski', 'Polish'],
  indonesian: ['Bahasa Indonesia', 'Indonesian'],
  vietnamese: ['Tiếng Việt', 'Vietnamese'],
};

/** What a rating word stands for, as the sites write it ("teen" -> both sites' names for it). */
function ratingNames(word: string): string[] {
  const w = word.trim().toLowerCase();
  const key = Object.hasOwn(RATINGS, w) ? w : RATING_WORDS[w];
  if (key) return RATINGS[key]!;
  for (const names of Object.values(RATINGS)) {
    const found = names.find((n) => n.toLowerCase() === w);
    if (found) return [found];
  }
  return [];
}
const amount = (digits: string, k: string | undefined) => Number(digits.replace(/,/g, '')) * (k ? 1000 : 1);

/**
 * Take a search apart. Plain words search everything; a word can be aimed:
 *   fandom:"harry potter"   pairing:hermione/draco   character:luz   tag:"slow burn"   author:someone
 *   site:ao3   complete:yes   words>50k   words<5000   rating:teen   language:english
 *   rating:general,teen   genre:romance   category:f/f   -warning:"major character death"
 * A leading "-" means "without": -tag:angst, -site:ffn, -crossover. Anything not understood is a plain word.
 */
export function parseQuery(q: string): ParsedQuery {
  const out: ParsedQuery = { words: [], fields: [], sitesNot: [], ratings: [], ratingsNot: [] };
  for (const m of q.matchAll(/(-?)(?:([A-Za-z]+)(:|[<>]=?))?(?:"([^"]*)"|(\S+))/g)) {
    if (out.words.length + out.fields.length >= 12) break;
    const not = m[1] === '-';
    const key = m[2]?.toLowerCase();
    const op = m[3];
    const value = (m[4] ?? m[5] ?? '').trim();
    if (!value) continue;
    const size = /^([\d,]+)(k)?$/i.exec(value);
    if (key === 'words' && size && op !== ':') {
      if (op!.startsWith('>')) out.minWords = amount(size[1]!, size[2]);
      else out.maxWords = amount(size[1]!, size[2]);
    } else if (key && op === ':' && Object.hasOwn(FIELD_KINDS, key)) out.fields.push({ kind: FIELD_KINDS[key]!, value, not });
    else if (key === 'site' && op === ':' && adapterFor(value.toLowerCase())) {
      if (not) out.sitesNot.push(value.toLowerCase());
      else out.site = value.toLowerCase();
    }
    else if (key === 'complete' && op === ':' && /^(yes|no|true|false)$/i.test(value)) out.complete = /^(yes|true)$/i.test(value) !== not;
    else if (key === 'rating' && op === ':' && value.split(',').every((each) => ratingNames(each).length > 0)) {
      // rating:general,teen - any of them; -rating:explicit - none of it.
      for (const each of value.split(',')) (not ? out.ratingsNot : out.ratings).push(...ratingNames(each));
    }
    else if ((key === 'language' || key === 'lang') && op === ':') out.language = value;
    else out.words.push({ text: (key ? `${m[2]}${op}` : '') + value, not });
  }
  return out;
}

const like = (text: string) => `%${text.replace(/[\\%_]/g, '\\$&')}%`;
/** A LIKE pattern for [text] as whole words, in a value written between spaces. */
const word = (text: string) => `% ${text.replace(/[\\%_]/g, '\\$&')} %`;

export function searchCatalogue(db: Db, userId: number, o: SearchOptions): { total: number; inLibrary: number; works: Found[] } {
  const where = ["w.observed_at IS NOT NULL", "w.title <> ''"];
  const args: (string | number)[] = [];
  const parsed = parseQuery(o.q ?? '');

  // A plain word may be in the title, in any tag as its site wrote it, in any tag's key (so
  // "pokemon" finds "Pokémon"), or in the summary.
  for (const word of parsed.words) {
    const key = fold(word.text);
    where.push(`${word.not ? 'NOT ' : ''}(w.title LIKE ? ESCAPE '\\'
      OR EXISTS (SELECT 1 FROM work_tags t WHERE t.work_id = w.id AND (t.tag LIKE ? ESCAPE '\\'${key ? " OR t.norm LIKE ? ESCAPE '\\'" : ''}))
      OR json_extract(w.meta, '$.summary') LIKE ? ESCAPE '\\')`);
    args.push(like(word.text), like(word.text), ...(key ? [like(key)] : []), like(word.text));
  }
  // An aimed word must match one tag of its kind, in whole words: by what the site wrote, or by its
  // key, which is the same on every site ("character:eda" is not Luz Noceda; "character:luz" is). A
  // pairing matches when one pairing has everyone named, in any order.
  for (const f of parsed.fields) {
    const parts = f.kind === 'relationship' ? f.value.split(/\/|\s&\s/).map((p) => p.trim()).filter(Boolean) : [f.value];
    const each = parts.map(() => "((' ' || lower(t.tag) || ' ') LIKE ? ESCAPE '\\' OR (' ' || replace(t.norm, '/', ' ') || ' ') LIKE ? ESCAPE '\\')").join(' AND ');
    where.push(`${f.not ? 'NOT ' : ''}EXISTS (SELECT 1 FROM work_tags t WHERE t.work_id = w.id AND t.kind = ? AND ${each})`);
    args.push(f.kind);
    for (const p of parts) {
      const key = (f.kind === 'relationship' ? personKey(p) : nameKey(f.kind, p)) || fold(p);
      args.push(word(p.toLowerCase()), word(key));
    }
  }
  if (o.fandom) {
    // The fandom filter is by key, so one choice covers every site's name for that fandom.
    where.push("EXISTS (SELECT 1 FROM work_tags t WHERE t.work_id = w.id AND t.kind = 'fandom' AND t.norm = ?)");
    args.push(fandomKey(o.fandom));
  }
  const site = o.site ?? parsed.site;
  if (site) {
    where.push('w.site = ?');
    args.push(site);
  }
  for (const left of parsed.sitesNot) {
    where.push('w.site <> ?');
    args.push(left);
  }
  const complete = o.complete ?? parsed.complete;
  if (complete !== undefined) {
    where.push('w.complete = ?');
    args.push(complete ? 1 : 0);
  }
  if (parsed.minWords !== undefined) {
    where.push('w.words >= ?');
    args.push(parsed.minWords);
  }
  if (parsed.maxWords !== undefined) {
    where.push('w.words <= ?');
    args.push(parsed.maxWords);
  }
  for (const [names, not] of [[parsed.ratings, false], [parsed.ratingsNot, true]] as const) {
    if (names.length === 0) continue;
    const marks = names.map(() => '?').join(', ');
    where.push(not ? `COALESCE(json_extract(w.meta, '$.rating'), '') NOT IN (${marks})` : `json_extract(w.meta, '$.rating') IN (${marks})`);
    args.push(...names);
  }
  if (parsed.language) {
    const names = LANGUAGES[parsed.language.toLowerCase()];
    if (names) {
      where.push(`json_extract(w.meta, '$.language') IN (${names.map(() => '?').join(', ')})`);
      args.push(...names);
    } else {
      where.push(`json_extract(w.meta, '$.language') LIKE ? ESCAPE '\\'`);
      args.push(like(parsed.language));
    }
  }
  const count = (key: string) => `json_extract(w.meta, '$.${key}') DESC`;
  const order = {
    updated: 'w.site_updated_at DESC',
    published: `json_extract(w.meta, '$.publishedAt') DESC`,
    liked: count('likes'),
    followed: count('follows'),
    commented: count('comments'),
    read: count('hits'),
    longest: 'w.words DESC',
    shortest: 'w.words ASC',
    title: 'w.title COLLATE NOCASE ASC',
  }[o.sort ?? 'updated'];
  const mine = 'EXISTS (SELECT 1 FROM library l WHERE l.user_id = ? AND l.work_id = w.id)';
  const matching = `FROM works w WHERE ${where.join(' AND ')}`;
  const inLibrary = (db.prepare(`SELECT COUNT(*) AS n ${matching} AND ${mine}`).get(...args, userId) as { n: number }).n;
  const sql = o.hideMine ? `${matching} AND NOT ${mine}` : matching;
  if (o.hideMine) args.push(userId);
  const total = (db.prepare(`SELECT COUNT(*) AS n ${sql}`).get(...args) as { n: number }).n;
  const rows = db.prepare(`SELECT w.* ${sql} ORDER BY ${order} NULLS LAST, w.id DESC LIMIT ? OFFSET ?`).all(...args, o.limit, o.offset) as unknown as WorkRow[];
  return { total, inLibrary, works: rows.map((w) => found(db, userId, w)) };
}

/**
 * Fandoms in the catalogue, most fics first: for the browse filter. One entry per fandom,
 * however many names the sites have for it; shown under the name most fics use.
 */
/**
 * Names of one kind (character, relationship, tag, category, warning) the catalogue's fics carry,
 * most fics first: what a reader typing into a filter box is offered. `fandom` (a fandom's key, or
 * any site's name for it) keeps it to that fandom's fics; `q` to names that have it in them.
 */
export function listNames(db: Db, o: { kind: string; fandom?: string; q?: string; limit: number }): { name: string; works: number }[] {
  const where = ['t.kind = ?'];
  const args: (string | number)[] = [o.kind];
  if (o.fandom) {
    where.push("EXISTS (SELECT 1 FROM work_tags f WHERE f.work_id = t.work_id AND f.kind = 'fandom' AND f.norm = ?)");
    args.push(fandomKey(o.fandom));
  }
  const typed = o.q?.trim();
  if (typed) {
    const key = nameKey(o.kind, typed);
    where.push(`(t.tag LIKE ? ESCAPE '\\'${key ? " OR t.norm LIKE ? ESCAPE '\\'" : ''})`);
    args.push(like(typed), ...(key ? [like(key)] : []));
  }
  return db.prepare(`SELECT t.tag AS name, COUNT(DISTINCT t.work_id) AS works FROM work_tags t
      JOIN works w ON w.id = t.work_id AND w.observed_at IS NOT NULL
      WHERE ${where.join(' AND ')} GROUP BY t.tag ORDER BY works DESC, t.tag COLLATE NOCASE LIMIT ?`)
    .all(...args, o.limit) as unknown as { name: string; works: number }[];
}

export function listFandoms(db: Db): { key: string; fandom: string; works: number; names: number }[] {
  // One pass over the fandom tags, counted per name; the names are then gathered per fandom here.
  // (Asking the database for "the most used name" once per fandom read every fandom tag each time:
  // seconds at twenty thousand fics, with every other request waiting behind it.)
  const rows = db
    .prepare("SELECT norm AS key, tag, COUNT(DISTINCT work_id) AS n FROM work_tags WHERE kind = 'fandom' AND norm <> '' GROUP BY norm, tag")
    .all() as unknown as { key: string; tag: string; n: number }[];
  const works = new Map(
    (db.prepare("SELECT norm AS key, COUNT(DISTINCT work_id) AS n FROM work_tags WHERE kind = 'fandom' AND norm <> '' GROUP BY norm").all() as unknown as { key: string; n: number }[]).map((r) => [r.key, r.n]),
  );
  const by = new Map<string, { key: string; fandom: string; top: number; works: number; names: number }>();
  for (const r of rows) {
    const cur = by.get(r.key);
    if (!cur) by.set(r.key, { key: r.key, fandom: r.tag, top: r.n, works: works.get(r.key) ?? r.n, names: 1 });
    else {
      cur.names++;
      // Most used name first; then the shorter; then the earlier in the alphabet.
      if (r.n > cur.top || (r.n === cur.top && (r.tag.length < cur.fandom.length || (r.tag.length === cur.fandom.length && r.tag < cur.fandom)))) {
        cur.fandom = r.tag;
        cur.top = r.n;
      }
    }
  }
  return [...by.values()]
    .sort((a, b) => b.works - a.works || (a.fandom < b.fandom ? -1 : a.fandom > b.fandom ? 1 : 0))
    .slice(0, 200)
    .map(({ key, fandom, works: w, names }) => ({ key, fandom, works: w, names }));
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
  /** The fic on the reader's side that this match comes from. */
  because: string;
  /** True when it comes from an explicit "more like this". */
  explicit: boolean;
}

export interface Recommendation {
  work: Found;
  reasons: Reason[];
}

/**
 * Suggest catalogued fics the reader does not have, by what they share with
 * the reader's shelves.
 *
 * Weight of each fic on the reader's side, strongest first:
 *   1. what they said: "more like this" +3, "less like this" -3 (optionally only
 *      for the chosen parts); "do not learn from this" leaves it out entirely;
 *   2. their private rating: 5 stars +2 ... 1 star -2;
 *   3. what they did: finished +1, reading or waiting +0.5, to read +0.25, dropped -1.
 * Rare tags count for more than common ones. A fic is suggested only when it shares a
 * fandom, pairing or author, or at least two tags, or matches something asked for outright.
 * Fics carrying a tag the reader
 * has excluded, and fics marked "not interested", are never suggested.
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

  // Fics are compared by each tag's key, so the same fandom or pairing counts as shared whichever
  // site each fic is on. `tag` is the site's own wording, kept for showing why.
  const tagsFor = db.prepare('SELECT kind, tag, norm FROM work_tags WHERE work_id = ?');
  const featuresOf = (id: number, words: number | null): [string, string, string][] => {
    // (Only the kinds that say something about taste: categories and warnings are for filters.)
    const f = (tagsFor.all(id) as unknown as { kind: string; tag: string; norm: string }[])
      .filter((t) => Object.hasOwn(KIND_WEIGHT, t.kind))
      .map((t) => [t.kind, t.tag, t.norm || t.tag.toLowerCase()] as [string, string, string]);
    const bucket = lengthBucket(words);
    if (bucket) f.push(['length', bucket, bucket]);
    return f;
  };
  const key = (kind: string, norm: string) => `${kind}\n${norm}`;

  // The reader's taste: a score per tag, remembering the strongest fic behind it.
  const taste = new Map<string, { score: number; because: string; strength: number; explicit: boolean }>();
  for (const s of sources) {
    if (s.signal === 'exclude') continue;
    const explicit = s.signal === 'more' || s.signal === 'less';
    const weight = s.signal === 'more' ? 3 : s.signal === 'less' ? -3
      : s.rating != null ? s.rating - 3
      : ({ finished: 1, reading: 0.5, waiting: 0.5, to_read: 0.25, dropped: -1 } as Record<string, number>)[s.status ?? ''] ?? 0;
    if (!weight) continue;
    const only = explicit && s.aspects ? new Set((JSON.parse(s.aspects) as Aspect[]).map((a) => ASPECT_KINDS[a])) : null;
    for (const [kind, , norm] of featuresOf(s.id, s.words)) {
      if (only && only.size && !only.has(kind)) continue;
      const k = key(kind, norm);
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
  for (const r of db.prepare('SELECT kind, norm, COUNT(DISTINCT work_id) AS n FROM work_tags GROUP BY kind, norm').all() as unknown as { kind: string; norm: string; n: number }[]) df.set(key(r.kind, r.norm), r.n);
  const rarity = (k: string) => Math.log(1 + catalogue / (df.get(k) ?? 1));

  const excluded = new Set(getExclusions(db, userId).map(fold));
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
    if (features.some(([, tag, norm]) => excluded.has(fold(tag)) || excluded.has(norm))) continue;
    let score = 0;
    const hits: { kind: string; tag: string; part: number; because: string; explicit: boolean }[] = [];
    for (const [kind, tag, norm] of features) {
      const k = key(kind, norm);
      const t = taste.get(k);
      if (!t) continue;
      const part = t.score * (kind === 'length' ? 1 : rarity(k));
      score += part;
      if (part > 0 && kind !== 'length') hits.push({ kind, tag, part, because: t.because, explicit: t.explicit });
    }
    // A long tag list should not win just by being long.
    score /= Math.sqrt(Math.max(1, features.length));
    if (score <= 0 || !hits.length) continue;
    // One shared trope is not a reason to suggest a fic. It takes a shared fandom, pairing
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
