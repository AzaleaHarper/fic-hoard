/**
 * Shared types. Everything here is ABOUT a story: its details and the author's
 * own summary. This project never stores story text or author notes, and never
 * sends them anywhere: a reader view shows them on the reader's own device, from
 * the page that device has just loaded (ChapterRead below), and keeps nothing.
 */

/** ao3 Archive of Our Own, ffn FanFiction.Net, sb SpaceBattles, sv Sufficient Velocity. */
export type SiteId = 'ao3' | 'ffn' | 'sb' | 'sv';

/** Identifies one work on one site. */
export interface WorkRef {
  site: SiteId;
  /** The site's own id for the work, as a string. */
  siteWorkId: string;
  /** Canonical URL of the work's first page. */
  url: string;
}

export interface Author {
  name: string;
  url?: string;
}

export interface SeriesRef {
  name: string;
  url?: string;
  /** Position of the work in the series, when the site states it. */
  position?: number;
}

/** What a site says about a work right now. */
export interface WorkMeta extends WorkRef {
  title: string;
  authors: Author[];
  fandoms: string[];
  relationships: string[];
  characters: string[];
  /** Free-form tags / genres. */
  tags: string[];
  warnings: string[];
  categories: string[];
  rating?: string;
  language?: string;
  words?: number;
  /** The site gave only a rounded word count ("13k+"): at least this many. */
  wordsRounded?: boolean;
  chaptersPosted?: number;
  /** null = the author has not said how many chapters there will be. */
  chaptersPlanned?: number | null;
  complete: boolean;
  /** The author's summary, as plain text: paragraphs separated by a blank line. */
  summary?: string;
  /** ISO date (YYYY-MM-DD). */
  publishedAt?: string;
  /** ISO date (YYYY-MM-DD) of the latest chapter. */
  updatedAt?: string;
  series: SeriesRef[];
  /**
   * How many readers liked it, as the site counts them: kudos on Archive of Our Own, favourites
   * on FanFiction.Net, the first post's likes on a forum.
   */
  likes?: number;
  /** Bookmarks on Archive of Our Own, follows on FanFiction.Net, watchers on a forum. */
  follows?: number;
  /** Comments on Archive of Our Own, reviews on FanFiction.Net, replies on a forum. */
  comments?: number;
  /** Hits on Archive of Our Own, views on a forum (FanFiction.Net shows none). */
  hits?: number;
}

/** A fandom as a site's list of its fandoms names it, with where its fics are listed. */
export interface FandomListed {
  name: string;
  url: string;
}

/** One of what a list can be narrowed to in the site's own form: its name there, and the code its address takes. */
export interface ListChoice {
  name: string;
  code: string;
}

/**
 * What a list page's own form narrows it by that is the list's own (FanFiction.Net's fandom page:
 * the languages its fics are in and its characters), each with the code its address takes.
 */
export interface ListChoices {
  languages: ListChoice[];
  characters: ListChoice[];
}

/** Result of reading a page the user is looking at. */
export interface PageRead {
  work: WorkMeta;
  /** 1-based chapter the reader is on; undefined when the whole work is shown. */
  chapterIndex?: number;
  /** True when the page shows every chapter at once. */
  entireWork: boolean;
}

/** An author's note or a chapter's own summary: shown folded, beside the text it belongs to. */
export interface ChapterNote {
  label: 'Summary' | 'Notes';
  content: Element;
}

/** One chapter as it sits on a page. */
export interface ChapterPart {
  /** "Chapter 3: The Name", when the page gives one. */
  title?: string;
  before: ChapterNote[];
  text: Element;
  after: ChapterNote[];
}

/** The text on a story page, for a reader view. Used on the reader's device only. */
export interface ChapterRead {
  /** One chapter, or every chapter when the page shows the whole work. */
  parts: ChapterPart[];
  /** Selector for things inside the text that are not the author's (a site's own hidden headings). */
  skip?: string;
  /** Addresses of the chapters either side of this page, when there are any. */
  prev?: string;
  next?: string;
}

/**
 * One module per site. Adapters are pure: they take a parsed document and a
 * URL and return data. They run unchanged in the browser script (on the
 * page the reader has open) and on the server (on a fetched public page).
 */
export interface SiteAdapter {
  site: SiteId;
  /** The site's own name, as it writes it: what a reader is told the site is. */
  name: string;
  /** True for any page on this site, story or not. */
  ownsUrl(url: string): boolean;
  /** Canonical URL for a work id on this site; null when the id is not valid here. */
  workUrl(siteWorkId: string): string | null;
  /**
   * The best address for reading chapter `chapter` (1-based). A site that cannot link to a
   * chapter by number gives its chapter list, with the wanted chapter named after the "#":
   * `forward` then finds the chapter from that list.
   */
  readUrl(siteWorkId: string, chapter: number): string | null;
  /**
   * For a page that is only the way to another: a chapter list opened for one chapter
   * (see readUrl). The address of that chapter, or null when this page is not such a page.
   */
  forward?(doc: Document, url: string): string | null;
  /** On a listing that goes on over several pages: the address of the next page, or null on the last. */
  nextPage?(doc: Document, url: string): string | null;
  /**
   * True on the last page of a listing that goes on over several pages: the site's own way to the
   * next page is there, and leads no further. (A list of one page has none: it is not told from a
   * page that is no list at all.)
   */
  listEnd?(doc: Document): boolean;
  /**
   * True for the address of a list a reader keeps on the site: what they have read there, what they
   * set aside, what they bookmarked. Such a list, and no other, may be gone through by Fic Hoard
   * itself, a page after a page, once its reader has asked for that: a list of everything in a
   * fandom has no end worth reaching. (Only on a site whose reader said so.)
   */
  readersList?(url: string): boolean;
  /** Recognise a work URL on this site. */
  matchUrl(url: string): WorkRef | null;
  /** Read a work / chapter page. Null when the page is not a readable work. */
  parseWorkPage(doc: Document, url: string): PageRead | null;
  /** Read every work shown on a listing page (search, tag, bookmarks, history). */
  parseListing(doc: Document, url: string): WorkMeta[];
  /**
   * What the list page's own form narrows it by that is the list's own, where it has such a form
   * (FanFiction.Net's fandom page: its languages and characters). Null on any other page.
   */
  listChoices?(doc: Document): ListChoices | null;
  /**
   * A site's list of its fandoms, where it has one (FanFiction.Net's "Cartoons", "Books", ...):
   * each fandom's full name and the address of its own list of fics. Empty on any other page.
   */
  parseFandomIndex?(doc: Document, url: string): FandomListed[];
  /** For each work on a listing page: the element its title sits in, so a client can mark it. */
  listingAnchors(doc: Document): { siteWorkId: string; anchor: Element }[];
  /**
   * Where the chapter text ends on a story page: an element, and which of its edges
   * marks the end (the top of something that follows the text, or the bottom of the
   * text itself). That edge coming on screen means the chapter was read.
   */
  chapterEnd(doc: Document): { element: Element; edge: 'top' | 'bottom' } | null;
  /** The chapter text on a story page, with the author's notes and the way to the chapters either side. */
  readChapters(doc: Document, url: string): ChapterRead | null;
}
