import type { ChapterRead, FandomListed, ListChoice, PageRead, SiteAdapter, WorkMeta, WorkRef } from '../types.ts';
import { absUrl, clean, parseCount, unixToIsoDate, prose } from '../util.ts';

const HOSTS = /(^|\.)fanfiction\.net$/;
const ORIGIN = 'https://www.fanfiction.net';

function parseUrl(url: string): { id: string; chapter: number } | null {
  let u: URL;
  try {
    u = new URL(url);
  } catch {
    return null;
  }
  if (!HOSTS.test(u.hostname)) return null;
  const m = /^\/s\/(\d+)(?:\/(\d+))?/.exec(u.pathname);
  return m ? { id: m[1]!, chapter: m[2] ? Number(m[2]) : 1 } : null;
}

function ref(id: string): WorkRef {
  return { site: 'ffn', siteWorkId: id, url: `${ORIGIN}/s/${id}/1/` };
}

/**
 * FanFiction.Net packs everything into one " - "-separated line:
 *   Rated: Fiction T - English - Romance/Drama - [A, B] C - Chapters: 12 - Words: 34,567
 *   - Reviews: 9 - Favs: 8 - Follows: 7 - Updated: 3/4/2024 - Published: 1/2/2023 - Status: Complete - id: 123
 * Language is always second; genres and characters are optional and unlabelled.
 */
interface InfoLine {
  rating?: string;
  language?: string;
  genres: string[];
  characters: string[];
  relationships: string[];
  chapters?: number;
  words?: number;
  /** The site gave a rounded count ("13k+"), as its phone pages do. */
  wordsRounded?: boolean;
  complete: boolean;
  /** Favs, Follows and Reviews, as {@link WorkMeta} keeps them. */
  likes?: number;
  follows?: number;
  comments?: number;
  /** The fandom, where the line names it first: a phone page listing more than one fandom's fics. */
  fandom?: string;
}

/** The counts of an info line, only those it gave. */
function countsOf(info: InfoLine): Pick<WorkMeta, 'likes' | 'follows' | 'comments'> {
  return {
    ...(info.likes !== undefined ? { likes: info.likes } : {}),
    ...(info.follows !== undefined ? { follows: info.follows } : {}),
    ...(info.comments !== undefined ? { comments: info.comments } : {}),
  };
}

// FFN's fixed genre list; a genre field is one or two of these joined by "/".
const GENRES = new Set([
  'Adventure', 'Angst', 'Crime', 'Drama', 'Family', 'Fantasy', 'Friendship', 'General', 'Horror', 'Humor',
  'Hurt/Comfort', 'Mystery', 'Parody', 'Poetry', 'Romance', 'Sci-Fi', 'Spiritual', 'Supernatural', 'Suspense',
  'Tragedy', 'Western',
]);

function splitGenres(field: string): string[] | null {
  if (GENRES.has(field)) return [field];
  // The phone pages join two genres with " & ".
  const both = field.split(' & ');
  if (both.length === 2 && both.every((g) => GENRES.has(g))) return both;
  // "Hurt/Comfort" contains the separator, so try every split point.
  const parts = field.split('/');
  for (let i = 1; i < parts.length; i++) {
    const a = parts.slice(0, i).join('/');
    const b = parts.slice(i).join('/');
    if (GENRES.has(a) && GENRES.has(b)) return [a, b];
  }
  return null;
}

/** "34,567" is exact; the phone pages round to "34k+". */
function parseWords(value: string | undefined): { words?: number; rounded: boolean } {
  const k = /^([\d,.]+)\s*([km])\+?$/i.exec(clean(value));
  if (k) {
    const n = Math.round(Number(k[1]!.replace(/,/g, '')) * (k[2]!.toLowerCase() === 'm' ? 1_000_000 : 1000));
    return Number.isFinite(n) ? { words: n, rounded: true } : { rounded: false };
  }
  return { words: parseCount(value), rounded: false };
}

const LABELLED = /^(Rated|Chapters|Words|Reviews|Favs|Follows|Updated|Published|Status|id):\s*(.*)$/i;
/** A rating as the phone pages' lists write it: the letters alone. */
const BARE_RATING = /^(K\+?|T|M|MA)$/;

function readFields(fields: string[]): InfoLine {
  const info: InfoLine = { genres: [], characters: [], relationships: [], complete: false };
  let unlabelled = 0;
  for (const f of fields) {
    const labelled = LABELLED.exec(f);
    if (labelled) {
      const key = labelled[1]!.toLowerCase();
      const value = labelled[2]!;
      if (key === 'rated') info.rating = clean(value.replace(/^Fiction\s+/, ''));
      else if (key === 'chapters') info.chapters = parseCount(value);
      else if (key === 'words') {
        const w = parseWords(value);
        info.words = w.words;
        if (w.rounded) info.wordsRounded = true;
      } else if (key === 'status') info.complete = /complete/i.test(value);
      else if (key === 'favs') info.likes = parseWords(value).words;
      else if (key === 'follows') info.follows = parseWords(value).words;
      else if (key === 'reviews') info.comments = parseWords(value).words;
      continue;
    }
    if (/^complete$/i.test(f)) {
      info.complete = true; // listings end with a bare "Complete"
      continue;
    }
    unlabelled++;
    if (unlabelled === 1) {
      info.language = f;
      continue;
    }
    const genres = info.genres.length === 0 && info.characters.length === 0 ? splitGenres(f) : null;
    if (genres) {
      info.genres = genres;
      continue;
    }
    // Characters: "[A, B] C, D" - bracketed groups are pairings.
    for (const m of f.matchAll(/\[([^\]]+)\]/g)) {
      const pair = m[1]!.split(',').map(clean).filter(Boolean);
      info.relationships.push(pair.join('/'));
      info.characters.push(...pair);
    }
    info.characters.push(...f.replace(/\[[^\]]+\]/g, '').split(',').map(clean).filter(Boolean));
  }
  // A story with no "Chapters:" field has exactly one chapter.
  info.chapters ??= 1;
  return info;
}

export function parseInfoLine(line: string): InfoLine {
  return readFields(clean(line).split(' - ').map(clean).filter(Boolean));
}

/**
 * The phone pages (m.fanfiction.net, where a phone is sent) separate the same fields with
 * commas, leave the rating unlabelled on listings and put characters last:
 *   Rated: T, English, Adventure & Family, [A, B] C, Words: 39k+, Favs: 1, Follows: 1
 *   T, English, Adventure & Family, chapters: 7, words: 39k+, favs: 1, follows: 1, A, B
 * A list of more than one fandom's fics (a search, Just In) names each fic's fandom first:
 *   Example Fandom, K+, English, Friendship & Drama, chapters: 4, words: 2k+, favs: 17, A, B
 */
export function parseMobileInfo(line: string): InfoLine {
  // Split on commas, but not inside a "[A, B]" pairing, and not inside a number ("favs: 1,234").
  const fields: string[] = [];
  let depth = 0;
  let cur = '';
  const text = clean(line);
  for (let i = 0; i < text.length; i++) {
    const ch = text[i]!;
    if (ch === '[') depth++;
    else if (ch === ']') depth = Math.max(0, depth - 1);
    if (ch === ',' && depth === 0 && !(/\d/.test(text[i - 1] ?? '') && /\d/.test(text[i + 1] ?? ''))) {
      fields.push(cur);
      cur = '';
    } else cur += ch;
  }
  fields.push(cur);
  const tidy = fields.map(clean).filter(Boolean);
  // Before the first field with a label: the fandom (on some lists), the rating, the language,
  // the genres. The rating is the last of them that reads as one and has the language after it:
  // a fandom can be named "K", a language cannot. (Characters, which can be named anything,
  // come after the labelled fields on these lists.)
  const firstLabelled = tidy.findIndex((f) => LABELLED.test(f));
  const head = firstLabelled < 0 ? tidy.length : firstLabelled;
  let rated = -1;
  for (let i = 0; i < head - 1; i++) if (BARE_RATING.test(tidy[i]!)) rated = i;
  if (rated < 0 && tidy[0] && BARE_RATING.test(tidy[0])) rated = 0;
  if (rated < 0) return readFields(tidy);
  // (A fandom's name can hold a comma, and was split at it with the rest.)
  const fandom = tidy.slice(0, rated).join(', ');
  const info = readFields([`Rated: ${tidy[rated]}`, ...tidy.slice(rated + 1)]);
  if (fandom) info.fandom = fandom;
  return info;
}

/** FFN marks dates as <span data-xutime="unix seconds">; the first is Updated when two are present. */
function dates(root: ParentNode): { updatedAt?: string; publishedAt?: string } {
  const stamps = [...root.querySelectorAll('span[data-xutime]')]
    .map((s) => Number(s.getAttribute('data-xutime')))
    .filter((n) => Number.isFinite(n) && n > 0)
    .map(unixToIsoDate)
    .filter((d): d is string => !!d);
  if (stamps.length === 0) return {};
  if (stamps.length === 1) return { publishedAt: stamps[0], updatedAt: stamps[0] };
  return { updatedAt: stamps[0], publishedAt: stamps[1] };
}

/** The phone pages label each date; the label is the text just before its span. */
function labelledDates(root: ParentNode): { updatedAt?: string; publishedAt?: string } {
  const out: { updatedAt?: string; publishedAt?: string } = {};
  for (const s of root.querySelectorAll('span[data-xutime]')) {
    const n = Number(s.getAttribute('data-xutime'));
    const day = Number.isFinite(n) && n > 0 ? unixToIsoDate(n) : undefined;
    if (!day) continue;
    const label = /(updated|published):\s*$/i.exec(s.previousSibling?.textContent ?? '')?.[1]?.toLowerCase();
    if (label === 'updated') out.updatedAt = day;
    else out.publishedAt ??= day; // a lone, unlabelled date is when it was published
  }
  out.updatedAt ??= out.publishedAt;
  return out;
}

/** The text sitting directly in an element, not inside its children. */
function looseText(el: Element, from?: Element | null): string {
  let on = !from;
  let out = '';
  for (const n of el.childNodes) {
    if (n === from) on = true;
    else if (on && n.nodeType === 3) out += ` ${n.textContent ?? ''}`;
  }
  return out;
}

const DONE_ICON = 'img[src*="script-attribute-c"]';
/** The mark a phone page's list puts on a crossover: its fandom is then two, joined by " & ". */
const CROSSOVER_ICON = 'img[src*="arrow-switch"]';

/** A listed fic's title: the link's own words, without the mark this project draws inside it. */
function titleOf(link: Element): string {
  let out = '';
  for (const n of link.childNodes) if (n.nodeType === 3 || (n.nodeType === 1 && !(n as Element).classList.contains('fichoard-mark'))) out += n.textContent ?? '';
  return clean(out);
}

/** "Harry Potter" / "X + Y Crossover" (story pages) -> the fandoms. */
const fandomsOf = (crumb: string | undefined): string[] => (crumb ? crumb.replace(/\s+Crossover$/i, '').split(' + ').map(clean).filter(Boolean) : []);

function buildFrom(id: string, title: string, author: { name: string; url?: string } | null, fandoms: string[], info: InfoLine, when: { updatedAt?: string; publishedAt?: string }): WorkMeta {
  const meta = build(id, title, author, fandoms, null, info);
  delete meta.updatedAt;
  delete meta.publishedAt;
  return { ...meta, ...when };
}

function build(id: string, title: string, author: { name: string; url?: string } | null, fandoms: string[], infoRoot: Element | null, parsed?: InfoLine): WorkMeta {
  const info = parsed ?? parseInfoLine(infoRoot?.textContent ?? '');
  return {
    ...ref(id),
    title,
    authors: author ? [author] : [],
    fandoms,
    relationships: info.relationships,
    characters: info.characters,
    tags: info.genres,
    warnings: [],
    categories: [],
    rating: info.rating,
    language: info.language,
    words: info.words,
    ...(info.wordsRounded ? { wordsRounded: true } : {}),
    chaptersPosted: info.chapters,
    chaptersPlanned: info.complete ? info.chapters : null,
    complete: info.complete,
    ...(infoRoot ? dates(infoRoot) : {}),
    series: [],
    ...countsOf(info),
  };
}

function author(a: Element | null | undefined, url: string): { name: string; url?: string } | null {
  return a ? { name: clean(a.textContent), url: absUrl(a.getAttribute('href'), ORIGIN) } : null;
}

/** A story on the phone site: everything sits loose in #content, above the text in #storycontent. */
function mobileWork(doc: Document, url: string, p: { id: string; chapter: number }): PageRead | null {
  const top = doc.querySelector('#content');
  const line = /Rated:[\s\S]*/.exec(top ? looseText(top) : '')?.[0];
  if (!top || !line || !doc.querySelector('#storycontent')) return null;
  const info = parseMobileInfo(line.replace(/,?\s*Published:[\s\S]*$/, ''));
  info.complete = !!top.querySelector(DONE_ICON);
  // "Ch 2 of 9" under the text, between the links to the chapters either side; a story with one
  // chapter has no such line (and its title, in a centred line of its own, may well say "Ch 1 of 50").
  for (const d of doc.querySelectorAll('div[align="center"]')) {
    const m = d.querySelector('a[href^="/s/"]') ? /Ch\s+[\d,]+\s+of\s+([\d,]+)/.exec(d.textContent ?? '') : null;
    const count = m ? parseCount(m[1]) : undefined;
    if (count && count >= p.chapter) info.chapters = count;
  }
  // "Books » Harry Potter", as links; a crossover is one "X + Y Crossover" link.
  const crumbs = [...top.children].filter((e) => e.tagName === 'A').map((e) => clean(e.textContent)).filter(Boolean);
  const title = clean(top.querySelector('b')?.textContent);
  if (!title) return null;
  const work = buildFrom(p.id, title, author(top.querySelector('a[href^="/u/"]'), url), fandomsOf(crumbs.length > 1 ? crumbs[crumbs.length - 1] : undefined), info, labelledDates(top));
  return { work, chapterIndex: p.chapter, entireWork: false };
}

/** The site's sections of fandoms (`/cartoon/`, a list of its fandoms), a fandom's own list of fics in one (`/cartoon/Owl-House/`). */
const SECTIONS = 'anime|book|cartoon|comic|game|misc|movie|play|tv';

/**
 * The fandom a fandom's own list on the full site is of, as it names it once at the top, after its
 * section's link and an arrow ("Cartoons > Owl House"): its fics name none. Empty on a page that
 * names none. (The same arrow drawn in a fic's way to its last chapter is inside that link.)
 */
function ownFandom(doc: Document): string {
  const arrow = SECTIONS.split('|')
    .map((section) => `a[href="/${section}/"] + span.xicon-section-arrow`)
    .join(', ');
  return clean(doc.querySelector(arrow)?.nextSibling?.textContent);
}

/** The choices of one of the form's lists, named one way on the full site and another on the phone site: all but "All". */
function choicesIn(doc: Document, full: string, phone: string): ListChoice[] {
  const out: ListChoice[] = [];
  for (const option of doc.querySelectorAll(`select[name="${full}"] option[value], select[name="${phone}"] option[value]`)) {
    const code = option.getAttribute('value')!;
    const name = clean(option.textContent);
    if (/^[1-9]\d{0,11}$/.test(code) && name) out.push({ name, code });
  }
  return out;
}

function mobileRows(doc: Document): { row: Element; link: Element }[] {
  const out: { row: Element; link: Element }[] = [];
  for (const row of doc.querySelectorAll('#content div.bs')) {
    const link = row.querySelector('a[href^="/s/"]');
    if (link && row.querySelector('div.gray')) out.push({ row, link });
  }
  return out;
}

export const ffn: SiteAdapter = {
  site: 'ffn',
  name: 'FanFiction.Net',

  ownsUrl(url) {
    try {
      return HOSTS.test(new URL(url).hostname);
    } catch {
      return false;
    }
  },

  workUrl(siteWorkId) {
    return /^\d{1,12}$/.test(siteWorkId) ? ref(siteWorkId).url : null;
  },

  readUrl(siteWorkId, chapter) {
    return this.workUrl(siteWorkId) ? `${ORIGIN}/s/${siteWorkId}/${Number.isFinite(chapter) ? Math.max(1, Math.floor(chapter)) : 1}/` : null;
  },

  matchUrl(url) {
    const p = parseUrl(url);
    return p ? ref(p.id) : null;
  },

  parseWorkPage(doc, url): PageRead | null {
    const p = parseUrl(url);
    const top = doc.querySelector('#profile_top');
    const infoRoot = top?.querySelector('span.xgray');
    if (p && !top) return mobileWork(doc, url, p);
    if (!p || !top || !infoRoot) return null;
    const a = top.querySelector('a[href^="/u/"]');
    // Breadcrumb: "Books > Harry Potter"; crossovers show one "X + Y Crossover" link.
    const crumbs = [...doc.querySelectorAll('#pre_story_links a')].map((x) => clean(x.textContent)).filter(Boolean);
    const title = clean(top.querySelector('b.xcontrast_txt')?.textContent);
    if (!title) return null;
    const work = build(p.id, title, a ? { name: clean(a.textContent), url: absUrl(a.getAttribute('href'), url) } : null, fandomsOf(crumbs[crumbs.length - 1]), infoRoot);
    work.summary = prose(top.querySelector(':scope > div.xcontrast_txt') ?? [...top.children].find((e) => e.tagName === 'DIV' && e.classList.contains('xcontrast_txt')));
    return { work, chapterIndex: p.chapter, entireWork: false };
  },

  listingAnchors(doc) {
    const out: { siteWorkId: string; anchor: Element }[] = [];
    for (const row of doc.querySelectorAll('div.z-list')) {
      const link = row.querySelector('a.stitle');
      const m = /\/s\/(\d+)/.exec(link?.getAttribute('href') ?? '');
      if (link && m) out.push({ siteWorkId: m[1]!, anchor: link });
    }
    for (const { link } of mobileRows(doc)) {
      const m = /\/s\/(\d+)/.exec(link.getAttribute('href') ?? '');
      if (m) out.push({ siteWorkId: m[1]!, anchor: link });
    }
    return out;
  },

  chapterEnd(doc) {
    const text = doc.querySelector('#storytext') ?? doc.querySelector('#storycontent');
    return text ? { element: text, edge: 'bottom' } : null;
  },

  readChapters(doc, url): ChapterRead | null {
    const read = this.parseWorkPage(doc, url);
    const text = doc.querySelector('#storytext') ?? doc.querySelector('#storycontent');
    if (!read || !text) return null;
    const id = read.work.siteWorkId;
    const here = read.chapterIndex ?? 1;
    const last = read.work.chaptersPosted ?? 1;
    // The wide site names the chapter in its chapter picker ("3. The Name"); the phone site, in a loose line.
    const picked = clean(doc.querySelector('#chap_select option[selected]')?.textContent).replace(/^\d+\.\s*/, '');
    // (Only there: loose text in the story itself is the story.)
    const top = doc.querySelector('#content');
    const loose = top ? /Chapter\s+\d+:\s*(.{1,200})$/.exec(clean(looseText(top)))?.[1] : undefined;
    const name = picked || clean(loose);
    const title = last > 1 ? `Chapter ${here}${name && name !== `Chapter ${here}` ? `: ${name}` : ''}` : undefined;
    return {
      parts: [{ title, before: [], text, after: [] }],
      // The site puts advertisements between the paragraphs of a chapter; it lets writers embed nothing.
      skip: 'iframe, ins, .adsbygoogle, [id*="google_ads"], [id^="div-gpt-ad"]',
      prev: here > 1 ? (this.readUrl(id, here - 1) ?? undefined) : undefined,
      next: here < last ? (this.readUrl(id, here + 1) ?? undefined) : undefined,
    };
  },

  parseFandomIndex(doc, url) {
    // A section's page (`/cartoon/`, `/book/`, ...): every fandom in it, a link to its own list.
    const section = new RegExp(`^/(${SECTIONS})/$`).exec(new URL(url).pathname)?.[1];
    if (!section) return [];
    const out: FandomListed[] = [];
    for (const a of doc.querySelectorAll(`#list_output a[href^="/${section}/"]`)) {
      const to = absUrl(a.getAttribute('href'), url);
      // (Only the fandom's list itself: not one of its pages sorted or filtered.)
      if (!to || new URL(to).search || !new RegExp(`^/${section}/[^/]+/$`).test(new URL(to).pathname)) continue;
      // A long name is cut short in the link's text; the whole of it is its title. (Where the site
      // puts a backslash before a quote in it, "Hero\'s Party", the backslash is taken out.)
      const name = (clean(a.getAttribute('title')) || clean(a.textContent)).replace(/\\(?=['"])/g, '');
      if (name && !name.endsWith('...')) out.push({ name, url: `https://www.fanfiction.net${new URL(to).pathname}` });
    }
    return out;
  },

  listChoices(doc) {
    // A fandom's page has a form to narrow its list by (shown on a press), with the languages its
    // fics are in and its characters, each with the code its address takes (`lan=1`, `c1=176858`).
    // Its genres, ratings, lengths and states are the same for every fandom.
    const characters = choicesIn(doc, 'characterid1', 'c1');
    const languages = choicesIn(doc, 'languageid', 'lan');
    return characters.length || languages.length ? { languages, characters } : null;
  },

  nextPage(doc, url) {
    // The site's own pager: "Next »", an address on this site (a search's is written from where it is:
    // "?ready=1&keywords=…&ppage=2"). On the last page there is none. Not one inside a fic's entry:
    // a summary is the writer's.
    const next = [...doc.querySelectorAll('a[href]')].find((a) => /^Next\s*»$/.test(clean(a.textContent)) && !a.closest('.z-list'));
    const to = absUrl(next?.getAttribute('href'), url);
    if (!to) return null;
    try {
      return HOSTS.test(new URL(to).hostname) && to.startsWith('https://') ? to : null;
    } catch {
      return null;
    }
  },

  parseListing(doc, url): WorkMeta[] {
    const out: WorkMeta[] = [];
    // A fandom's own list names its fandom once, not on each fic.
    const own = ownFandom(doc);
    for (const row of doc.querySelectorAll('div.z-list')) {
      const link = row.querySelector('a.stitle');
      const p = parseUrl(absUrl(link?.getAttribute('href'), url) ?? '');
      const infoRoot = row.querySelector('div.z-padtop2');
      if (!link || !p || !infoRoot) continue;
      const a = row.querySelector('a[href^="/u/"]');
      // Listing info lines start with the fandom on favourites / community pages
      // ("Harry Potter - Rated: T - ..."); on a fandom's own page they start at "Rated:", and the
      // page names its fandom once.
      const text = clean(infoRoot.textContent);
      const lead = /^(.*?) - Rated:/.exec(text);
      // "Crossover - X & Y" names two; without that word the whole lead is one name ("Rizzoli & Isles").
      const crossover = lead ? /^Crossover - (.*)$/.exec(lead[1]!) : null;
      // (The text is clean already: no part of it is empty.)
      const fandoms = crossover ? crossover[1]!.split(' & ').map(clean) : lead && clean(lead[1]) ? [clean(lead[1])] : own ? [own] : [];
      const title = titleOf(link);
      if (!title) continue;
      const work = build(p.id, title, a ? { name: clean(a.textContent), url: absUrl(a.getAttribute('href'), url) } : null, fandoms, infoRoot);
      if (lead) {
        // Re-parse without the fandom prefix so it is not mistaken for the language.
        const info = parseInfoLine(text.slice(lead[1]!.length + 3));
        Object.assign(work, {
          rating: info.rating, language: info.language, tags: info.genres, characters: info.characters,
          relationships: info.relationships, words: info.words, chaptersPosted: info.chapters,
          chaptersPlanned: info.complete ? info.chapters : null, complete: info.complete,
          ...countsOf(info),
        });
      }
      // The summary is the loose text of the row's indented box; the info line sits inside it too.
      work.summary = prose(row.querySelector('div.z-indent'), { skip: 'div.z-padtop2' });
      out.push(work);
    }
    // The phone site. A fandom's own page names it in the heading: "Cartoons » Owl House".
    const top = doc.querySelector('#content');
    const heading = top ? clean(/»([^»]*)$/.exec(looseText(top))?.[1]) : '';
    for (const { row, link } of mobileRows(doc)) {
      const p = parseUrl(absUrl(link.getAttribute('href'), url) ?? '');
      const gray = row.querySelector('div.gray')!;
      if (!p) continue;
      const by = row.querySelector('a[href^="/u/"]');
      const info = parseMobileInfo(looseText(gray));
      info.complete = !!row.querySelector(DONE_ICON);
      const title = titleOf(link);
      if (!title) continue;
      // A list of one fandom's fics names it once, at the top; any other names it on each fic.
      const named = info.fandom;
      const fandoms = !named ? fandomsOf(heading) : row.querySelector(CROSSOVER_ICON) ? named.split(' & ').map(clean).filter(Boolean) : [named];
      const work = buildFrom(p.id, title, author(by, url), fandoms, info, labelledDates(gray));
      const summary = clean(looseText(row, by));
      if (summary) work.summary = summary;
      out.push(work);
    }
    return out;
  },
};
