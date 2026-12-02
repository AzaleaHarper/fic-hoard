import type { PageRead, SiteAdapter, WorkMeta, WorkRef } from '../types.ts';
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
  complete: boolean;
}

// FFN's fixed genre list; a genre field is one or two of these joined by "/".
const GENRES = new Set([
  'Adventure', 'Angst', 'Crime', 'Drama', 'Family', 'Fantasy', 'Friendship', 'General', 'Horror', 'Humor',
  'Hurt/Comfort', 'Mystery', 'Parody', 'Poetry', 'Romance', 'Sci-Fi', 'Spiritual', 'Supernatural', 'Suspense',
  'Tragedy', 'Western',
]);

function splitGenres(field: string): string[] | null {
  if (GENRES.has(field)) return [field];
  // "Hurt/Comfort" contains the separator, so try every split point.
  const parts = field.split('/');
  for (let i = 1; i < parts.length; i++) {
    const a = parts.slice(0, i).join('/');
    const b = parts.slice(i).join('/');
    if (GENRES.has(a) && GENRES.has(b)) return [a, b];
  }
  return null;
}

export function parseInfoLine(line: string): InfoLine {
  const fields = clean(line).split(' - ').map(clean).filter(Boolean);
  const info: InfoLine = { genres: [], characters: [], relationships: [], complete: false };
  let unlabelled = 0;
  for (const f of fields) {
    const labelled = /^(Rated|Chapters|Words|Reviews|Favs|Follows|Updated|Published|Status|id):\s*(.*)$/.exec(f);
    if (labelled) {
      const [, key, value] = labelled;
      if (key === 'Rated') info.rating = clean(value!.replace(/^Fiction\s+/, ''));
      else if (key === 'Chapters') info.chapters = parseCount(value);
      else if (key === 'Words') info.words = parseCount(value);
      else if (key === 'Status') info.complete = /complete/i.test(value!);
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

/** FFN marks dates as <span data-xutime="unix seconds">; the first is Updated when two are present. */
function dates(root: ParentNode): { updatedAt?: string; publishedAt?: string } {
  const stamps = [...root.querySelectorAll('span[data-xutime]')]
    .map((s) => Number(s.getAttribute('data-xutime')))
    .filter((n) => Number.isFinite(n) && n > 0)
    .map(unixToIsoDate);
  if (stamps.length === 0) return {};
  if (stamps.length === 1) return { publishedAt: stamps[0], updatedAt: stamps[0] };
  return { updatedAt: stamps[0], publishedAt: stamps[1] };
}

function build(id: string, title: string, author: { name: string; url?: string } | null, fandoms: string[], infoRoot: Element): WorkMeta {
  const info = parseInfoLine(infoRoot.textContent ?? '');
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
    chaptersPosted: info.chapters,
    chaptersPlanned: info.complete ? info.chapters : null,
    complete: info.complete,
    ...dates(infoRoot),
    series: [],
  };
}

export const ffn: SiteAdapter = {
  site: 'ffn',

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
    return this.workUrl(siteWorkId) ? `${ORIGIN}/s/${siteWorkId}/${Math.max(1, Math.floor(chapter))}/` : null;
  },

  matchUrl(url) {
    const p = parseUrl(url);
    return p ? ref(p.id) : null;
  },

  parseWorkPage(doc, url): PageRead | null {
    const p = parseUrl(url);
    const top = doc.querySelector('#profile_top');
    const infoRoot = top?.querySelector('span.xgray');
    if (!p || !top || !infoRoot) return null;
    const a = top.querySelector('a[href^="/u/"]');
    // Breadcrumb: "Books > Harry Potter"; crossovers show one "X + Y Crossover" link.
    const crumbs = [...doc.querySelectorAll('#pre_story_links a')].map((x) => clean(x.textContent)).filter(Boolean);
    const last = crumbs[crumbs.length - 1];
    const fandoms = last ? last.replace(/\s+Crossover$/i, '').split(' + ').map(clean).filter(Boolean) : [];
    const work = build(p.id, clean(top.querySelector('b.xcontrast_txt')?.textContent), a ? { name: clean(a.textContent), url: absUrl(a.getAttribute('href'), url) } : null, fandoms, infoRoot);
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
    return out;
  },

  chapterEnd(doc) {
    const text = doc.querySelector('#storytext');
    return text ? { element: text, edge: 'bottom' } : null;
  },

  parseListing(doc, url): WorkMeta[] {
    const out: WorkMeta[] = [];
    for (const row of doc.querySelectorAll('div.z-list')) {
      const link = row.querySelector('a.stitle');
      const p = parseUrl(absUrl(link?.getAttribute('href'), url) ?? '');
      const infoRoot = row.querySelector('div.z-padtop2');
      if (!link || !p || !infoRoot) continue;
      const a = row.querySelector('a[href^="/u/"]');
      // Listing info lines start with the fandom on favourites / community pages
      // ("Harry Potter - Rated: T - ..."); on a fandom's own page they start at "Rated:".
      const text = clean(infoRoot.textContent);
      const lead = /^(.*?) - Rated:/.exec(text);
      const fandoms = lead ? lead[1]!.replace(/^Crossover - /, '').split(' & ').map(clean).filter(Boolean) : [];
      const work = build(p.id, clean(link.textContent), a ? { name: clean(a.textContent), url: absUrl(a.getAttribute('href'), url) } : null, fandoms, infoRoot);
      if (lead) {
        // Re-parse without the fandom prefix so it is not mistaken for the language.
        const info = parseInfoLine(text.slice(lead[1]!.length + 3));
        Object.assign(work, {
          rating: info.rating, language: info.language, tags: info.genres, characters: info.characters,
          relationships: info.relationships, words: info.words, chaptersPosted: info.chapters,
          chaptersPlanned: info.complete ? info.chapters : null, complete: info.complete,
        });
      }
      // The summary is the loose text of the row's indented box; the info line sits inside it too.
      work.summary = prose(row.querySelector('div.z-indent'), { skip: 'div.z-padtop2' });
      out.push(work);
    }
    return out;
  },
};
