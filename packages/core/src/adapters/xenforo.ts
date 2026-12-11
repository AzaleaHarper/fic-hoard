import type { Author, ChapterRead, PageRead, SiteAdapter, SiteId, WorkMeta, WorkRef } from '../types.ts';
import { absUrl, clean, own, ownAll, parseCount, unixToIsoDate } from '../util.ts';

/**
 * Story forums run on XenForo 2 (SpaceBattles, Sufficient Velocity, ...). A fic there is a thread;
 * its chapters are the posts its writer has "threadmarked". The forum's reader mode shows the
 * threadmarks alone, ten to a page and in order, so chapter N is on reader page ceil(N / 10). One
 * reader page is read one chapter at a time: the chapter is named after the "#"
 * (`/threads/123/reader/page-2#chapter-14`), so going to the next one on the same page loads
 * nothing.
 */
export interface Forum {
  site: SiteId;
  /** The forum's own name. */
  name: string;
  /** `https://forums.example.com`, no trailing slash. */
  origin: string;
  /** Every host name the forum answers on. */
  hosts: RegExp;
}

/** Threadmarks on one reader page. */
const PER_PAGE = 10;

/** The thread id in a thread's address: /threads/some-title.123/..., or /threads/123/. */
function threadId(path: string): string | null {
  return /^\/threads\/(?:[^/]*\.)?(\d{1,12})(?:\/|$)/.exec(path)?.[1] ?? null;
}

/** Where a page is in the main threadmarks' reader: its page number, or null for any other page. */
function readerPage(path: string): number | null {
  const m = /^\/threads\/[^/]+\/reader\/?(?:page-(\d{1,6})\/?)?$/.exec(path);
  return m ? Number(m[1] ?? 1) : null;
}

/** The chapter named after the "#": `#chapter-14` -> 14. */
function namedChapter(hash: string): number | null {
  const n = Number(/^#chapter-(\d{1,6})$/.exec(hash)?.[1]);
  return n >= 1 ? n : null;
}

/** A tag's kind, as the forum labels it (an icon whose title says "Setting", "Genre", "Character"). */
function tagKind(a: Element): string {
  const said = a.querySelector('title')?.textContent ?? a.querySelector('[title]')?.getAttribute('title') ?? '';
  return clean(said).toLowerCase();
}

/** A tag's own words, without the words of its icon. */
function tagName(a: Element): string {
  const copy = a.cloneNode(true) as Element;
  for (const icon of copy.querySelectorAll('title, svg, i')) icon.remove();
  return clean(copy.textContent);
}

/** The thread's details in the box above it ("Status", "Threadmarks", "Created"...): label -> value. */
function pairs(doc: Document): Map<string, Element> {
  const out = new Map<string, Element>();
  for (const dl of ownAll(doc, 'dl')) {
    if (dl.closest('.bbWrapper, .structItem')) continue;
    const dt = dl.querySelector('dt');
    const dd = dl.querySelector('dd');
    const label = clean(dt?.textContent).replace(/:$/, '').toLowerCase();
    if (dt && dd && label && !out.has(label)) out.set(label, dd);
  }
  return out;
}

/** A forum's count as it writes it: "1,063" exactly; "130k", "9.1k", "1.2m" rounded. */
export function forumCount(s: string | null | undefined): { n?: number; rounded: boolean } {
  const t = clean(s).toLowerCase().replace(/,/g, '');
  const m = /^(\d+(?:\.\d+)?)\s*([km]?)$/.exec(t);
  if (!m) return { rounded: false };
  const n = Number(m[1]) * (m[2] === 'k' ? 1_000 : m[2] === 'm' ? 1_000_000 : 1);
  return Number.isFinite(n) ? { n: Math.round(n), rounded: m[2] !== '' } : { rounded: false };
}

/** A list row's own label -> value pairs ("Words 130k", "Threadmarks 14"): the first of each. */
function rowPairs(row: Element): Map<string, string> {
  const out = new Map<string, string>();
  for (const dl of row.querySelectorAll('dl')) {
    const label = clean(dl.querySelector('dt')?.textContent).toLowerCase();
    if (label && !out.has(label)) out.set(label, clean(dl.querySelector('dd')?.textContent));
  }
  return out;
}

/**
 * A moment as the forums write it: in unix seconds, as `data-timestamp` (SpaceBattles) or as
 * `data-time` (Sufficient Velocity). Asked for by the first alone, every day on Sufficient
 * Velocity was missed.
 */
const MOMENT = 'time[data-timestamp], time[data-time]';

/** A moment under `scope`. (Not `:is()`: the web view of an Android 8 never updated has none.) */
function momentsIn(scope: string): string {
  return MOMENT.split(', ').map((m) => `${scope} ${m}`).join(', ');
}

/** The latest of the moments (unix seconds) found under `root`. */
function latest(root: ParentNode | null | undefined, selector = MOMENT): string | undefined {
  if (!root) return undefined;
  return newest([...root.querySelectorAll(selector)]);
}

/** The latest of these moments, as a day. */
function newest(times: Element[]): string | undefined {
  const at = times.map((t) => Number(t.getAttribute('data-timestamp') ?? t.getAttribute('data-time'))).filter((n) => n > 0);
  return at.length ? unixToIsoDate(Math.max(...at)) : undefined;
}

/**
 * The newest day a list row tells of a story itself: when it began, and its threadmarks (a story
 * library's row lists its latest ones, each a little row of its own, with its day). Not the
 * latest reply: readers' comments are no update to the story.
 */
function rowUpdated(row: Element): string | undefined {
  return newest(
    [...row.querySelectorAll(MOMENT)].filter((t) => {
      if (t.classList.contains('structItem-latestDate') || t.closest('.structItem-latest-reply')) return false;
      // The row's own "latest" cell is its latest reply; a threadmark's, within it, is that threadmark's day.
      const cell = t.closest('.structItem-cell--latest');
      return !cell || cell.closest('.structItem') !== row;
    }),
  );
}

export function xenforo(forum: Forum): SiteAdapter {
  const { site, name, origin, hosts } = forum;
  const ref = (id: string): WorkRef => ({ site, siteWorkId: id, url: `${origin}/threads/${id}/` });
  const onForum = (url: string): URL | null => {
    try {
      const u = new URL(url);
      return hosts.test(u.hostname) ? u : null;
    } catch {
      return null;
    }
  };
  /** The reader's address for chapter `n` of thread `id`. */
  const chapterUrl = (id: string, n: number): string => {
    const page = Math.ceil(n / PER_PAGE);
    return `${origin}/threads/${id}/reader/${page > 1 ? `page-${page}` : ''}#chapter-${n}`;
  };
  /** The thread this page is of: from its address, or from what the page says its address is. */
  const idOf = (doc: Document, u: URL): string | null =>
    threadId(u.pathname) ??
    threadId(onForum(doc.querySelector('link[rel="canonical"]')?.getAttribute('href') ?? '')?.pathname ?? '') ??
    threadId(onForum(doc.querySelector('meta[property="og:url"]')?.getAttribute('content') ?? '')?.pathname ?? '');

  /** The threadmarked posts on a reader page, in order. */
  const marked = (doc: Document): Element[] => ownAll(doc, 'article.message--post.hasThreadmark').filter((a) => a.querySelector('.message-body .bbWrapper'));

  /** On a main reader page: which chapter is meant, and where it sits on the page. */
  const placed = (doc: Document, u: URL): { page: number; n: number; at: number; posts: Element[] } | null => {
    const page = readerPage(u.pathname);
    const posts = marked(doc);
    if (page == null || posts.length === 0) return null;
    const first = (page - 1) * PER_PAGE + 1;
    const named = namedChapter(u.hash);
    const n = named != null && named >= first && named < first + posts.length ? named : first;
    return { page, n, at: n - first, posts };
  };

  const authorsOf = (doc: Document): Author[] => {
    // The thread's starter, as the header names them; failing that, whoever wrote the first post.
    const a = own(doc, '.p-description a.username');
    if (a) return [{ name: clean(a.textContent), url: absUrl(a.getAttribute('href'), `${origin}/`) }];
    const first = own(doc, 'article.message--post')?.getAttribute('data-author');
    return first ? [{ name: clean(first) }] : [];
  };

  const titleOf = (doc: Document): string => {
    const h1 = own(doc, 'h1.p-title-value');
    if (!h1) return '';
    const copy = h1.cloneNode(true) as Element;
    // Labels before a title ("Complete", "NSFW") are the forum's, not the writer's title.
    for (const label of copy.querySelectorAll('.label, .labelLink, .label-append')) label.remove();
    return clean(copy.textContent);
  };

  const tagsOf = (root: ParentNode): Pick<WorkMeta, 'fandoms' | 'characters' | 'tags'> => {
    const fandoms: string[] = [];
    const characters: string[] = [];
    const tags: string[] = [];
    for (const a of ownAll(root, 'a.tagItem')) {
      const name = tagName(a);
      if (!name) continue;
      const kind = tagKind(a);
      const into = kind === 'setting' ? fandoms : kind === 'character' ? characters : tags;
      if (!into.includes(name)) into.push(name);
    }
    return { fandoms, characters, tags };
  };

  return {
    site,
    name,

    ownsUrl(url) {
      return onForum(url) != null;
    },

    workUrl(siteWorkId) {
      return /^\d{1,12}$/.test(siteWorkId) ? ref(siteWorkId).url : null;
    },

    readUrl(siteWorkId, chapter) {
      if (!/^\d{1,12}$/.test(siteWorkId)) return null;
      return Number.isInteger(chapter) && chapter >= 1 && chapter < 1_000_000 ? chapterUrl(siteWorkId, chapter) : chapterUrl(siteWorkId, 1);
    },

    nextPage(doc) {
      const to = absUrl(own(doc, 'a.pageNav-jump--next')?.getAttribute('href'), `${origin}/`);
      return to && onForum(to) ? to : null;
    },

    matchUrl(url) {
      const u = onForum(url);
      const id = u && threadId(u.pathname);
      return id ? ref(id) : null;
    },

    parseWorkPage(doc, url): PageRead | null {
      const u = onForum(url);
      if (!u || !own(doc, 'article.message--post')) return null;
      const id = idOf(doc, u);
      const title = titleOf(doc);
      if (!id || !title) return null;
      const about = pairs(doc);
      const status = clean(about.get('status')?.textContent ?? about.get('index progress')?.textContent).toLowerCase();
      const complete = status.includes('complete') && !status.includes('incomplete');
      const count = parseCount(about.get('threadmarks')?.textContent);
      const created = about.get('created');
      const work: WorkMeta = {
        ...ref(id),
        title,
        authors: authorsOf(doc),
        ...tagsOf(own(doc, '.p-description, .p-body-header') ?? doc),
        relationships: [],
        warnings: [],
        categories: [],
        // (Only the thread page and the reader's first page say how many there are.)
        chaptersPosted: count,
        // Where the page does not say (later reader pages), nothing is said: undefined, not "unknown".
        chaptersPlanned: status ? (complete ? count : null) : undefined,
        complete,
        publishedAt: latest(created) ?? latest(own(doc, '.p-description')),
        // The reader's last page has the newest threadmark: its day is the fic's last update. (No
        // other page says: the thread's menu of threadmarks gives no days.)
        updatedAt:
          readerPage(u.pathname) != null && !own(doc, 'a.pageNav-jump--next')
            ? newest(marked(doc).flatMap((post) => [...post.querySelectorAll(momentsIn('[class*="message-attribution"]'))].filter((t) => !t.closest('.bbWrapper')).slice(0, 1)))
            : undefined,
        series: [],
      };
      const here = placed(doc, u);
      return { work, chapterIndex: here?.n, entireWork: false };
    },

    listingAnchors(doc) {
      const out: { siteWorkId: string; anchor: Element }[] = [];
      for (const a of ownAll(doc, '.structItem--thread .structItem-title a[href*="/threads/"], li.block-row .contentRow-title a[href*="/threads/"]')) {
        const id = threadId(onForum(absUrl(a.getAttribute('href'), `${origin}/`) ?? '')?.pathname ?? '');
        const anchor = a.closest('.structItem-title, .contentRow-title');
        if (id && anchor && !out.some((x) => x.siteWorkId === id)) out.push({ siteWorkId: id, anchor });
      }
      return out;
    },

    chapterEnd(doc) {
      // (The page's own address, "#" and all, where the document knows it; else the one it gives itself.)
      const u = onForum(doc.URL) ?? onForum(doc.querySelector('link[rel="canonical"]')?.getAttribute('href') ?? '');
      const here = u && placed(doc, u);
      const text = here?.posts[here.at]?.querySelector('.message-body .bbWrapper');
      return text ? { element: text, edge: 'bottom' } : null;
    },

    readChapters(doc, url): ChapterRead | null {
      const u = onForum(url);
      const id = u && idOf(doc, u);
      const here = u && placed(doc, u);
      if (!id || !here) return null;
      const post = here.posts[here.at]!;
      const text = post.querySelector('.message-body .bbWrapper');
      if (!text) return null;
      const hasNextPage = own(doc, 'a.pageNav-jump--next') != null;
      return {
        parts: [{ title: clean(post.querySelector('.threadmarkLabel')?.textContent) || undefined, before: [], text, after: [] }],
        // The forum's own "click to expand" bars inside quotes.
        skip: '.bbCodeBlock-expandLink, .bbCodeBlock-shrinkLink',
        prev: here.n > 1 ? chapterUrl(id, here.n - 1) : undefined,
        next: here.at < here.posts.length - 1 || hasNextPage ? chapterUrl(id, here.n + 1) : undefined,
      };
    },

    parseListing(doc, url): WorkMeta[] {
      const out: WorkMeta[] = [];
      // A forum's list of threads, and the results of a search: each row is a thread.
      for (const row of ownAll(doc, '.structItem--thread, li.block-row')) {
        if (row.querySelector('.structItem-status--sticky')) continue; // the forum's rules, pinned above
        const link = own(row, '.structItem-title a[href*="/threads/"], .contentRow-title a[href*="/threads/"]');
        const id = threadId(onForum(absUrl(link?.getAttribute('href'), url) ?? '')?.pathname ?? '');
        const title = clean(link?.textContent);
        if (!link || !id || !title || out.some((w) => w.siteWorkId === id)) continue;
        const author = own(row, '.structItem-minor a.username, .contentRow-minor a.username, a.username');
        // A story library's row says how long the story is, and how many threadmarks it has.
        const about = rowPairs(row);
        const words = forumCount(about.get('words'));
        // (The library's row has the writer's summary, whole, folded under its first lines.)
        const summary = clean(own(row, '.structItem-story--summary .full-story-content')?.textContent);
        out.push({
          ...ref(id),
          title,
          authors: author ? [{ name: clean(author.textContent), url: absUrl(author.getAttribute('href'), url) }] : [],
          ...tagsOf(row),
          relationships: [],
          warnings: [],
          categories: [],
          complete: false,
          words: words.n,
          ...(words.n != null && words.rounded ? { wordsRounded: true } : {}),
          chaptersPosted: forumCount(about.get('threadmarks')).n,
          ...(summary ? { summary } : {}),
          updatedAt: rowUpdated(row),
          series: [],
          // Its likes, watchers, replies and views, as the library's row counts them.
          ...Object.fromEntries(
            (
              [
                ['likes', 'likes'],
                ['follows', 'watchers'],
                ['comments', 'replies'],
                ['hits', 'views'],
              ] as const
            ).flatMap(([key, said]) => {
              const n = forumCount(about.get(said)).n;
              return n != null ? [[key, n]] : [];
            }),
          ),
        });
      }
      return out;
    },
  };
}
