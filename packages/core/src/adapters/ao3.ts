import type { Author, ChapterNote, ChapterPart, ChapterRead, PageRead, SeriesRef, SiteAdapter, WorkMeta, WorkRef } from '../types.ts';
import { absUrl, clean, own, ownAll, parseChapters, parseCount, texts, toIsoDate, prose } from '../util.ts';

const HOSTS = /(^|\.)(archiveofourown\.org|archiveofourown\.gay|ao3\.org)$/;
const ORIGIN = 'https://archiveofourown.org';

/** Kudos, bookmarks, comments and hits from a work's stats box, only those it shows. */
function countsIn(stats: Element | null | undefined): Pick<WorkMeta, 'likes' | 'follows' | 'comments' | 'hits'> {
  const out: Pick<WorkMeta, 'likes' | 'follows' | 'comments' | 'hits'> = {};
  for (const [key, cls] of [['likes', 'kudos'], ['follows', 'bookmarks'], ['comments', 'comments'], ['hits', 'hits']] as const) {
    const n = parseCount(stats?.querySelector(`dd.${cls}`)?.textContent);
    if (n !== undefined) out[key] = n;
  }
  return out;
}

function workIdFromPath(path: string): string | null {
  // /works/123, /works/123/chapters/456, /collections/x/works/123, /chapters/456 has no work id.
  const m = /\/works\/(\d+)/.exec(path);
  return m ? m[1]! : null;
}

function ref(id: string): WorkRef {
  return { site: 'ao3', siteWorkId: id, url: `${ORIGIN}/works/${id}` };
}

function authorsFrom(root: ParentNode, base: string): Author[] {
  const out: Author[] = [];
  for (const a of ownAll(root, 'a[rel="author"]')) {
    const name = clean(a.textContent);
    if (name && !out.some((x) => x.name === name)) out.push({ name, url: absUrl(a.getAttribute('href'), base) });
  }
  // Anonymous and orphaned works have no author link.
  return out;
}

function isComplete(posted: number | undefined, planned: number | null | undefined): boolean {
  return planned != null && posted != null && posted >= planned;
}

export const ao3: SiteAdapter = {
  site: 'ao3',
  name: 'Archive of Our Own',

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
    const url = this.workUrl(siteWorkId);
    // AO3 chapter addresses use ids that cannot be worked out from the number. The chapter index
    // lists them in order: the wanted chapter is named after the "#", and `forward` picks it out.
    return url && Number.isInteger(chapter) && chapter > 1 && chapter < 100_000 ? `${url}/navigate#chapter-${chapter}` : url;
  },

  nextPage(doc) {
    // The site's own pager: <ol class="pagination"> ... <li class="next"><a href>. On the last page that is a <span>.
    // (Only a pager the site drew: a summary can hold anything, see `own`.)
    const next = [...doc.querySelectorAll('ol.pagination li.next > a[href]')].find((a) => !a.closest('.userstuff'));
    const to = absUrl(next?.getAttribute('href'), `${ORIGIN}/`);
    return to && to.startsWith(`${ORIGIN}/`) ? to : null;
  },

  listEnd(doc) {
    // The site's own pager (see nextPage) with its "Next" a <span>: nothing to follow.
    const next = [...doc.querySelectorAll('ol.pagination li.next')].find((li) => !li.closest('.userstuff'));
    return !!next && !next.querySelector('a[href]');
  },

  readersList(url) {
    // /users/<name>/readings (History, and Marked for Later: ?show=to-read) and /users/<name>/bookmarks,
    // the latter also under one of the reader's names (/users/<name>/pseuds/<pseud>/bookmarks).
    let u: URL;
    try {
      u = new URL(url);
    } catch {
      return false;
    }
    return u.origin === ORIGIN && u.username === '' && u.password === '' && /^\/users\/[^/]+\/(readings|bookmarks|pseuds\/[^/]+\/bookmarks)\/?$/.test(u.pathname);
  },

  forward(doc, url) {
    let u: URL;
    try {
      u = new URL(url);
    } catch {
      return null;
    }
    const id = /^\/works\/(\d+)\/navigate\/?$/.exec(u.pathname)?.[1];
    const n = Number(/^#chapter-(\d{1,5})$/.exec(u.hash)?.[1]);
    if (!id || !HOSTS.test(u.hostname) || !(n >= 1)) return null;
    const to = absUrl(doc.querySelectorAll('ol.chapter.index li > a[href]')[n - 1]?.getAttribute('href'), `${ORIGIN}/`);
    // Only ever to a chapter of the same fic, on the site itself.
    return to && new RegExp(`^${ORIGIN}/works/${id}/chapters/\\d+$`).test(to) ? to : null;
  },

  matchUrl(url) {
    let u: URL;
    try {
      u = new URL(url);
    } catch {
      return null;
    }
    if (!HOSTS.test(u.hostname)) return null;
    const id = workIdFromPath(u.pathname);
    return id ? ref(id) : null;
  },

  parseWorkPage(doc, url): PageRead | null {
    const meta = own(doc, 'dl.work.meta');
    if (!meta) return null; // adult-content gate, error page, restricted work while signed out

    // On /chapters/456 URLs the work id is only in the page (kudos form / share link).
    const id =
      workIdFromPath(new URL(url).pathname) ??
      workIdFromPath(own(doc, 'li.share a, a[href*="/works/"][href$="/navigate"]')?.getAttribute('href') ?? '') ??
      workIdFromPath(doc.querySelector('form#new_kudo, form#kudo-form')?.getAttribute('action') ?? '') ??
      doc.querySelector('#kudo_commentable_id')?.getAttribute('value') ??
      null;
    if (!id) return null;

    const stats = meta.querySelector('dl.stats') ?? meta;
    const { posted, planned } = parseChapters(stats.querySelector('dd.chapters')?.textContent);

    const series: SeriesRef[] = [];
    for (const s of meta.querySelectorAll('dd.series span.position')) {
      const a = s.querySelector('a');
      const pos = /Part\s+([\d,]+)/i.exec(clean(s.textContent));
      if (a) series.push({ name: clean(a.textContent), url: absUrl(a.getAttribute('href'), url), position: pos ? parseCount(pos[1]) : undefined });
    }

    const preface = doc.querySelector('#workskin .preface') ?? doc;
    const title = clean(own(preface, 'h2.title')?.textContent);
    if (!title) return null; // not a page as this site draws a fic: better nothing than a fic with no name
    const work: WorkMeta = {
      ...ref(id),
      title,
      authors: authorsFrom(own(preface, 'h3.byline') ?? preface, url),
      fandoms: texts(meta, 'dd.fandom a.tag'),
      relationships: texts(meta, 'dd.relationship a.tag'),
      characters: texts(meta, 'dd.character a.tag'),
      tags: texts(meta, 'dd.freeform a.tag'),
      warnings: texts(meta, 'dd.warning a.tag'),
      categories: texts(meta, 'dd.category a.tag'),
      rating: texts(meta, 'dd.rating a.tag')[0],
      language: clean(meta.querySelector('dd.language')?.textContent) || undefined,
      // The work's own summary; each chapter can have one too, inside #chapters.
      summary: prose(doc.querySelector('#workskin > .preface .summary blockquote.userstuff')),
      words: parseCount(stats.querySelector('dd.words')?.textContent),
      chaptersPosted: posted,
      chaptersPlanned: planned,
      complete: isComplete(posted, planned),
      publishedAt: toIsoDate(stats.querySelector('dd.published')?.textContent),
      // dd.status is "Updated" or "Completed"; single-chapter works have only "Published".
      updatedAt: toIsoDate(stats.querySelector('dd.status')?.textContent) ?? toIsoDate(stats.querySelector('dd.published')?.textContent),
      series,
      ...countsIn(stats),
    };

    // Chapter position: each chapter is div.chapter#chapter-N inside #chapters.
    const chapters = [...doc.querySelectorAll('#chapters > div.chapter[id^="chapter-"]')];
    let chapterIndex: number | undefined;
    let entireWork = false;
    if (chapters.length > 1) {
      entireWork = true;
    } else if (chapters.length === 1) {
      chapterIndex = parseCount(chapters[0]!.id);
    } else if (posted === 1) {
      chapterIndex = 1; // single-chapter works have no div.chapter wrapper
    }
    return { work, chapterIndex, entireWork };
  },

  listingAnchors(doc) {
    const out: { siteWorkId: string; anchor: Element }[] = [];
    for (const li of ownAll(doc, 'li.blurb')) {
      const heading = own(li, '.header h4.heading');
      const id = workIdFromPath(heading?.querySelector('a[href*="/works/"]')?.getAttribute('href') ?? '');
      if (heading && id) out.push({ siteWorkId: id, anchor: heading });
    }
    return out;
  },

  chapterEnd(doc) {
    // The kudos / comments block follows the last chapter shown.
    // (A site skin can hide that block: something not drawn has no place on the page to reach.)
    const after = doc.querySelector('#feedback');
    if (after && (typeof after.getClientRects !== 'function' || after.getClientRects().length)) return { element: after, edge: 'top' };
    const text = doc.querySelector('#chapters');
    return text ? { element: text, edge: 'bottom' } : null;
  },

  readChapters(doc, url): ChapterRead | null {
    const root = doc.querySelector('#chapters');
    if (!root || !doc.querySelector('dl.work.meta')) return null;
    const note = (label: ChapterNote['label'], box: Element | null | undefined): ChapterNote[] => {
      const content = box?.querySelector('blockquote.userstuff');
      return content && clean(content.textContent) ? [{ label, content }] : [];
    };
    const parts: ChapterPart[] = [];
    const chapters = [...root.children].filter((c) => c.tagName === 'DIV' && c.classList.contains('chapter'));
    for (const c of chapters) {
      const text = [...c.children].find((e) => e.classList.contains('userstuff'));
      if (!text) continue;
      parts.push({
        title: clean(own(c, 'h3.title')?.textContent) || undefined,
        before: [...note('Summary', own(c, '#summary')), ...note('Notes', own(c, '#notes'))],
        text,
        after: note('Notes', own(c, 'div.end.notes')),
      });
    }
    if (parts.length === 0) {
      // A work with one chapter has no div.chapter around its text.
      const text = [...root.children].find((e) => e.classList.contains('userstuff'));
      if (!text) return null;
      parts.push({ before: [], text, after: [] });
    }
    // The work's own notes sit outside the chapters, above the first and below the last one shown.
    const preface = [...(doc.querySelector('#workskin')?.children ?? [])].find((e) => e.classList.contains('preface') && !e.classList.contains('afterword'));
    parts[0]!.before.unshift(...note('Notes', preface && own(preface, 'div.notes')));
    parts[parts.length - 1]!.after.push(...note('Notes', own(doc, '#work_endnotes')));
    // The site's own links to the chapters either side, and only to chapters of this fic: a writer
    // can put a list item of the same class in the text, pointing anywhere.
    const id = this.parseWorkPage(doc, url)?.work.siteWorkId;
    const go = (which: string): string | undefined => {
      const to = absUrl(own(doc, `li.chapter.${which} a`)?.getAttribute('href'), url);
      return to && id && this.matchUrl(to)?.siteWorkId === id ? to : undefined;
    };
    return { parts, skip: '.landmark', prev: go('previous'), next: go('next') };
  },

  parseListing(doc, url): WorkMeta[] {
    const out: WorkMeta[] = [];
    // Works appear as li.work.blurb (searches, tags) and li.bookmark.blurb / li.reading.blurb.
    // A summary can hold a list item dressed as another fic's entry, with numbers of its own:
    // only what the site itself drew counts (see `own`).
    for (const li of ownAll(doc, 'li.blurb')) {
      const link = own(li, '.header h4.heading a[href*="/works/"]');
      const id = workIdFromPath(link?.getAttribute('href') ?? '');
      if (!link || !id || !clean(link.textContent)) continue; // series and external-work bookmarks
      const stats = own(li, 'dl.stats');
      const { posted, planned } = parseChapters(stats?.querySelector('dd.chapters')?.textContent);
      out.push({
        ...ref(id),
        title: clean(link.textContent),
        authors: authorsFrom(own(li, '.header h4.heading') ?? li, url),
        fandoms: texts(li, '.header h5.fandoms a.tag'),
        relationships: texts(li, 'ul.tags li.relationships a.tag'),
        characters: texts(li, 'ul.tags li.characters a.tag'),
        tags: texts(li, 'ul.tags li.freeforms a.tag'),
        warnings: texts(li, 'ul.tags li.warnings a.tag'),
        categories: (own(li, 'ul.required-tags span.category')?.getAttribute('title') ?? '')
          .split(',')
          .map(clean)
          .filter(Boolean),
        rating: clean(own(li, 'ul.required-tags span.rating')?.getAttribute('title')) || undefined,
        language: clean(stats?.querySelector('dd.language')?.textContent) || undefined,
        summary: prose(own(li, 'blockquote.userstuff.summary')),
        words: parseCount(stats?.querySelector('dd.words')?.textContent),
        chaptersPosted: posted,
        chaptersPlanned: planned,
        complete: isComplete(posted, planned),
        updatedAt: toIsoDate(own(li, '.header p.datetime')?.textContent),
        // (The fic's own list of series first, then what is in it: on a series' page the fics are
        // themselves in a list called "series", and every tag of theirs is a list item in that.)
        series: ownAll(li, 'ul.series').flatMap((ul) => ownAll(ul, 'li')).flatMap((s) => {
          const a = s.querySelector('a');
          return a ? [{ name: clean(a.textContent), url: absUrl(a.getAttribute('href'), url), position: parseCount(s.querySelector('strong')?.textContent) }] : [];
        }),
        ...countsIn(stats),
      });
    }
    return out;
  },
};
