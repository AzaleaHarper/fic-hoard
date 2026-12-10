// An invented list a reader keeps on Archive of Our Own (their History, their bookmarks), a few
// pages long: for what goes through such a list by itself to be tried on. The site's markup for
// such a page; every title and name invented, as in the hand-written pages
// (packages/core/test/fixtures).

/** How many pages the list has, and how many fics are on each. */
export const listPages = 3;
export const listedOnEach = 3;

/**
 * The site's id of the fic at `place` (from 1) on `page` (from 1) of the list. `list`: which list,
 * for two lists that share no fic (0 unless said).
 */
export const listedId = (page: number, place: number, list = 0): string => String(3000 + list * 1000 + page * 100 + place);

const entry = (page: number, place: number, list: number): string => {
  const id = listedId(page, place, list);
  return `<li id="work_${id}" class="reading work blurb group work-${id}" role="article">
<div class="header module">
<h4 class="heading"><a href="/works/${id}">Read Before ${page}.${place}</a> by <a rel="author" href="/users/cc/pseuds/cc">cc</a></h4>
<h5 class="fandoms heading"><span class="landmark">Fandoms:</span> <a class="tag" href="#">Example Fandom</a></h5>
<ul class="required-tags"><li><a href="#"><span class="rating-general-audience rating" title="General Audiences"><span class="text">General Audiences</span></span></a></li></ul>
<p class="datetime">0${place} Mar 2024</p>
</div>
<ul class="tags commas"><li class='warnings'><strong><a class="tag" href="#">No Archive Warnings Apply</a></strong></li></ul>
<dl class="stats"><dt class="words">Words:</dt><dd class="words">${place},000</dd><dt class="chapters">Chapters:</dt><dd class="chapters">2/2</dd></dl>
<div class="user module group"><h4 class="viewed heading"><span>Last visited:</span> 0${place} Dec 2026 (Latest version.) Visited once.</h4></div>
</li>`;
};

/**
 * Page `page` of the list at `path` (`/users/<name>/readings`, say). Its pager leads to the next
 * page of the same list, or to `next` when that is given (for a list whose next page is somewhere
 * the site refuses to show); the last page has no way on, as the site draws it. `listed`: how many
 * fics are on the page (none: a page of bookmarks that holds only series, say). `list`: which
 * list's fics they are (see {@link listedId}). `kept`: what else the address asks ("show=to-read"
 * for Marked for Later), which the site's links from page to page keep, after the page.
 */
export function readersListPage(path: string, page: number, { next, listed = listedOnEach, list = 0, kept = '' }: { next?: string; listed?: number; list?: number; kept?: string } = {}): string {
  const at = (to: number) => `${path}?page=${to}${kept ? `&${kept}` : ''}`;
  const onward = next ?? (page < listPages ? at(page + 1) : null);
  const way = onward ? `<a rel="next" href="${onward.replace(/&/g, '&amp;')}">Next &#8594;</a>` : '<span class="disabled">Next &#8594;</span>';
  return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1.0"><title>History | Archive of Our Own</title></head><body>
<div id="main" class="readings-index dashboard region" role="main">
<h2 class="heading">History</h2>
<ol class="reading work index group">
${Array.from({ length: listed }, (_, at) => entry(page, at + 1, list)).join('\n')}
</ol>
<ol class="pagination actions pagy" role="navigation" aria-label="Pagination"><li class="previous">${page > 1 ? `<a rel="prev" href="${at(page - 1).replace(/&/g, '&amp;')}">&#8592; Previous</a>` : '<span class="disabled">&#8592; Previous</span>'}</li><li><a href="${at(page).replace(/&/g, '&amp;')}" aria-current="page" class="current">${page}</a></li><li class="next">${way}</li></ol>
</div>
</body></html>
`;
}

/** What the site answers when it is asked too often, as a page: no list, and nothing of a fic. */
export const retryLaterPage = '<!doctype html><html><head><meta charset="utf-8"><title>Retry later</title></head><body><pre>Retry later\n</pre></body></html>\n';
