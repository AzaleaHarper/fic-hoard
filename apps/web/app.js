// Fic Hoard web app. Plain modules, no build step. All text reaches the page
// through textContent, never as HTML: titles and tags come from a shared catalogue.
// Structure and wording follow docs/UX.md.

const API = '/v1';
const TOKEN_KEY = 'fichoard.token';
const PREFS_KEY = 'fichoard.prefs';
const ASKED_KEY = 'fichoard.asked';

/** Shelves, in the order a fic usually moves through them: [id, short name, full name]. */
const SHELVES = [
  ['reading', 'Reading', 'Reading'],
  ['to_read', 'To read', 'To read'],
  ['waiting', 'Waiting', 'Waiting until it is finished'],
  ['finished', 'Finished', 'Finished'],
  ['dropped', 'Dropped', 'Dropped'],
];
const shelfName = (id) => SHELVES.find(([v]) => v === id)?.[1] ?? id;
const SORTS = [
  ['recent', 'Recently read'],
  ['updated', 'Newest update'],
  ['stale', 'Oldest update'],
  ['unread', 'Most unread'],
  ['shortest', 'Shortest'],
  ['longest', 'Longest'],
  ['title', 'Title'],
];
const SITE_NAMES = { ao3: 'Archive of Our Own', ffn: 'FanFiction.Net' };
const SITE_SHORT = { ao3: 'AO3', ffn: 'FanFiction.Net' };
const PROJECT = 'https://github.com/AzaleaHarper/fic-hoard';
const SCRIPT_URL = `${PROJECT}/releases/latest/download/fic-hoard.user.js`;

/** The one string that connects a browser to this account on this server (see packages/content). */
function connectionCode(token) {
  return 'fichoard1.' + btoa(JSON.stringify({ s: location.origin, t: token })).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

const defaultPrefs = () => ({ shelf: 'all', done: 'all', fandom: '', site: '', sort: 'recent' });
function loadPrefs() {
  try {
    return { ...defaultPrefs(), ...JSON.parse(localStorage.getItem(PREFS_KEY) ?? '{}') };
  } catch {
    return defaultPrefs();
  }
}

const state = {
  token: localStorage.getItem(TOKEN_KEY),
  user: null,
  entries: [],
  signup: 'open',
  contact: null,
  prefs: loadPrefs(),
  query: '',
  /** Cards whose "More" section is open, so a redraw does not close them. */
  open: new Set(),
  error: null,
  newToken: null,
  newInvite: null,
  newCode: null,
  /** What the Account and People screens last showed, so a redraw has something to show while it asks again. */
  account: null,
  people: null,
  /** The Discover screen's own data, kept while moving between screens. */
  discover: freshDiscover(),
};
function freshDiscover() {
  return {
    you: { items: [], total: 0, fetched: 0, catalogue: 0, turn: 0, loaded: false, loading: false, done: false, failed: null, stale: false, steered: false },
    browse: { items: [], total: 0, fetched: 0, inLibrary: 0, turn: 0, loaded: false, loading: false, done: false, failed: null, stale: false, steered: false, q: '', fandom: '', complete: false, sort: 'updated' },
    fandoms: [], fandomsLoaded: false, signals: [], exclusions: [],
    /** Set by the list on screen: called on scroll, to load more when its end comes near. */
    near: null,
  };
}
const root = document.getElementById('app');
const savePrefs = () => localStorage.setItem(PREFS_KEY, JSON.stringify(state.prefs));

// --- helpers -----------------------------------------------------------------

/** Build an element. Children may be nodes, strings, arrays, or null / false (skipped). */
function h(tag, props = {}, ...children) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props)) {
    if (v == null || v === false) continue;
    if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (k === 'class') el.className = v;
    else if (k in el && k !== 'list') el[k] = v;
    else el.setAttribute(k, v === true ? '' : v);
  }
  for (const c of children.flat(Infinity)) if (c != null && c !== false) el.append(c.nodeType ? c : String(c));
  return el;
}

/** Replace an element's content. Empty slots (null / false) are skipped, not printed. */
function fill(el, ...children) {
  el.replaceChildren(...children.flat(Infinity).filter((c) => c != null && c !== false));
}

/** A small line icon (decorative: hidden from screen readers). */
function icon(d) {
  const NS = 'http://www.w3.org/2000/svg';
  const svg = document.createElementNS(NS, 'svg');
  for (const [k, v] of Object.entries({ viewBox: '0 0 24 24', width: 22, height: 22, fill: 'none', stroke: 'currentColor', 'stroke-width': 2, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true' })) svg.setAttribute(k, v);
  const path = document.createElementNS(NS, 'path');
  path.setAttribute('d', d);
  svg.append(path);
  return svg;
}
const ICONS = {
  home: 'M3 11l9-8 9 8v9a1 1 0 0 1-1 1h-5v-7H9v7H4a1 1 0 0 1-1-1z',
  library: 'M4 4v16M9 4v16M14 5l5 15M4 20h6',
  account: 'M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM4 21a8 8 0 0 1 16 0',
  add: 'M12 5v14M5 12h14',
  discover: 'M12 3l2.4 6.6L21 12l-6.6 2.4L12 21l-2.4-6.6L3 12l6.6-2.4z',
};

class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

// How many answers from the server are awaited. The page says so on its root element, for whatever
// watches it from outside: the tests wait on this instead of guessing how long an answer takes.
let awaited = 0;
function awaiting(change) {
  awaited += change;
  document.documentElement.toggleAttribute('data-busy', awaited > 0);
}

async function api(method, path, body) {
  awaiting(+1);
  try {
    return await ask(method, path, body);
  } finally {
    awaiting(-1);
  }
}

async function ask(method, path, body) {
  let res;
  try {
    res = await fetch(API + path, {
      method,
      headers: { ...(body ? { 'content-type': 'application/json' } : {}), ...(state.token ? { authorization: `Bearer ${state.token}` } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    });
  } catch {
    // A browser's own words for this ("Failed to fetch", "Load failed") say nothing to a reader.
    throw new ApiError(0, 'Could not reach the server. Check your connection and try again.');
  }
  const data = res.status === 204 ? null : await res.json().catch(() => null);
  if (!res.ok) {
    // Only "this session is over" signs the browser out: a wrong password typed to confirm
    // something is also a 401, and the session is as good as it was.
    if (res.status === 401 && data?.error?.code === 'unauthorized' && state.token) {
      signedOut();
      queueMicrotask(render);
      throw new ApiError(401, 'You were signed out. Sign in again.');
    }
    throw new ApiError(res.status, data?.error?.message ?? (res.status >= 500 ? 'The server had a problem. Try again in a moment.' : `Request failed (${res.status}).`));
  }
  return data;
}

/**
 * A short confirmation that fades by itself. It lives outside the screens, so showing or
 * clearing one never redraws what the reader is looking at or typing into.
 */
const toasts = document.body.appendChild(h('div', { id: 'toasts', role: 'status' }));
function toast(text, bad = false) {
  const el = h('div', { class: bad ? 'toast bad' : 'toast' }, text);
  fill(toasts, el);
  setTimeout(() => el.remove(), bad ? 7000 : 4000);
}

/**
 * Run an action; on failure say why, where the reader is looking, and leave everything else
 * as it was. One action at a time: a second press while the first is still on its way (a double
 * tap on "Create invite") is not a second request.
 */
let acting = false;
async function act(fn, done) {
  if (acting) return;
  acting = true;
  try {
    state.error = null;
    const out = await fn();
    if (done) await done(out);
  } catch (e) {
    toast(`That did not work: ${e.message}`, true);
  } finally {
    acting = false;
  }
  render();
}

/** Nothing of the last reader stays in this browser: not their suggestions, searches, filters or answers. */
function signedOut() {
  for (const key of [TOKEN_KEY, PREFS_KEY, ASKED_KEY]) localStorage.removeItem(key);
  Object.assign(state, { token: null, user: null, entries: [], newToken: null, newInvite: null, newCode: null, open: new Set(), query: '', prefs: defaultPrefs(), discover: freshDiscover(), account: null, people: null, unreachable: null });
}

function go(path) {
  if (location.pathname !== path) history.pushState(null, '', path);
  Object.assign(state, { error: null, newToken: null, newInvite: null, newCode: null });
  toasts.replaceChildren(); // a confirmation belongs to the screen it was earned on
  render();
  window.scrollTo(0, 0);
}

const fmt = (n) => (n == null ? '?' : n.toLocaleString());
const plural = (n, one, many = `${one}s`) => `${fmt(n)} ${n === 1 ? one : many}`;
const daysSince = (isoDate) => (isoDate ? Math.floor((Date.now() - Date.parse(isoDate)) / 86_400_000) : null);
const longDate = (isoDate) => new Date(`${isoDate}T00:00:00`).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });
/** A moment (not a site's bare date): shown as the day it was where the reader is, not in UTC. */
const longDay = (isoTime) => new Date(isoTime).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });

/** "2026-03-04" -> "3 days ago". Dates only, so anything inside a day is "today". */
function ago(isoDate) {
  const days = daysSince(isoDate);
  if (days == null || !Number.isFinite(days)) return '';
  if (days <= 0) return 'today';
  if (days === 1) return 'yesterday';
  if (days < 14) return `${days} days ago`;
  if (days < 60) return `${Math.floor(days / 7)} weeks ago`;
  if (days < 730) return `${plural(Math.floor(days / 30.44), 'month')} ago`;
  return `${plural(Math.floor(days / 365.25), 'year')} ago`;
}

/** Find a fic link in whatever a share sheet sent (the URL may be inside the text). */
function sharedUrl(params) {
  const direct = params.get('url');
  if (direct) return direct;
  const m = /https?:\/\/\S+/.exec(`${params.get('text') ?? ''} ${params.get('title') ?? ''}`);
  return m ? m[0] : null;
}

// --- data ----------------------------------------------------------------------

let loadedAt = 0;
async function load() {
  const [account, library] = await Promise.all([api('GET', '/account'), api('GET', '/library')]);
  state.user = account;
  state.entries = library.entries;
  state.unreachable = null;
  loadedAt = Date.now();
}

const keyOf = (e) => `${e.work.site}:${e.work.siteWorkId}`;
const entryPath = (e) => `/library/${e.work.site}/${encodeURIComponent(e.work.siteWorkId)}`;
const refOf = (e) => ({ site: e.work.site, siteWorkId: e.work.siteWorkId });
const hasUpdate = (e) => e.status !== 'dropped' && e.status !== 'finished' && (e.newChapters > 0 || e.newlyComplete);
const byRecent = (a, b) => (b.progressAt ?? b.addedAt).localeCompare(a.progressAt ?? a.addedAt);

function replaceEntry(entry) {
  discoverStale(); // shelves changed: suggestions and shelf marks are out of date
  const i = state.entries.findIndex((e) => keyOf(e) === keyOf(entry));
  if (i >= 0) state.entries[i] = entry;
  else state.entries.unshift(entry);
}

/** Apply the shelf, search box, filters and sort order. */
function applyFilters(entries, p, query) {
  const words = query.trim().toLowerCase().split(/\s+/).filter(Boolean);
  const haystack = (e) => {
    const m = e.work.meta ?? {};
    return [e.work.title, e.work.url, e.note, ...(m.authors ?? []).map((a) => a.name), ...(m.fandoms ?? []), ...(m.relationships ?? []), ...(m.characters ?? []), ...(m.tags ?? [])].filter(Boolean).join('\n').toLowerCase();
  };
  const out = entries.filter((e) =>
    (p.shelf === 'all' || e.status === p.shelf) &&
    (p.done === 'all' || (p.done === 'complete') === e.work.complete) &&
    (!p.fandom || (e.work.meta?.fandoms ?? []).includes(p.fandom)) &&
    (!p.site || e.work.site === p.site) &&
    (!words.length || words.every((w) => haystack(e).includes(w))));
  const by = {
    recent: byRecent,
    updated: (a, b) => (b.work.updatedAt ?? '').localeCompare(a.work.updatedAt ?? ''),
    stale: (a, b) => (a.work.updatedAt ?? '9999').localeCompare(b.work.updatedAt ?? '9999'),
    unread: (a, b) => b.unreadChapters - a.unreadChapters,
    shortest: (a, b) => (a.work.words ?? Infinity) - (b.work.words ?? Infinity),
    longest: (a, b) => (b.work.words ?? -1) - (a.work.words ?? -1),
    title: (a, b) => (a.work.title || a.work.url).localeCompare(b.work.title || b.work.url, undefined, { sensitivity: 'base' }),
  };
  return out.sort(by[p.sort] ?? by.recent);
}

// --- describing a fic ------------------------------------------------------------

/** "Complete · last chapter 6 May 2024" / "In progress · updated 3 days ago". `w` needs complete and updatedAt. */
function stateLine(w, brief = false) {
  // An unfinished fic with no update for over a year is flagged, not hidden.
  const stale = !w.complete && (daysSince(w.updatedAt) ?? 0) > 365;
  return h('div', { class: `state ${w.complete ? 'done' : stale ? 'stale' : 'wip'}`, title: w.updatedAt ? `Last updated ${longDate(w.updatedAt)}` : '' },
    w.complete
      ? ['Complete', w.updatedAt && h('span', {}, ` · last chapter ${longDate(w.updatedAt)}`)]
      : ['In progress', w.updatedAt ? h('span', {}, ` · updated ${ago(w.updatedAt)}`, !brief && [' ', h('span', { class: 'nowrap' }, `(${longDate(w.updatedAt)})`)]) : h('span', {}, ' · last update unknown'), stale && h('span', {}, ' · may be abandoned')]);
}
const byline = (meta) => [(meta.authors ?? []).map((a) => a.name).join(', ') || 'Anonymous', (meta.fandoms ?? []).slice(0, 2).join(', ')].filter(Boolean).join(' · ');
const SIGNAL_TEXT = { more: 'More like this', less: 'Less like this', exclude: 'Do not learn from this one' };
const ASPECTS = [['pairing', 'pairing'], ['tropes', 'tropes and tags'], ['fandom', 'fandom'], ['author', 'author'], ['length', 'length']];
const signalPath = (w) => `/signals/${w.site}/${encodeURIComponent(w.siteWorkId)}`;

// --- a fic card -----------------------------------------------------------------

function storyCard(e) {
  const w = e.work;
  const key = keyOf(e);
  const known = w.observedAt !== null;
  const meta = w.meta ?? {};
  const posted = w.chaptersPosted ?? 0;
  const pct = posted ? Math.min(100, Math.round((e.lastChapter / posted) * 100)) : 0;
  const setChapter = (chapter, reread = false) => act(() => api('POST', '/progress', { work: refOf(e), chapter, reread, client: 'web' }), replaceEntry);
  const titleId = `title-${key}`;
  const patch = (body, message) => act(() => api('PATCH', entryPath(e), body), (entry) => { replaceEntry(entry); if (message) toast(message); });
  const words = w.words != null ? ` · ${fmt(w.words)} words` : '';

  // Where the reader stopped inside the chapter they are on, when a reader app has said.
  const stopped = e.place && e.place.chapter === e.lastChapter + 1 && e.place.fraction >= 0.02 && e.status !== 'finished' && e.status !== 'dropped'
    ? `${Math.max(1, Math.round(e.place.fraction * 100))}% through chapter ${e.place.chapter}`
    : null;

  const position = !known
    ? null
    : e.status === 'finished'
      ? `You finished it${e.finishedAt ? ` ${longDay(e.finishedAt)}` : ''} · ${plural(posted, 'chapter')}${words}${e.unreadChapters > 0 ? ` · ${plural(e.unreadChapters, 'chapter')} added since` : ''}`
    : e.status === 'dropped'
      ? `Dropped at chapter ${e.lastChapter} of ${fmt(posted)}${words}`
    : e.lastChapter === 0
      ? `${stopped ?? 'Not started'} · ${plural(posted, 'chapter')}${w.complete ? '' : ' so far'}${words}`
      : e.unreadChapters === 0
        ? `Caught up · chapter ${e.lastChapter} of ${fmt(posted)}${words}`
        : `Chapter ${e.lastChapter} of ${fmt(posted)}${stopped ? ` · ${stopped}` : ''} · ${plural(e.unreadChapters, 'chapter')} to read${e.unreadWords ? ` (${fmt(e.unreadWords)} words)` : ''}`;

  const noteId = `note-${key}`;
  const note = h('textarea', { id: noteId, placeholder: 'A note only you can see', value: e.note ?? '' });
  const shelfId = `shelf-${key}`;
  // Finished says "I have read all of it", and counts every chapter as read: with chapters still
  // unread that is asked first (a keyboard stepping through the list passes over Finished).
  const moveTo = (ev) => {
    const to = ev.target.value;
    if (to === 'finished' && e.unreadChapters > 0 && !confirm(`Move to Finished? That counts all ${plural(posted, 'chapter')} as read.`)) {
      ev.target.value = e.status;
      return;
    }
    patch({ status: to }, `Moved to ${shelfName(to)}.`);
  };

  return h('article', { class: 'card', 'data-work': key, 'aria-labelledby': titleId },
    hasUpdate(e) && h('div', { class: 'news' },
      e.newChapters > 0 && h('span', { class: 'badge new' }, `${plural(e.newChapters, 'new chapter')}${e.newWords ? ` · ${fmt(e.newWords)} words` : ''}`),
      e.newlyComplete && h('span', { class: 'badge new' }, 'Now complete'),
      h('button', { class: 'button quiet-button', title: 'Stop showing this as new. The fic stays in your hoard.', onclick: () => act(() => api('POST', '/updates/seen', { works: [refOf(e)] }).then(load)) }, 'Mark as seen'),
    ),
    h('h3', { id: titleId }, h('a', { href: w.url, target: '_blank', rel: 'noopener noreferrer', title: 'Open the fic on its site' }, known && w.title ? w.title : w.url)),
    known
      ? h('div', { class: 'sub' }, byline(meta))
      : h('div', { class: 'sub' }, 'Its title and details will appear once its page has been opened with the Fic Hoard browser script, or a bridge has reported it.'),
    known && stateLine(w),
    position && h('div', { class: 'position' }, position),
    posted > 0 && h('div', { class: 'bar', role: 'progressbar', 'aria-label': 'Reading progress', 'aria-valuenow': pct, 'aria-valuemin': 0, 'aria-valuemax': 100 }, h('div', { style: `width:${pct}%` })),
    h('div', { class: 'actions' },
      // The main thing a reader does with a fic is read it: that is the prominent action.
      h('a', { class: 'button primary', href: w.readUrl ?? w.url, target: '_blank', rel: 'noopener noreferrer' },
        e.status === 'finished' || e.status === 'dropped' ? 'Open fic' : e.lastChapter === 0 && !stopped ? 'Start reading' : e.unreadChapters > 0 ? `Continue at chapter ${e.lastChapter + 1}` : 'Open fic'),
      e.status !== 'dropped' && (!known || e.unreadChapters > 0) && h('button', { class: 'button', onclick: () => setChapter(e.lastChapter + 1) }, `Mark chapter ${e.lastChapter + 1} read`),
    ),
    // A fic that has been read (or given up on) is the natural moment to say what to suggest next.
    known && (e.status === 'finished' || e.status === 'dropped') && h('div', { class: 'actions steer', role: 'group', 'aria-label': 'Steer your suggestions' },
      [['more', 'More like this'], ['less', 'Less like this']].map(([v, label]) =>
        h('button', { class: 'button small', 'aria-pressed': String(e.signal === v), onclick: () => setSignal(e, { signal: e.signal === v ? null : v }) }, label))),
    h('details', { open: state.open.has(key), ontoggle: (ev) => (ev.target.open ? state.open.add(key) : state.open.delete(key)) },
      h('summary', {}, 'Manage: shelf, chapter, rating, note, unhoard'),
      h('div', { class: 'field' },
        h('label', { for: shelfId }, 'Shelf'),
        h('select', { id: shelfId, onchange: moveTo },
          SHELVES.map(([v, , long]) => h('option', { value: v, selected: v === e.status }, long))),
      ),
      h('div', { class: 'field' },
        h('span', { class: 'label' }, 'Chapter reached'),
        h('span', { class: 'stepper' },
          h('button', { class: 'button', 'aria-label': 'Back one chapter', disabled: e.lastChapter <= 0, onclick: () => setChapter(e.lastChapter - 1, true) }, '− 1'),
          h('span', { class: 'value' }, `${e.lastChapter}${posted ? ` of ${fmt(posted)}` : ''}`),
          h('button', { class: 'button', 'aria-label': 'Forward one chapter', onclick: () => setChapter(e.lastChapter + 1) }, '+ 1'),
          e.unreadChapters > 1 && h('button', { class: 'button', onclick: () => confirm(`Mark all ${plural(posted, 'chapter')} read?`) && setChapter(posted) }, 'Mark all read'),
        ),
      ),
      h('div', { class: 'field' },
        h('span', { class: 'label' }, 'Your rating'),
        h('span', { class: 'stars' },
          [1, 2, 3, 4, 5].map((n) => h('button', { class: e.rating >= n ? 'on' : '', 'aria-label': `${n} star${n > 1 ? 's' : ''}`, 'aria-pressed': String(e.rating === n), onclick: () => patch({ rating: e.rating === n ? null : n }) }, e.rating >= n ? '★' : '☆'))),
      ),
      h('div', { class: 'field column' }, h('label', { for: noteId }, 'Your note'), note, h('span', { class: 'sub' }, 'Your rating and note are seen by you alone.'),
        h('button', { class: 'button', onclick: () => patch({ note: note.value.trim() || null }, 'Note saved.') }, 'Save note')),
      known && h('div', { class: 'field stack' },
        h('label', { for: `signal-${key}` }, 'Use for suggestions'),
        h('select', { id: `signal-${key}`, onchange: (ev) => setSignal(e, { signal: ev.target.value || null }) },
          [['', 'Learn from this fic as usual'], ['more', 'More like this'], ['less', 'Less like this'], ['exclude', 'Do not learn from this one']].map(([v, text]) => h('option', { value: v, selected: (e.signal ?? '') === v }, text))),
      ),
      known && (e.signal === 'more' || e.signal === 'less') && h('fieldset', { class: 'aspects' },
        h('legend', {}, `${SIGNAL_TEXT[e.signal]} because of its… (tick none for all of it)`),
        ASPECTS.map(([id, label]) => h('label', {}, h('input', { type: 'checkbox', checked: e.aspects.includes(id), onchange: (ev) => setSignal(e, { aspects: ev.target.checked ? [...e.aspects, id] : e.aspects.filter((x) => x !== id) }) }), label))),
      known && meta.summary ? h('p', { class: 'summary' }, meta.summary) : null,
      known && (meta.authors?.length > 2 || meta.fandoms?.length > 2) ? h('p', { class: 'fact' }, [meta.authors?.length > 2 && `By ${meta.authors.map((a) => a.name).join(', ')}.`, meta.fandoms?.length > 2 && `Fandoms: ${meta.fandoms.join(' · ')}.`].filter(Boolean).join(' ')) : null,
      known && (meta.relationships?.length || meta.tags?.length) ? (() => {
        const all = [...(meta.relationships ?? []), ...(meta.tags ?? [])];
        return h('div', { class: 'tags', role: 'group', 'aria-label': 'Tags' }, h('span', { class: 'label' }, 'Tags:'), all.slice(0, 30).map((t) => h('span', { class: 'badge' }, t)), all.length > 30 && h('span', { class: 'sub' }, `+${all.length - 30} more on its site`));
      })() : null,
      h('div', { class: 'field' }, h('button', { class: 'button danger', onclick: () => confirm('Unhoard this fic? It leaves your hoard, and its reading log goes with it.') && act(() => api('DELETE', entryPath(e)), () => { state.entries = state.entries.filter((x) => keyOf(x) !== key); toast('Unhoarded.'); }) }, 'Unhoard')),
    ),
  );
}

/** Tell the recommender something about a fic in the library, and keep the card in step. */
function setSignal(e, change) {
  return act(() => api('PUT', signalPath(e.work), change), (f) => {
    Object.assign(e, { signal: f.signal, aspects: f.aspects });
    discoverStale();
    if (change.signal !== undefined) toast(f.signal ? `Noted: ${SIGNAL_TEXT[f.signal].toLowerCase()}.` : 'Noted: back to learning from it as usual.');
  });
}

// --- Discover: suggestions ("For you"), and everything the server knows ("Browse") ----
//
// Both are lists that are added to and changed where they stand: a filter, "Show more" or
// a button on a card never redraws the screen, so the reader is never moved.

const PAGE = 20;
const foundKey = (f) => `${f.site}:${f.siteWorkId}`;
const BROWSE_SORTS = [['updated', 'Newest update'], ['longest', 'Longest first'], ['shortest', 'Shortest first'], ['title', 'Title, A to Z']];

/** The shelves changed somewhere else: fetch both lists again at the next visit. */
function discoverStale() {
  state.discover.you.stale = true;
  state.discover.browse.stale = true;
}

function listUrl(view, offset) {
  if (view === 'you') return `/discover/recommendations?limit=${PAGE}&offset=${offset}`;
  const b = state.discover.browse;
  return `/discover/search?${new URLSearchParams({ limit: String(PAGE), offset: String(offset), sort: b.sort, ...(b.q ? { q: b.q } : {}), ...(b.fandom ? { fandom: b.fandom } : {}), ...(b.complete ? { complete: '1' } : {}), hideMine: '1' })}`;
}

/**
 * Fetch one page of a list: from the start when `fresh`, otherwise the next one.
 * Returns the fics it added, or false when a newer request has overtaken this one.
 */
async function fetchPage(view, fresh) {
  const l = state.discover[view];
  const turn = ++l.turn;
  l.loading = true;
  try {
    const got = await api('GET', listUrl(view, fresh ? 0 : l.fetched));
    if (turn !== l.turn) return false;
    const page = view === 'you' ? got.recommendations : got.works.map((work) => ({ work }));
    const seen = new Set(fresh ? [] : l.items.map((i) => foundKey(i.work)));
    const added = page.filter((i) => !seen.has(foundKey(i.work)));
    const fetched = (fresh ? 0 : l.fetched) + page.length;
    Object.assign(l, { items: fresh ? added : [...l.items, ...added], fetched, total: got.total, done: !page.length || fetched >= got.total, loaded: true, stale: false, steered: false });
    if (view === 'you') l.catalogue = got.catalogue;
    else l.inLibrary = got.inLibrary;
    return added;
  } finally {
    if (turn === l.turn) l.loading = false;
  }
}

/**
 * A fic from the catalogue, with why it is suggested when it is. It changes in place.
 * `on.added`, `on.hidden` and `on.steered` tell the list what the reader did.
 */
function foundCard(item, on = {}) {
  const f = item.work;
  const meta = f.meta ?? {};
  const el = h('article', { class: 'card found' });
  let busy = false;
  const run = async (request, done) => {
    if (busy) return;
    busy = true;
    try {
      done(await request());
    } catch (e) {
      toast(`That did not work: ${e.message}`, true);
    } finally {
      busy = false;
    }
  };
  // No shelf is named: a new fic lands on To read, and one already hoarded (this card may be older
  // than that) stays on the shelf it is on, with its dates.
  const add = () => run(() => api('PUT', '/library', { work: { site: f.site, siteWorkId: f.siteWorkId } }), (entry) => {
    replaceEntry(entry);
    f.shelf = entry.status;
    on.added?.(item);
    draw();
    toast(`Hoarded: ${shelfName(entry.status)}.`);
  });
  const steer = (signal) => run(() => api('PUT', signalPath(f), { signal: f.signal === signal ? null : signal }), (out) => {
    f.signal = out.signal;
    on.steered?.(item);
    draw();
    toast(out.signal ? `Noted: ${SIGNAL_TEXT[out.signal].toLowerCase()}.` : 'Noted: back to learning from it as usual.');
  });
  const hide = () => run(() => api('PUT', signalPath(f), { hidden: true }), () => {
    el.remove();
    on.hidden?.(item);
    toast('You will not be shown this one again.');
  });
  // One sentence per fic on the reader's side: "Shares the pairing X and the tag Y with Z."
  const why = () => {
    const groups = new Map();
    for (const r of item.reasons ?? []) {
      const what = { relationship: 'the pairing', fandom: 'the fandom', author: 'the author', tag: 'the tag', character: 'the character' }[r.kind] ?? r.kind;
      const g = groups.get(r.because) ?? { explicit: r.explicit, parts: [] };
      g.parts.push(`${what} ${r.tag}`);
      groups.set(r.because, g);
    }
    return [...groups].map(([because, g]) => {
      const list = g.parts.length > 1 ? `${g.parts.slice(0, -1).join(', ')} and ${g.parts.at(-1)}` : g.parts[0];
      return g.explicit ? `You chose "more like this" on ${because}: this shares ${list}.` : `Shares ${list} with ${because}.`;
    });
  };
  // Sites allow any number of fandoms, pairings and tags, some of them very long: a card shows
  // enough to recognise the fic by, and says how many more there are.
  const authors = (meta.authors ?? []).map((a) => a.name).slice(0, 2).join(', ') + (meta.authors?.length > 2 ? ` +${meta.authors.length - 2} more` : '') || 'Anonymous';
  const fandoms = meta.fandoms?.length ? meta.fandoms[0] + (meta.fandoms.length > 1 ? ` +${meta.fandoms.length - 1} more` : '') : '';
  const tags = [...(meta.relationships ?? []), ...(meta.tags ?? [])];
  const shown = [];
  for (const t of [...(meta.relationships ?? []).slice(0, 2), ...(meta.tags ?? []).slice(0, 4)]) {
    if (shown.length && shown.join(' · ').length + t.length > 80) break;
    shown.push(t);
  }
  // Everything known about the fic, behind "More": a card is short until asked.
  let open = false;
  const fact = (label, values) => (values?.length ? h('p', { class: 'fact' }, h('b', {}, `${label}: `), values.join(' · ')) : null);
  const more = () => h('details', { class: 'about', open, ontoggle: (ev) => { open = ev.target.open; } },
    h('summary', {},
      // The line of tags is the way in: its last words say there is more, and are the thing to press.
      h('span', { class: 'closed' }, shown.length ? `${shown.join(' · ')} · ` : '', h('span', { class: 'link' }, tags.length > shown.length ? `Show details, +${tags.length - shown.length} more` : 'Show details')),
      h('span', { class: 'opened link' }, 'Hide details')),
    meta.summary ? h('p', { class: 'summary' }, meta.summary) : null,
    fact(meta.fandoms?.length > 1 ? 'Fandoms' : 'Fandom', meta.fandoms),
    fact(meta.relationships?.length > 1 ? 'Pairings' : 'Pairing', meta.relationships),
    fact(meta.authors?.length > 1 ? 'Authors' : 'Author', (meta.authors ?? []).map((a) => a.name)),
    fact('Characters', meta.characters),
    fact('Tags', meta.tags),
    fact('Rating', meta.rating && [meta.rating]),
    fact('Warnings', meta.warnings),
    fact('Language', meta.language && [meta.language]),
    fact('Chapters', [f.chaptersPlanned ? `${fmt(f.chaptersPosted ?? 0)} of ${fmt(f.chaptersPlanned)}` : `${fmt(f.chaptersPosted ?? 0)} so far, total not announced`]),
    fact('First posted', meta.publishedAt && [longDate(meta.publishedAt)]),
    fact('Last updated', f.updatedAt && [longDate(f.updatedAt)]),
    why().length > 1 ? h('p', { class: 'fact' }, h('b', {}, 'Also suggested because: '), why().slice(1).join(' ')) : null,
    h('p', { class: 'fact' }, meta.summary ? 'The summary is the author\'s own, as posted. ' : 'No summary seen yet. ', h('a', { href: f.url, target: '_blank', rel: 'noopener noreferrer' }, `Open the fic on ${SITE_NAMES[f.site] ?? f.site}`), '.'),
  );
  function draw() {
    fill(el,
      h('div', { class: 'head' },
        h('h3', {}, h('a', { href: f.url, target: '_blank', rel: 'noopener noreferrer', title: 'Open the fic on its site' }, f.title)),
        f.shelf
          ? h('span', { class: 'badge on-shelf' }, `Hoarded: ${shelfName(f.shelf)}`)
          : h('button', { class: 'button primary small', 'aria-label': `Hoard it: ${f.title}`, onclick: add }, icon(ICONS.add), 'Hoard it'),
      ),
      h('div', { class: 'sub' }, [authors, fandoms, SITE_SHORT[f.site] ?? f.site, `${plural(f.chaptersPosted ?? 0, 'chapter')}${f.complete ? '' : ' so far'}`, f.words != null && `${fmt(f.words)} words`].filter(Boolean).join(' · ')),
      stateLine(f, true),
      // The strongest reason only: the card says why in a line or two; the rest is under "More".
      item.reasons?.length ? h('p', { class: 'why' }, why()[0]) : null,
      // The start of the author's summary; the whole of it is inside "More".
      meta.summary ? h('p', { class: 'teaser' }, meta.summary) : null,
      more(),
      item.reasons && h('div', { class: 'actions steer', role: 'group', 'aria-label': 'Steer your suggestions' },
        h('button', { class: 'button small', 'aria-pressed': String(f.signal === 'more'), onclick: () => steer('more') }, 'More like this'),
        h('button', { class: 'button small', 'aria-pressed': String(f.signal === 'less'), onclick: () => steer('less') }, 'Less like this'),
        h('button', { class: 'button small', onclick: hide }, 'Not interested'),
      ),
    );
  }
  draw();
  return el;
}

function discoverScreen(view) {
  const d = state.discover;
  const l = d[view];
  const b = d.browse;
  const box = h('div', {});
  const here = () => box.isConnected;
  const count = h('span', { class: 'quiet', role: 'status' });
  const list = h('div', { class: 'found-list' });
  const foot = h('div', { class: 'list-foot' });
  const aside = h('p', { class: 'quiet' });

  const card = (item) => foundCard(item, {
    // What the reader does to a card is shown on that card; the list is not fetched again
    // under their finger. Suggestions catch up on "Refresh" or at the next visit.
    added: () => { l.stale = false; l.fetched = Math.max(0, l.fetched - 1); if (view === 'browse') { l.total = Math.max(0, l.total - 1); l.inLibrary = (l.inLibrary ?? 0) + 1; drawCount(); } },
    steered: () => { l.steered = true; drawCount(); loadSteering(); },
    hidden: (it) => { l.items = l.items.filter((x) => x !== it); l.total = Math.max(0, l.total - 1); l.fetched = Math.max(0, l.fetched - 1); if (!l.items.length) drawList(); else drawCount(); loadSteering(); near(); },
  });

  function drawCount() {
    fill(count, !l.loaded ? '' : view === 'you' ? plural(l.total, 'suggestion') : plural(l.total, 'unhoarded fic', 'unhoarded fics'),
      view === 'you' && l.steered && h('button', { class: 'quiet-button refresh', onclick: reload }, 'Refresh suggestions'));
  }
  function drawFoot() {
    fill(foot,
      // A list that could not be fetched says so and waits to be asked: it never tries again by itself.
      l.failed ? [h('p', { class: 'quiet', role: 'alert' }, `${l.loaded ? 'Could not load more' : 'Could not load this list'}: ${l.failed}`), h('button', { class: 'button', onclick: () => { l.failed = null; drawFoot(); if (l.loaded) more(); else reload(); } }, 'Try again')]
        : !l.loaded ? h('p', { class: 'quiet' }, 'Looking…')
          : l.done ? (l.items.length > PAGE ? h('p', { class: 'quiet' }, 'That is all of them.') : null)
            : h('p', { class: 'quiet' }, 'Loading more…'));
  }
  function drawList() {
    const empty = view === 'you'
      ? (state.entries.length
          ? `Nothing to suggest yet. Suggestions are chosen from fics this server has seen (${plural(l.catalogue ?? 0, 'fic', 'fics')} so far) that share something with your shelves. It learns about more fics as you browse with the browser script.`
          : 'Hoard a few fics you like first: suggestions are built from your shelves.')
      : (b.q || b.fandom || b.complete ? 'Nothing unhoarded matches.' : l.inLibrary ? 'Nothing left unhoarded: you have everything this server has seen.' : 'This server has not seen any fics yet.');
    fill(list, l.items.length ? l.items.map(card) : l.loaded ? h('p', { class: 'quiet' }, empty) : null);
    drawCount();
    drawFoot();
    if (view === 'browse') {
      fill(aside, b.q ? ['Not here? Search for it on ',
        h('a', { href: `https://archiveofourown.org/works/search?work_search[query]=${encodeURIComponent(b.q)}`, target: '_blank', rel: 'noopener noreferrer' }, 'Archive of Our Own'), ' or ',
        h('a', { href: `https://www.fanfiction.net/search/?keywords=${encodeURIComponent(b.q)}&type=fic`, target: '_blank', rel: 'noopener noreferrer' }, 'FanFiction.Net'), '.'] : null);
      const narrowed = b.q || b.fandom || b.complete;
      if (narrowed && l.inLibrary) aside.prepend(h('span', {}, `${plural(l.inLibrary, 'match', 'matches')} already hoarded: `,
        h('a', { href: '/hoard', onclick: (ev) => { ev.preventDefault(); state.query = b.q; Object.assign(state.prefs, { shelf: 'all', done: 'all', fandom: '', site: '' }); savePrefs(); go('/hoard'); } }, 'see your hoard'), '. '));
      aside.hidden = !(b.q || (narrowed && l.inLibrary));
    }
  }
  /** Start the list again (first visit, a changed filter, "Refresh"). What is shown stays until the answer arrives. */
  async function reload() {
    list.setAttribute('aria-busy', 'true');
    l.failed = null;
    try {
      if ((await fetchPage(view, true)) === false) return;
    } catch (e) {
      // Not "loaded": an empty list here would read as "there is nothing", which is not known.
      Object.assign(l, { stale: false, failed: e.message });
      list.removeAttribute('aria-busy');
      if (here()) drawFoot();
      return;
    }
    if (!here()) {
      if (location.pathname === (view === 'you' ? '/discover' : '/discover/browse')) render();
      return;
    }
    list.removeAttribute('aria-busy');
    drawList();
    near();
  }
  /** Add the next page to the end of the list. */
  async function more() {
    if (l.loading || l.done || l.failed) return;
    try {
      const added = await fetchPage(view, false);
      if (added === false || !here()) return;
      list.append(...added.map(card));
    } catch (e) {
      l.failed = e.message;
      if (here()) drawFoot();
      return;
    }
    drawCount();
    drawFoot();
    near();
  }
  /** Lists keep loading as the reader scrolls: fetch the next page when the end of the list comes near. */
  function near() {
    if (here() && l.loaded && !l.loading && !l.done && !l.failed && foot.getBoundingClientRect().top < window.innerHeight + 600) more();
  }
  d.near = near;

  // --- what steers suggestions (For you) ---
  const summary = h('summary', {});
  const steeringBody = h('div', {});
  function drawSteering() {
    const said = d.signals.length + d.exclusions.length;
    // A list being typed into is not rebuilt under the reader's fingers when an answer arrives.
    const typing = steeringBody.querySelector('#never-tags');
    if (typing && (document.activeElement === typing || typing.value !== d.exclusions.join(', ')) && typing.dataset.for === d.exclusions.join(', ')) return fill(summary, `What steers your suggestions${said ? ` (${plural(said, 'choice')})` : ''}`);
    fill(summary, `What steers your suggestions${said ? ` (${plural(said, 'choice')})` : ''}`);
    const excl = h('input', { id: 'never-tags', placeholder: 'Major Character Death, Unhappy Ending', value: d.exclusions.join(', '), 'data-for': d.exclusions.join(', ') });
    fill(steeringBody,
      h('p', { class: 'sub' }, 'Your shelves and private ratings, plus anything you say here. It only affects what you are shown, never anyone else.'),
      h('form', { class: 'inline', onsubmit: (ev) => { ev.preventDefault(); act(() => api('PUT', '/exclusions', { tags: excl.value.split(',').map((t) => t.trim()).filter(Boolean) }), (out) => { d.exclusions = out.tags; l.stale = true; toast('Saved.'); }); } },
        h('label', { for: 'never-tags' }, 'Never suggest fics with these tags (separate with commas)'), excl, h('button', { class: 'button' }, 'Save')),
      d.signals.length
        ? h('ul', { class: 'plain' }, d.signals.map((f) => h('li', {}, h('span', {}, f.title || f.url, h('div', { class: 'sub' }, [f.signal && SIGNAL_TEXT[f.signal] + (f.aspects.length ? ` (only its ${f.aspects.join(', ')})` : ''), f.hidden && 'Not interested'].filter(Boolean).join(' · '))),
            h('button', { class: 'button', onclick: () => act(() => api('DELETE', signalPath(f)), () => { d.signals = d.signals.filter((x) => x !== f); l.stale = true; const mine = state.entries.find((e) => e.work.site === f.site && e.work.siteWorkId === f.siteWorkId); if (mine) Object.assign(mine, { signal: null, aspects: [] }); toast('Cleared.'); }) }, 'Clear choice'))))
        : h('p', { class: 'sub' }, 'You have not said anything yet. Use "More like this", "Less like this" and "Not interested" on suggestions, or under "Manage" on any fic in your hoard.'),
    );
  }
  async function loadSteering() {
    try {
      const [signals, exclusions] = await Promise.all([api('GET', '/signals'), api('GET', '/exclusions')]);
      Object.assign(d, { signals: signals.signals, exclusions: exclusions.tags });
      if (here()) drawSteering();
    } catch { /* the list still works without it */ }
  }

  // --- filters (Browse): each change refills the list below and nothing else ---
  const fandom = h('select', { 'aria-label': 'Fandom' });
  // One entry per fandom, however many names the sites have for it.
  const drawFandoms = () => fill(fandom, [['', 'Any fandom'], ...d.fandoms.map((x) => [x.key, `${x.fandom} (${x.works})`])].map(([v, text]) => h('option', { value: v, selected: b.fandom === v }, text)));
  let controls = null;
  if (view === 'browse') {
    const search = h('input', { type: 'search', class: 'search', placeholder: 'Title, author, fandom, pairing or tag', 'aria-label': 'Search the catalogue', enterkeyhint: 'search', value: b.q });
    const sort = h('select', { 'aria-label': 'Sort order' }, BROWSE_SORTS.map(([v, text]) => h('option', { value: v, selected: b.sort === v }, text)));
    const complete = h('input', { type: 'checkbox', checked: b.complete });
    let timer = null;
    const apply = () => {
      clearTimeout(timer);
      const next = { q: search.value.trim(), fandom: fandom.value, sort: sort.value, complete: complete.checked };
      if (Object.keys(next).every((k) => next[k] === b[k])) return;
      Object.assign(b, next);
      reload();
    };
    search.addEventListener('input', () => { clearTimeout(timer); timer = setTimeout(apply, 350); });
    for (const el of [fandom, sort, complete]) el.addEventListener('change', apply);
    drawFandoms();
    const tip = (example, means) => h('li', {}, h('code', {}, example), ` ${means}`);
    const tips = h('details', { class: 'tips', open: state.open.has('tips'), ontoggle: (ev) => (ev.target.open ? state.open.add('tips') : state.open.delete('tips')) },
      h('summary', {}, h('span', { class: 'closed' }, 'Show search tips'), h('span', { class: 'opened' }, 'Hide search tips')),
      h('p', { class: 'sub' }, 'Words are looked for in titles, tags, authors and summaries, on every site at once. A fandom, character or pairing is found however its site writes it. To aim a word:'),
      h('ul', { class: 'tips' },
        tip('pairing:hermione/draco', 'a pairing, in either order'),
        tip('character:"luz noceda"', 'a character; quotes keep words together'),
        tip('fandom:"owl house"', 'a fandom'),
        tip('tag:"slow burn" -tag:angst', 'with one tag and without another'),
        tip('author:someone', 'an author'),
        h('li', {}, h('code', {}, 'words>50k'), ' or ', h('code', {}, 'words<5000'), ' by length'),
        tip('complete:yes site:ao3', 'finished fics, from one site'),
      ));
    controls = h('form', { class: 'browse', role: 'search', onsubmit: (ev) => { ev.preventDefault(); apply(); } }, search, tips, fandom, sort, h('label', { class: 'check' }, complete, 'Complete only'));
    if (!d.fandomsLoaded) api('GET', '/discover/fandoms').then((r) => { Object.assign(d, { fandoms: r.fandoms, fandomsLoaded: true }); if (here()) drawFandoms(); }).catch(() => {});
  }

  fill(box,
    h('div', { class: 'heading' },
      h('h2', {}, 'Discover'),
      h('nav', { class: 'tabs', 'aria-label': 'Discover' }, [['/discover', 'For you', 'you'], ['/discover/browse', 'Browse', 'browse']].map(([to, label, v]) =>
        h('a', { href: to, 'aria-current': v === view ? 'page' : null, onclick: (ev) => { ev.preventDefault(); go(to); } }, label)))),
    view === 'you'
      ? h('details', { class: 'steering', open: state.open.has('steering'), ontoggle: (ev) => (ev.target.open ? state.open.add('steering') : state.open.delete('steering')) }, summary, steeringBody)
      : controls,
    h('div', { class: 'heading list-head' }, count),
    aside,
    list,
    foot,
  );
  aside.hidden = true;
  drawList();
  if (view === 'you') {
    drawSteering();
    loadSteering();
  }
  if ((!l.loaded || l.stale) && !l.loading) reload();
  return box;
}
// A browser only sends scroll events while it is drawing the page, which it stops doing for a
// window that is covered; the slow timer catches whatever those events miss.
window.addEventListener('scroll', () => state.discover.near?.(), { passive: true });
window.addEventListener('resize', () => state.discover.near?.(), { passive: true });
setInterval(() => state.discover.near?.(), 1000);

// --- screens ------------------------------------------------------------------------

function homeScreen() {
  const updates = state.entries.filter(hasUpdate).sort(byRecent);
  const next = state.entries.filter((e) => e.status === 'reading' && e.unreadChapters > 0 && !hasUpdate(e)).sort(byRecent);
  // Finished in the last month and nothing said about it yet: ask once, where it will be seen.
  let asked = new Set();
  try {
    asked = new Set(JSON.parse(localStorage.getItem(ASKED_KEY) ?? '[]'));
  } catch { /* a damaged list is an empty one */ }
  const done = state.entries.filter((e) => e.status === 'finished' && !e.signal && e.finishedAt && (daysSince(e.finishedAt) ?? 99) <= 30 && !asked.has(keyOf(e)));
  // Fics with news are shown in the first section, not twice: but they are still being read.
  const newToRead = updates.some((e) => e.status === 'reading' && e.unreadChapters > 0);
  if (!state.entries.length) {
    return h('div', { class: 'empty' },
      h('img', { src: '/icons/icon-192.png', alt: '', width: 96, height: 96 }),
      h('h2', {}, 'Your hoard is empty'),
      h('p', {}, 'Hoard a fic you are reading or want to read. Fic Hoard remembers where you are and tells you when it updates.'),
      h('button', { class: 'button primary', onclick: openAdd }, 'Hoard your first fic'),
      h('p', { class: 'sub' }, window.FicHoardApp ? 'From a browser or another app: use Share on any fic page, and choose "Add to Fic Hoard".' : 'On a phone: install this app from your browser menu, then use Share on any fic page.'),
    );
  }
  return [
    h('section', {},
      h('div', { class: 'heading' }, h('h2', {}, 'New since you last looked'),
        updates.length > 1 && h('button', { class: 'button', onclick: () => act(() => api('POST', '/updates/seen', {}).then(load), () => toast('All marked as seen. The fics stay in your hoard.')) }, 'Mark all as seen')),
      updates.length ? updates.map(storyCard) : h('p', { class: 'quiet' }, 'Nothing new. Fics on your shelves appear here when they get new chapters or are completed.'),
    ),
    h('section', {},
      h('div', { class: 'heading' }, h('h2', {}, 'Continue reading')),
      next.length ? next.map(storyCard) : h('p', { class: 'quiet' }, newToRead ? 'Nothing else in progress: what you are reading is above, with its new chapters. ' : 'You are caught up on everything you are reading. ',
        h('a', { href: '/hoard', onclick: (ev) => { ev.preventDefault(); state.prefs.shelf = 'to_read'; savePrefs(); go('/hoard'); } }, 'Pick something from To read')),
    ),
    done.length > 0 && h('section', {},
      h('div', { class: 'heading' }, h('h2', {}, 'Just finished: want more like it?')),
      h('p', { class: 'quiet' }, 'Your answer shapes what Discover suggests. Only you can see it.'),
      done.map(storyCard),
      // After the cards it is about, and saying what it does: these are not asked about again.
      h('div', { class: 'actions' }, h('button', { class: 'button', onclick: () => { localStorage.setItem(ASKED_KEY, JSON.stringify([...asked, ...done.map(keyOf)].slice(-500))); render(); } }, done.length > 1 ? 'Don\'t ask about these' : 'Don\'t ask about this one')),
    ),
  ];
}

function libraryScreen() {
  const p = state.prefs;
  const all = state.entries;
  const fandoms = [...new Set(all.flatMap((e) => e.work.meta?.fandoms ?? []))].sort((x, y) => x.localeCompare(y));
  const sites = [...new Set(all.map((e) => e.work.site))];
  // A saved filter that no longer matches anything is dropped, not left hiding the library.
  if (p.fandom && !fandoms.includes(p.fandom)) p.fandom = '';
  if (p.site && !sites.includes(p.site)) p.site = '';

  const list = h('div', {});
  const count = h('p', { class: 'quiet', 'aria-live': 'polite' });
  const summary = h('summary', {});
  const reset = h('button', { class: 'button', id: 'clear-filters', onclick: () => { Object.assign(p, { ...defaultPrefs(), shelf: p.shelf, sort: p.sort }); state.query = ''; savePrefs(); render(); } }, 'Clear search and filters');
  const narrowing = h('div', { class: 'heading' }, count, reset);
  const draw = () => {
    const shown = applyFilters(all, p, state.query);
    const active = [p.done !== 'all', p.fandom, p.site].filter(Boolean).length;
    summary.textContent = `Filter and sort${active ? ` (${active} on)` : ''}`;
    const narrowed = active > 0 || state.query.trim() !== '';
    narrowing.hidden = !narrowed;
    const onShelf = all.filter((e) => p.shelf === 'all' || e.status === p.shelf).length;
    count.textContent = narrowed ? `Showing ${shown.length} of ${plural(onShelf, 'fic', 'fics')}` : '';
    fill(list, shown.length
      ? shown.map(storyCard)
      : h('div', { class: 'empty small' }, h('p', {}, narrowed ? 'No fics match your search and filters.' : p.shelf === 'all' ? 'Your hoard is empty. Every dragon starts with one.' : `Nothing on the ${shelfName(p.shelf)} shelf.`),
          !narrowed && h('button', { class: 'button primary', onclick: openAdd }, 'Hoard a fic')));
  };
  const set = (key) => (ev) => { p[key] = ev.target.value; savePrefs(); draw(); };
  const select = (key, label, options) => {
    const id = `filter-${key}`;
    return h('div', { class: 'field' }, h('label', { for: id }, label), h('select', { id, onchange: set(key) }, options.map(([v, text]) => h('option', { value: v, selected: p[key] === v }, text))));
  };
  const chip = (id, label) => h('button', { class: 'chip', id: `shelf-chip-${id}`, 'aria-pressed': String(p.shelf === id), onclick: () => { p.shelf = id; savePrefs(); render(); } },
    label, h('span', { class: 'count' }, id === 'all' ? all.length : all.filter((e) => e.status === id).length));
  draw();

  return [
    h('h2', {}, 'Your hoard'),
    h('div', { class: 'chips', role: 'group', 'aria-label': 'Shelf' }, chip('all', 'All'), SHELVES.map(([id, label]) => chip(id, label))),
    h('input', { type: 'search', class: 'search', id: 'hoard-search', placeholder: 'Title, author, fandom, pairing or tag', 'aria-label': 'Search your hoard', value: state.query, oninput: (ev) => { state.query = ev.target.value; draw(); } }),
    h('details', { class: 'filters', open: state.open.has('filters'), ontoggle: (ev) => (ev.target.open ? state.open.add('filters') : state.open.delete('filters')) }, summary,
      select('done', 'Completion', [['all', 'Complete or not'], ['complete', 'Complete only'], ['wip', 'In progress only']]),
      fandoms.length > 1 && select('fandom', 'Fandom', [['', 'All fandoms'], ...fandoms.map((x) => [x, x])]),
      sites.length > 1 && select('site', 'Site', [['', 'All sites'], ...sites.map((x) => [x, SITE_NAMES[x] ?? x])]),
      select('sort', 'Sort by', SORTS),
    ),
    narrowing,
    list,
  ];
}

function accountScreen() {
  const box = h('div', {});
  // The people who run the server invite freely; others may have a small allowance.
  const left = state.user?.invitesLeft;
  const invitesShown = Boolean(state.user?.admin) || left != null;
  const copy = (text, said) => navigator.clipboard.writeText(text).then(() => toast(said), () => toast('Could not copy. Select it and copy it by hand.', true));
  const draw = ({ tokens, sessions, invites }) => {
    const inviteNote = h('input', { id: 'invite-note', placeholder: 'A friend' });
    const inviteLink = state.newInvite && `${location.origin}/?invite=${encodeURIComponent(state.newInvite.code)}`;
    const name = h('input', { id: 'token-name', placeholder: 'Kobo bridge', required: true });
    const current = h('input', { id: 'pw-current', type: 'password', autocomplete: 'current-password', required: true });
    const next = h('input', { id: 'pw-new', type: 'password', autocomplete: 'new-password', required: true, minLength: 10 });
    const elsewhere = sessions.filter((x) => !x.current).length;
    fill(box,
      h('h2', {}, 'Account'),
      h('section', { class: 'card' },
        h('h3', {}, `Signed in as ${state.user?.username ?? ''}`),
        h('p', { class: 'sub' }, elsewhere ? `Also signed in on ${plural(elsewhere, 'other browser or app', 'other browsers or apps')}. A sign-in nobody uses for 90 days ends by itself.` : 'Signed in here only.'),
        h('div', { class: 'actions' },
          // Signing out works without the server: this browser forgets the session whatever happens to the request.
          h('button', { class: 'button', onclick: () => { const told = api('DELETE', '/sessions/current').then(() => true, () => false); signedOut(); render(); told.then((ok) => toast(ok ? 'Signed out.' : 'Signed out of this browser. The server could not be told: use "Sign out everywhere else" from another sign-in to be sure.', !ok)); } }, 'Sign out'),
          // Offered when there is somewhere else: with nowhere to sign out of, it could only answer "nothing to do".
          elsewhere > 0 && h('button', { class: 'button', onclick: () => act(() => api('DELETE', '/sessions/others'), (r) => toast(r.ended ? `Signed out of ${plural(r.ended, 'other browser')}.` : 'You are not signed in anywhere else.')) }, 'Sign out everywhere else')),
      ),
      state.user?.admin && h('section', { class: 'card' },
        h('h3', {}, 'Running this server'),
        h('p', { class: 'sub' }, 'See who has an account, suspend or delete accounts, and withdraw access someone has given.'),
        h('div', { class: 'actions' }, h('a', { class: 'button', href: '/people', onclick: (ev) => { ev.preventDefault(); go('/people'); } }, 'Manage people')),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Track reading in your browser'),
        h('p', { class: 'sub' }, 'The Fic Hoard browser script marks chapters read as you finish them, and shows your shelves on Archive of Our Own and FanFiction.Net listings, with a button to add any fic.'),
        h('ol', { class: 'steps' },
          h('li', {}, 'Install a userscript manager in your browser, such as Violentmonkey or Tampermonkey.',
            // Chrome runs no userscript until the reader has said the manager may. Nothing in the panel can say so: the script is not running.
            h('div', { class: 'sub' }, 'In Chrome it also needs your permission to run scripts: on Chrome\'s Extensions page, open the manager\'s Details and turn on "Allow User Scripts".')),
          h('li', {}, h('a', { href: SCRIPT_URL, target: '_blank', rel: 'noopener noreferrer' }, 'Install the Fic Hoard script'), '.'),
          h('li', {}, 'Create a connection code here, open any fic page, choose Connect in the Fic Hoard panel, and paste it.'),
        ),
        state.newCode && h('div', { class: 'notice' }, 'Your connection code. It is not shown again.', h('div', { class: 'token' }, state.newCode),
          navigator.clipboard && h('button', { class: 'button primary', onclick: () => copy(state.newCode, 'Code copied.') }, 'Copy code')),
        h('div', { class: 'actions' }, h('button', { class: state.newCode ? 'button' : 'button primary', onclick: () => act(() => api('POST', '/tokens', { name: 'Browser script' }), (r) => { state.newCode = connectionCode(r.token); }) }, state.newCode ? 'Create another code' : 'Create connection code')),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Devices and bridges'),
        h('p', { class: 'sub' }, 'A device token is a long password made for one device or program, such as an e-reader bridge, so that it can report your reading. It works in your hoard only: it cannot change your account. Each can be removed without affecting the others.'),
        state.newToken && h('div', { class: 'notice' }, `Copy the token for "${state.newToken.name}" now. It is not shown again.`, h('div', { class: 'token' }, state.newToken.token),
          navigator.clipboard && h('button', { class: 'button primary', onclick: () => copy(state.newToken.token, 'Token copied.') }, 'Copy token')),
        h('form', { class: 'inline', onsubmit: (ev) => { ev.preventDefault(); act(() => api('POST', '/tokens', { name: name.value }), (r) => { state.newToken = { name: r.name, token: r.token }; }); } },
          h('label', { for: 'token-name' }, 'Name for a new token'), name, h('button', { class: 'button primary' }, 'Create token')),
        tokens.length ? h('ul', { class: 'plain' }, tokens.map((t) => h('li', {}, h('span', {}, t.name, h('div', { class: 'sub' }, t.lastUsedAt ? `Last used ${longDay(t.lastUsedAt)}` : 'Never used')),
          h('button', { class: 'button danger', 'aria-label': `Remove the token ${t.name}`, onclick: () => confirm(`Remove the token "${t.name}"? The device using it will stop syncing.`) && act(() => api('DELETE', `/tokens/${t.id}`), () => toast('Token removed.')) }, 'Remove token')))) : null,
      ),
      invitesShown && h('section', { class: 'card' },
        h('h3', {}, 'Invite people'),
        h('p', { class: 'sub' }, state.signup === 'invite' ? 'This server takes new accounts by invite only. Each invite works once.' : 'Invites are only needed while sign-up is by invite. Right now sign-up is ' + state.signup + '.',
          left != null && (left > 0 ? ` You can make ${plural(left, 'more invite')}.` : ' You have used all your invites. Withdrawing one nobody has used gives it back.'),
          ' You answer for the people you invite: if you are removed for misuse, they can be too.'),
        state.newInvite && h('div', { class: 'notice' }, 'Send this link. It is not shown again.',
          h('div', { class: 'token' }, inviteLink),
          h('div', { class: 'sub' }, `Or the code by itself: ${state.newInvite.code}`),
          navigator.clipboard && h('button', { class: 'button primary', onclick: () => copy(inviteLink, 'Link copied.') }, 'Copy link')),
        (state.user?.admin || left > 0) && h('form', { class: 'inline', onsubmit: (ev) => { ev.preventDefault(); act(() => api('POST', '/invites', { note: inviteNote.value.trim() || undefined }), (r) => { state.newInvite = r; }); } },
          h('label', { for: 'invite-note' }, 'New invite: who is it for? (optional)'), inviteNote, h('button', { class: 'button primary' }, 'Create invite'),
          h('span', { class: 'sub' }, 'A reminder for you. The people who run this server can see it too.')),
        invites.length ? h('ul', { class: 'plain' }, invites.map((i) => h('li', {}, h('span', {}, i.note || 'No note', h('div', { class: 'sub' }, `${i.used ? (i.usedBy ? `Used by ${i.usedBy}` : 'Used') : 'Not used yet'} · made `, h('span', { class: 'nowrap' }, longDay(i.createdAt)), state.user?.admin && i.by && i.by !== state.user.username ? ` by ${i.by}` : '')),
          !i.used && h('button', { class: 'button danger', 'aria-label': `Withdraw the invite ${i.note || 'with no note'}`, onclick: () => confirm('Withdraw this invite? A link already sent stops working.') && act(() => api('DELETE', `/invites/${i.id}`), () => toast('Invite withdrawn.')) }, 'Withdraw invite')))) : null,
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Change password'),
        h('form', { class: 'inline', onsubmit: (ev) => { ev.preventDefault(); act(() => api('POST', '/account/password', { current: current.value, password: next.value }), (r) => toast(`Password changed.${r.ended ? ` Signed out of ${plural(r.ended, 'other browser')}.` : ''}`)); } },
          h('label', { for: 'pw-current' }, 'Current password'), current,
          h('label', { for: 'pw-new' }, 'New password (10 or more characters)'), next,
          h('span', { class: 'sub' }, 'Every other browser signed in to your account is signed out. Device tokens keep working.'),
          h('button', { class: 'button' }, 'Change password')),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Your data'),
        h('p', { class: 'sub' }, window.FicHoardApp ? 'Everything this server holds about you, as one file. To download it, open your server in a browser: the app cannot save files.' : 'Everything this server holds about you, as one file.'),
        h('div', { class: 'actions' },
          h('a', { class: 'button', href: '/import', onclick: (ev) => { ev.preventDefault(); go('/import'); } }, 'Import fics'),
          !window.FicHoardApp && h('button', { class: 'button', onclick: () => act(() => api('GET', '/account/export'), download) }, 'Download my data'),
          h('a', { class: 'button', href: '/privacy', onclick: (ev) => { ev.preventDefault(); go('/privacy'); } }, 'Read the privacy page'),
        ),
      ),
      // Inside the Android app: which server it is using, and the way to point it at another.
      window.FicHoardApp && h('section', { class: 'card' },
        h('h3', {}, 'This app'),
        h('p', { class: 'sub' }, `Fic Hoard for Android ${window.FicHoardApp.version()}, connected to ${window.FicHoardApp.server()}.`),
        window.FicHoardApp.session && h('p', { class: 'sub' }, 'Fics open inside the app as their text alone, in colours and type you choose, and your place is kept as you read. The text goes from its site to your screen and nowhere else. Your sign-in for a fic site stays between you and that site: Fic Hoard never sees it. Fic Hoard is unofficial: it is not connected to Archive of Our Own or FanFiction.Net.'),
        h('div', { class: 'actions' }, h('button', { class: 'button', onclick: () => confirm('Disconnect this app from this server and choose another? Your account here is not affected.') && window.FicHoardApp.changeServer() }, 'Use a different server')),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Delete account'),
        h('p', { class: 'sub' }, state.user?.admin ? 'Your account helps run this server, so it cannot be deleted here: take it off the server\'s admin list first.' : 'Removes your account, hoard and reading log from this server. This cannot be undone.'),
        !state.user?.admin && h('div', { class: 'actions' }, h('button', { class: 'button danger', onclick: openDelete }, 'Delete my account')),
      ),
    );
  };
  const refresh = async () => {
    try {
      const [t, i] = await Promise.all([api('GET', '/tokens'), invitesShown ? api('GET', '/invites') : { invites: [] }]);
      state.account = { tokens: t.tokens, sessions: t.sessions ?? [], invites: i.invites };
    } catch (e) {
      if (!box.isConnected || !state.user) return;
      // Nothing to show yet: say why, and offer the way on (and the way out).
      if (!state.account) {
        fill(box, h('h2', {}, 'Account'), h('div', { class: 'notice err', role: 'alert' }, h('span', {}, `Could not load your account: ${e.message}`), h('button', { class: 'button', onclick: () => { fill(box, h('h2', {}, 'Account'), h('p', { class: 'quiet' }, 'Looking…')); refresh(); } }, 'Try again')),
          h('div', { class: 'actions' }, h('button', { class: 'button', onclick: () => { signedOut(); render(); } }, 'Sign out of this browser')));
      }
      return;
    }
    if (box.isConnected) keepingFocus(box, () => draw(state.account));
  };
  // What was last known is shown at once, so the screen does not collapse and jump while it asks again.
  if (state.account) draw(state.account);
  else fill(box, h('h2', {}, 'Account'), h('p', { class: 'quiet' }, 'Looking…'));
  refresh();
  return box;
}

/** Deleting an account asks for the password in a field a password manager can fill, and that hides what is typed. */
function openDelete() {
  const pw = h('input', { id: 'delete-pw', type: 'password', autocomplete: 'current-password', required: true });
  const problem = h('div', { class: 'notice err', role: 'alert', hidden: true });
  const dialog = h('dialog', { 'aria-labelledby': 'delete-title', onclose: () => dialog.remove() },
    h('form', {
      onsubmit: async (ev) => {
        ev.preventDefault();
        try {
          await api('DELETE', '/account', { password: pw.value });
          dialog.close();
          signedOut();
          render();
          toast('Your account has been deleted.');
        } catch (e) {
          problem.textContent = e.message;
          problem.hidden = false;
        }
      },
    },
      h('h2', { id: 'delete-title' }, 'Delete your account?'),
      h('p', { class: 'sub' }, 'Your account, hoard and reading log are removed from this server. This cannot be undone.'),
      h('div', { class: 'field column' }, h('label', { for: 'delete-pw' }, 'Your password'), pw),
      problem,
      h('div', { class: 'actions end' }, h('button', { class: 'button', type: 'button', onclick: () => dialog.close() }, 'Cancel'), h('button', { class: 'button danger' }, 'Delete my account')),
    ),
  );
  document.body.append(dialog);
  dialog.showModal();
  pw.focus();
}

function peopleScreen() {
  const box = h('div', {}, h('h2', {}, 'People on this server'), h('p', { class: 'quiet' }, 'Looking…'));
  const draw = (people) => {
    const path = (p) => `/admin/people/${encodeURIComponent(p.username)}`;
    const doIt = (question, request, said) => confirm(question) && act(request, (r) => toast(said(r)));
    fill(box,
      h('h2', {}, 'People on this server'),
      h('p', { class: 'quiet' }, `${plural(people.length, 'account')}. You see account facts only: never anyone's hoard, ratings or notes.`),
      people.map((p) => {
        const mine = p.username === state.user.username;
        return h('section', { class: 'card' },
          h('h3', {}, p.username, mine && h('span', { class: 'badge' }, 'You'), p.admin && !mine && h('span', { class: 'badge' }, 'Runs this server'), p.suspended && h('span', { class: 'badge warn' }, 'Suspended')),
          h('div', { class: 'sub' }, [`Joined ${longDay(p.createdAt)}`, p.lastActiveAt ? `last active ${longDate(p.lastActiveAt)}` : 'not active yet',
            p.invitedBy && `invited by ${p.invitedBy}`, p.invited > 0 && `has invited ${plural(p.invited, 'person', 'people')}, directly or through them`].filter(Boolean).join(' · ')),
          !mine && !p.admin && h('details', { open: state.open.has(`person-${p.username}`), ontoggle: (ev) => (ev.target.open ? state.open.add(`person-${p.username}`) : state.open.delete(`person-${p.username}`)) },
            h('summary', {}, `Manage ${p.username}`),
            h('div', { class: 'actions' },
              h('button', { class: 'button', onclick: () => doIt(`Sign ${p.username} out of every browser and device? They can sign in again with their password.`, () => api('POST', `${path(p)}/sign-out`), (r) => `Signed ${p.username} out of ${plural(r.ended, 'place')}.`) }, `Sign ${p.username} out everywhere`),
              p.suspended
                ? h('button', { class: 'button', onclick: () => act(() => api('POST', `${path(p)}/suspend`, { suspended: false }), () => toast(`${p.username} can sign in again.`)) }, `Lift ${p.username}'s suspension`)
                : h('button', { class: 'button', onclick: () => doIt(`Suspend ${p.username}? They are signed out everywhere and cannot sign in until you lift it. Invites they have not handed out are withdrawn. Nothing else of theirs is deleted.`, () => api('POST', `${path(p)}/suspend`, {}), () => `${p.username} is suspended.`) }, `Suspend ${p.username}`),
            ),
            h('div', { class: 'actions' },
              h('button', { class: 'button danger', onclick: () => doIt(`Delete ${p.username}'s account? Their hoard, reading log and unused invites are erased. This cannot be undone.`, () => api('DELETE', path(p)), () => `${p.username} has been deleted.`) }, `Delete ${p.username}'s account`),
              p.invited > 0 && h('button', { class: 'button danger', onclick: () => doIt(`Delete ${p.username} AND the ${plural(p.invited, 'person', 'people')} they invited (directly or through others)? All of their data is erased. This cannot be undone.`, () => api('DELETE', `${path(p)}?invited=1`), (r) => `Deleted ${r.deleted.join(', ')}.`) }, `Delete ${p.username} and the ${plural(p.invited, 'person', 'people')} they invited`),
            ),
          ),
        );
      }),
    );
  };
  const refresh = async () => {
    try {
      state.people = (await api('GET', '/admin/people')).people;
    } catch (e) {
      if (box.isConnected && !state.people) fill(box, h('h2', {}, 'People on this server'), h('div', { class: 'notice err', role: 'alert' }, h('span', {}, `Could not load the list: ${e.message}`), h('button', { class: 'button', onclick: refresh }, 'Try again')));
      return;
    }
    if (box.isConnected) keepingFocus(box, () => draw(state.people));
  };
  if (state.people) draw(state.people);
  refresh();
  return box;
}

function download(data) {
  const a = h('a', { href: URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' })), download: 'fic-hoard-export.json' });
  document.body.append(a);
  a.click();
  // Not at once: some browsers have not begun the download by the time the next line runs.
  setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 60_000);
  toast('Download started.');
}

// --- importing: bringing a reading list from somewhere else ----------------------------------

const importing = { text: '', file: null, found: null, shelf: 'to_read', done: null, ao3: localStorage.getItem('fichoard.ao3name') ?? '' };

/**
 * The fics in a piece of text. A Fic Hoard export brings shelves, chapters reached, ratings and
 * notes with it; anything else is searched for links, whatever it is (a list, a spreadsheet,
 * a browser's bookmarks, another tracker's backup).
 */
function worksIn(text) {
  try {
    const data = JSON.parse(text);
    if (Array.isArray(data?.library) && data.library.length && data.library.every((e) => e?.work?.site && e?.work?.siteWorkId)) {
      return {
        kind: 'export',
        works: data.library.map((e) => ({ work: { site: e.work.site, siteWorkId: e.work.siteWorkId }, status: e.status, chapter: e.lastChapter || undefined, rating: e.rating ?? undefined, note: e.note ?? undefined, meta: e.work.meta ?? undefined })),
      };
    }
  } catch { /* not such a file: look for links */ }
  const links = [...new Set(text.match(/https?:\/\/[^\s"'<>\\)\]},]+/g) ?? [])];
  return { kind: 'links', works: links.slice(0, IMPORT_MOST).map((url) => ({ work: { url } })), over: Math.max(0, links.length - IMPORT_MOST) };
}
const IMPORT_MOST = 10_000;

/** Send the works to the server in pieces it accepts, and add up what it answers. */
async function importWorks(found, extra) {
  const size = found.kind === 'export' ? 25 : 500;
  const sum = { new: new Set(), have: new Set(), added: 0, unsupportedCount: 0, unsupported: [] };
  for (let i = 0; i < found.works.length; i += size) {
    const r = await api('POST', '/library/import', { works: found.works.slice(i, i + size), ...extra });
    for (const k of r.new ?? []) sum.new.add(k);
    for (const k of r.have ?? []) sum.have.add(k);
    sum.added += r.added ?? 0;
    sum.unsupportedCount += r.unsupportedCount;
    sum.unsupported.push(...r.unsupported);
  }
  return sum;
}

function importScreen() {
  const m = importing;
  const text = h('textarea', { id: 'import-text', rows: 6, placeholder: 'https://archiveofourown.org/works/…\nhttps://www.fanfiction.net/s/…', spellcheck: false, autocapitalize: 'none', value: m.text,
    oninput: (ev) => { m.text = ev.target.value; m.file = null; if (m.found || m.done) { m.found = null; m.done = null; render(); } } });
  const check = () => act(async () => {
    const found = worksIn(m.text);
    m.done = null;
    m.found = found.works.length ? { ...found, ...(await importWorks(found, { dryRun: true })) } : { ...found, new: new Set(), have: new Set(), unsupportedCount: 0, unsupported: [] };
  });
  const choose = h('input', { type: 'file', id: 'import-file', accept: '.txt,.csv,.tsv,.html,.htm,.json,.md,text/*,application/json',
    onchange: async (ev) => {
      const file = ev.target.files?.[0];
      if (!file) return;
      if (file.size > 30_000_000) return toast('That file is too large to look through here (over 30 MB).', true);
      m.text = await file.text();
      m.file = file.name;
      await check();
    } });
  const f = m.found;
  const shelf = h('select', { id: 'import-shelf', onchange: (ev) => { m.shelf = ev.target.value; } }, SHELVES.map(([v, , long]) => h('option', { value: v, selected: v === m.shelf }, long)));
  const bring = () => act(async () => {
    const r = await importWorks(f, f.kind === 'export' ? {} : { status: m.shelf });
    await load();
    m.done = { added: r.added, shelf: f.kind === 'export' ? null : m.shelf };
    m.found = null;
    m.text = '';
    m.file = null;
  });
  return [
    h('h2', {}, 'Import fics'),
    h('p', {}, 'Bring the fics you keep track of somewhere else into your hoard. An import only adds: a fic already in your hoard is left exactly as it is.'),
    h('section', { class: 'card' },
      h('h3', {}, 'From a list or a file'),
      h('p', { class: 'sub' }, 'Paste anything with links to fics in it: a list, rows from a spreadsheet, a page of bookmarks. Or choose a file: bookmarks exported from a browser, a spreadsheet saved as CSV, another tracker\'s backup, or a Fic Hoard export. Fic Hoard picks the fic links out of it here, in your browser. Only those links are sent to your server.'),
      h('div', { class: 'field column' }, h('label', { for: 'import-text' }, m.file ? `Links to fics (from ${m.file})` : 'Links to fics'), text),
      !window.FicHoardApp && h('div', { class: 'field column' }, h('label', { for: 'import-file' }, 'Or a file'), choose),
      window.FicHoardApp && h('p', { class: 'sub' }, 'To import from a file, open your server in a browser: the app cannot open files.'),
      !f && h('div', { class: 'actions' }, h('button', { class: 'button primary', onclick: () => (m.text.trim() ? check() : toast('Paste some links first, or choose a file.', true)) }, 'Check the list')),
      f && h('div', { class: 'notice', role: 'status' },
        f.new.size + f.have.size === 0
          ? h('p', {}, f.unsupportedCount ? `No fics found. None of the ${plural(f.unsupportedCount, 'link')} in it is a fic on Archive of Our Own or FanFiction.Net.` : 'No links found in that.')
          : [
            h('p', {}, h('strong', {}, `${plural(f.new.size, 'fic')} to import.`),
              f.have.size ? ` ${plural(f.have.size, 'more is', 'more are')} already in your hoard and will not be touched.` : '',
              f.unsupportedCount ? ` ${plural(f.unsupportedCount, 'other link is', 'other links are')} not a fic on Archive of Our Own or FanFiction.Net, and will be left out.` : '',
              f.over ? ` Only the first ${fmt(IMPORT_MOST)} links were looked at.` : ''),
            f.kind === 'export' && h('p', { class: 'sub' }, 'This is a Fic Hoard export: each fic comes with its shelf, the chapter you reached, your rating and your note.'),
          ],
        f.new.size > 0 && f.kind !== 'export' && h('div', { class: 'field column' }, h('label', { for: 'import-shelf' }, 'Put them on'), shelf),
        f.new.size > 0 && h('div', { class: 'actions' }, h('button', { class: 'button primary', onclick: bring }, `Import ${plural(f.new.size, 'fic')}`)),
      ),
      m.done && h('div', { class: 'notice', role: 'status' },
        h('p', {}, h('strong', {}, `${plural(m.done.added, 'fic')} imported${m.done.shelf ? ` onto ${shelfName(m.done.shelf)}` : ''}.`), ' Titles and details appear as each fic\'s page is opened with the browser script or in the app, or when someone else on this server has it.'),
        h('div', { class: 'actions' }, h('a', { class: 'button', href: '/hoard', onclick: (ev) => { ev.preventDefault(); go('/hoard'); } }, 'Go to your hoard')),
      ),
    ),
    ao3Card(),
  ];
}

/**
 * Archive of Our Own has no export, and no address for "my own lists" that works without the
 * reader's name there. So: the reader's own list pages, opened by them, where the browser script
 * (or the app's reader) offers to hoard the whole page.
 */
function ao3Card() {
  const m = importing;
  const name = m.ao3.trim();
  const at = (rest) => `https://archiveofourown.org/users/${encodeURIComponent(name)}/${rest}`;
  const list = (label, href, text) => h('li', {}, h('span', {}, h('a', { href, target: '_blank', rel: 'noopener noreferrer' }, label), h('div', { class: 'sub' }, text)));
  return h('section', { class: 'card' },
    h('h3', {}, 'From your Archive of Our Own account'),
    h('p', { class: 'sub' }, 'Archive of Our Own cannot export your lists, so Fic Hoard reads them where you can see them. Open one of your lists below, signed in there as usual, in a browser with the Fic Hoard browser script', window.FicHoardApp ? ' or here in the app' : ' or in the Fic Hoard app', '. On each page, press "Hoard all" in the Fic Hoard panel and choose a shelf, then go on to the next page. Fic Hoard never signs in for you and never sees your password.'),
    h('div', { class: 'field column' }, h('label', { for: 'import-ao3' }, 'Your name on Archive of Our Own'),
      h('input', { type: 'text', id: 'import-ao3', value: m.ao3, autocapitalize: 'none', autocomplete: 'off', spellcheck: false, maxlength: 60,
        onchange: (ev) => { m.ao3 = ev.target.value; localStorage.setItem('fichoard.ao3name', m.ao3.trim()); render(); } }),
      h('span', { class: 'sub' }, 'Only used to make the links below. It is kept in this browser, not on the server.')),
    name
      ? h('ul', { class: 'plain' },
        list('Open your Marked for Later', at('readings?show=to-read'), 'Fics you set aside. "To read" is the shelf for these.'),
        list('Open your History', at('readings'), 'Every fic you have opened there. Archive of Our Own does not record how far you read, so choose the shelf that fits most of a page.'),
        list('Open your Bookmarks', at('bookmarks'), 'Fics you bookmarked, private bookmarks included.'))
      : h('p', { class: 'sub' }, 'Type your name there to get the links to your lists.'),
  );
}

function privacyScreen() {
  const item = (label, text) => h('li', {}, h('span', {}, h('strong', {}, label), h('div', { class: 'sub' }, text)));
  return [
    h('h2', {}, 'Privacy'),
    h('p', {}, 'This page describes what this Fic Hoard server keeps about you. It keeps as little as the features need.'),
    h('section', { class: 'card' }, h('h3', {}, 'What is kept'),
      h('ul', { class: 'plain' },
        item('Your account', 'A username and a scrambled form of your password that cannot be turned back into the password. An email address only if you choose to give one. Who invited you, if you joined by invite.'),
        item('Invites you make', 'When you made each one, the reminder you wrote on it if any, and who used it.'),
        item('Your hoard', 'For each fic on your shelves: its shelf, the chapter you have reached, the dates you added, started and finished it, and your own rating and note.'),
        item('Your reading log', 'When your position in a fic moved, and which app or device reported it.'),
        item('What steers your suggestions', 'Each "more like this", "less like this" and "not interested" you have chosen, and your list of tags never to suggest.'),
        item('Device tokens', 'The names you gave them and when each was last used.'),
      )),
    h('section', { class: 'card' }, h('h3', {}, 'What is never kept'),
      h('ul', { class: 'plain' },
        item('Fic text', 'No chapters and no author notes. Only what describes a fic: its title, authors, tags, counts and dates, and the author\'s own summary, with a link back to the site.'),
        item('Passwords for other sites', 'This server never asks for or sees your sign-in for any fic site.'),
        item('Tracking', 'No adverts, no analytics, no third-party scripts. Fic Hoard uses your network address briefly to limit sign-in attempts and does not store it. The web server it runs behind may keep its own logs: that is up to whoever runs this server.'),
      )),
    h('section', { class: 'card' }, h('h3', {}, 'Who can see it'),
      h('p', {}, 'Only you. Your hoard, ratings and notes are private. Nothing is sold or shared. Details about fics themselves (title, tags, chapter counts) go into a catalogue shared by everyone on this server, without any link to who reads them.')),
    h('section', { class: 'card' }, h('h3', {}, 'What the people running this server can see and do'),
      h('p', {}, 'Their screen shows your username, when you joined and were last active, who invited you, and the invites you have made with the reminders you wrote on them. It does not show your hoard, ratings or notes. They can sign you out, suspend your account, or delete it with everything in it.'),
      h('p', {}, 'Whoever runs a server also controls the computer it is on. Use a server run by someone you trust, or run your own.')),
    h('section', { class: 'card' }, h('h3', {}, 'Your controls'),
      h('p', {}, 'On the Account screen you can change your password, sign out everywhere else, download everything held about you, and delete your account, which removes your hoard and reading log from this server.')),
    state.contact && h('section', { class: 'card' }, h('h3', {}, 'Contact'), h('p', {}, 'The person running this server can be reached at: ',
      /^(https:\/\/|mailto:)/.test(state.contact) ? h('a', { href: state.contact, target: '_blank', rel: 'noopener noreferrer' }, state.contact.replace(/^mailto:/, '')) : state.contact)),
    h('p', { class: 'sub' }, 'Fic Hoard is free, open-source software. Each server is run independently.'),
  ];
}

function authScreen() {
  // An invite link (/?invite=CODE) opens straight on "Create account" with the code filled in.
  const invited = new URLSearchParams(location.search).get('invite') ?? '';
  let mode = invited && state.signup !== 'closed' ? 'up' : 'in';
  // What has been typed survives a refused attempt and switching between the two forms.
  const typed = { username: '', password: '', invite: invited };
  const keep = (key) => (ev) => { typed[key] = ev.target.value; };
  const box = h('div', { class: 'auth' });
  const draw = () => {
    const user = h('input', { id: 'auth-username', name: 'username', autocomplete: 'username', required: true, autocapitalize: 'none', value: typed.username, oninput: keep('username') });
    const pass = h('input', { id: 'auth-password', name: 'password', type: 'password', autocomplete: mode === 'in' ? 'current-password' : 'new-password', required: true, value: typed.password, oninput: keep('password') });
    const invite = mode === 'up' && state.signup === 'invite' ? h('input', { id: 'auth-invite', name: 'invite', required: true, autocapitalize: 'none', autocomplete: 'off', value: typed.invite, oninput: keep('invite') }) : null;
    const button = h('button', { class: 'button primary' }, mode === 'in' ? 'Sign in' : 'Create account');
    const submit = async (ev) => {
      ev.preventDefault();
      if (button.disabled) return;
      button.disabled = true;
      try {
        state.error = null;
        const r = await api('POST', mode === 'in' ? '/sessions' : '/accounts', { username: user.value, password: pass.value, ...(invite ? { invite: invite.value } : {}) });
        state.token = r.token;
        localStorage.setItem(TOKEN_KEY, r.token);
        await start();
      } catch (e) {
        state.error = e.message;
        draw();
      }
    };
    const labelled = (input, text) => input && h('div', { class: 'field column' }, h('label', { for: input.id }, text), input);
    fill(box,
      h('img', { src: '/icons/icon-192.png', alt: '' }),
      h('h1', {}, 'Fic Hoard'),
      h('p', {}, 'Keep track of the fics you are reading.'),
      invited && mode === 'up' && h('p', { class: 'welcome' }, 'You have been invited. Choose a username and password to start.'),
      h('form', { onsubmit: submit }, labelled(user, 'Username'), labelled(pass, mode === 'in' ? 'Password' : 'Password (10 or more characters)'), labelled(invite, 'Invite code'),
        // Beside the button that was pressed, and under the fields it is about.
        state.error && h('div', { class: 'notice err', role: 'alert' }, state.error), button),
      mode === 'up' && state.signup === 'invite' && !invited && h('p', { class: 'sub' }, 'This server is invite-only for now.'),
      state.signup === 'closed' && h('p', { class: 'sub' }, 'This server is not taking new accounts. To get one, ask the person who runs it.'),
      state.signup !== 'closed' && h('button', { class: 'linklike', type: 'button', onclick: () => { mode = mode === 'in' ? 'up' : 'in'; state.error = null; draw(); } }, mode === 'in' ? 'New here? Create an account' : 'Have an account? Sign in'),
      h('a', { class: 'linklike', href: '/privacy', onclick: (ev) => { ev.preventDefault(); go('/privacy'); } }, 'Read the privacy page'),
    );
  };
  draw();
  return box;
}

// --- adding a fic --------------------------------------------------------------------

let addDialog = null;
function openAdd() {
  // Plain text, not "url": a share sheet often pastes a title with the link somewhere in it.
  const link = h('input', { type: 'text', id: 'add-link', placeholder: 'https://archiveofourown.org/works/…', required: true, inputmode: 'url', autocapitalize: 'none', autocomplete: 'off', spellcheck: false });
  const shelf = h('select', { id: 'add-shelf' }, SHELVES.slice(0, 3).map(([v, , long]) => h('option', { value: v, selected: v === 'to_read' }, long)));
  const problem = h('div', { class: 'notice err', role: 'alert', hidden: true });
  const close = () => addDialog?.close();
  let adding = false;
  addDialog = h('dialog', { 'aria-labelledby': 'add-title', onclose: () => { addDialog?.remove(); addDialog = null; } },
    h('form', {
      onsubmit: async (ev) => {
        ev.preventDefault();
        if (adding) return;
        adding = true;
        try {
          const url = /https?:\/\/\S+/.exec(link.value)?.[0] ?? link.value.trim();
          // First without a shelf: that adds a new fic and leaves one already hoarded exactly as it is.
          let entry = await api('PUT', '/library', { work: { url } });
          const had = state.entries.some((x) => keyOf(x) === keyOf(entry));
          if (!had && entry.status !== shelf.value) entry = await api('PATCH', entryPath(entry), { status: shelf.value });
          replaceEntry(entry);
          close();
          toast(had ? `Already in your hoard, on ${shelfName(entry.status)}. Nothing was changed.` : `Hoarded: ${shelfName(entry.status)}.`);
          render();
        } catch (e) {
          problem.textContent = e.message;
          problem.hidden = false;
        } finally {
          adding = false;
        }
      },
    },
      h('h2', { id: 'add-title' }, 'Hoard a fic'),
      h('div', { class: 'field column' }, h('label', { for: 'add-link' }, 'Link to the fic'), link,
        h('span', { class: 'sub' }, 'Any page of the fic on Archive of Our Own or FanFiction.Net.')),
      h('div', { class: 'field column' }, h('label', { for: 'add-shelf' }, 'Put it on'), shelf),
      problem,
      h('div', { class: 'actions end' }, h('button', { class: 'button', type: 'button', onclick: close }, 'Cancel'), h('button', { class: 'button primary' }, 'Hoard it')),
      h('p', { class: 'sub' }, 'Many fics to bring from somewhere else? ', h('a', { href: '/import', onclick: (ev) => { ev.preventDefault(); close(); go('/import'); } }, 'Import a list')),
    ),
  );
  document.body.append(addDialog);
  addDialog.showModal();
  link.focus();
}

// --- the frame around every signed-in screen ---------------------------------------------

function frame(path, content) {
  const news = state.entries.filter(hasUpdate).length;
  const tab = (to, label, ico, badge) => h('a', { href: to, 'aria-current': path === to ? 'page' : null, 'aria-label': badge ? `${label}, ${plural(badge, 'fic', 'fics')} with something new` : null, onclick: (ev) => { ev.preventDefault(); go(to); } },
    icon(ico), h('span', {}, label), badge ? h('span', { class: 'dot', title: `${badge} with something new` }, badge) : null);
  return [
    h('header', { class: 'top' },
      h('a', { class: 'brand', href: '/', onclick: (ev) => { ev.preventDefault(); go('/'); } }, h('img', { src: '/icons/icon-48.png', alt: '' }), h('span', {}, 'Fic Hoard')),
      h('nav', { class: 'main', 'aria-label': 'Main' }, tab('/', 'Home', ICONS.home, news), tab('/discover', 'Discover', ICONS.discover), tab('/hoard', 'Hoard', ICONS.library), tab('/account', 'Account', ICONS.account)),
      h('button', { class: 'button add', onclick: openAdd }, icon(ICONS.add), h('span', {}, 'Hoard a fic')),
    ),
    h('main', {},
      state.error && h('div', { class: 'notice err', role: 'alert' }, h('span', {}, state.error), h('button', { class: 'button', onclick: () => { state.error = null; render(); } }, 'Hide this message')),
      content,
    ),
  ];
}

/**
 * Inside the Android app, say who is signed in (or that nobody is), so that the app's own
 * reader can keep the reader's place on fic pages. Told only when it changes.
 */
let toldApp;
function tellApp() {
  const session = state.token && state.user ? state.token : '';
  if (toldApp === session) return;
  toldApp = session;
  try {
    window.FicHoardApp?.session?.(session);
  } catch { /* an older app without a reader */ }
}

/** What has the focus, in words that still find it after the screen is rebuilt. */
function focusMark(within) {
  const el = document.activeElement;
  if (!el || el === document.body || !within.contains(el)) return null;
  if (el.id) return { id: el.id };
  const card = el.closest('[data-work]');
  const scope = card ?? within;
  const all = [...scope.querySelectorAll('a[href], button, input, select, textarea, summary')];
  return { work: card?.dataset.work ?? null, index: all.indexOf(el), text: el.textContent };
}
function refocus(within, mark) {
  if (!mark) return;
  let el = null;
  if (mark.id) el = document.getElementById(mark.id);
  else {
    const scope = mark.work ? [...within.querySelectorAll('[data-work]')].find((c) => c.dataset.work === mark.work) : within;
    const all = scope ? [...scope.querySelectorAll('a[href], button, input, select, textarea, summary')] : [];
    // The same control if it is still there (its label may have changed: "Mark chapter 4 read" is now 5), else its neighbour.
    el = all[mark.index] ?? all.at(-1) ?? scope;
  }
  if (el && el !== document.activeElement) {
    if (!el.matches?.('a[href], button, input, select, textarea, summary')) el.tabIndex = -1;
    el.focus({ preventScroll: true });
  }
}
/** Rebuild part of the screen without losing the reader's place in it: the focus, and any note half typed. */
function keepingFocus(within, redraw) {
  const mark = focusMark(within);
  const typed = new Map([...within.querySelectorAll('[data-work] textarea')].map((t) => [t.closest('[data-work]').dataset.work, t.value]));
  const y = window.scrollY;
  redraw();
  for (const t of within.querySelectorAll('[data-work] textarea')) {
    const was = typed.get(t.closest('[data-work]').dataset.work);
    if (was !== undefined && was !== t.value && was.trim() !== t.value.trim()) t.value = was;
  }
  refocus(within, mark);
  if (window.scrollY !== y) window.scrollTo(0, y);
}

function render() {
  keepingFocus(root, draw);
}

function draw() {
  tellApp();
  // The hoard used to be called the library: old links and bookmarks still arrive.
  if (location.pathname === '/library') history.replaceState(null, '', '/hoard');
  const path = location.pathname;
  state.discover.near = null;
  // Signed in, but the server could not be asked who as: that is not "signed out", and not the moment for a password.
  if (state.token && !state.user && state.unreachable) {
    fill(root, h('div', { class: 'auth' },
      h('img', { src: '/icons/icon-192.png', alt: '' }),
      h('h1', {}, 'Fic Hoard'),
      h('div', { class: 'notice err', role: 'alert' }, `Could not reach your server: ${state.unreachable}`),
      h('button', { class: 'button primary', onclick: (ev) => { ev.target.disabled = true; start(); } }, 'Try again'),
      h('button', { class: 'linklike', type: 'button', onclick: () => { signedOut(); render(); } }, 'Sign out of this browser instead')));
    document.title = 'Fic Hoard';
    return;
  }
  if (!(state.token && state.user)) {
    fill(root, path === '/privacy' ? h('main', { class: 'solo' }, privacyScreen(), h('button', { class: 'button', onclick: () => go('/') }, 'Back to sign in')) : authScreen());
    document.title = 'Fic Hoard';
    return;
  }
  const screens = { '/discover': () => discoverScreen('you'), '/discover/browse': () => discoverScreen('browse'), '/hoard': libraryScreen, '/account': accountScreen, '/import': importScreen, '/privacy': privacyScreen, '/people': peopleScreen };
  const known = path in screens ? path : '/';
  // Privacy, People and Import are reached from Account, so Account stays lit in the navigation.
  // The two halves of Discover share its place in the navigation.
  fill(root, frame(known === '/privacy' || known === '/people' || known === '/import' ? '/account' : known === '/discover/browse' ? '/discover' : known, (screens[known] ?? homeScreen)()));
  document.title = `${{ '/': 'Home', '/discover': 'Discover', '/discover/browse': 'Browse · Discover', '/hoard': 'Your hoard', '/account': 'Account', '/privacy': 'Privacy', '/people': 'People', '/import': 'Import fics' }[known]} · Fic Hoard`;
}

async function start() {
  try {
    const health = await api('GET', '/health');
    state.signup = health.signup ?? 'open';
    state.contact = health.contact ?? null;
  } catch {
    /* offline or server down: the sign-in form still shows */
  }
  if (state.token) {
    try {
      await load();
    } catch (e) {
      // (A session that is over has already been dropped, and the sign-in form says so.)
      if (state.token) state.unreachable = e.message;
      else state.error = e.message;
    }
  }
  // Opened from a phone's share sheet (see manifest share_target). While the server cannot be
  // reached the address is left as it is, so that "Try again" still knows what was shared.
  if (location.pathname === '/share' && !state.unreachable) {
    const url = sharedUrl(new URLSearchParams(location.search));
    history.replaceState(null, '', '/hoard');
    if (url && state.token && state.user) {
      try {
        const entry = await api('PUT', '/library', { work: { url } });
        replaceEntry(entry);
        state.prefs.shelf = entry.status;
        savePrefs();
        toast(`Hoarded: ${shelfName(entry.status)}.`);
      } catch (e) {
        state.error = e.message;
      }
    } else if (url) state.error = 'Sign in, then share the link again.';
  }
  render();
}

window.addEventListener('popstate', render);
// Coming back to the app (from reading a chapter in another tab, or in the Android app's reader):
// what is shown may be behind. Ask again, unless the reader is in the middle of something.
document.addEventListener('visibilitychange', () => {
  if (document.visibilityState !== 'visible' || !state.token || !state.user || Date.now() - loadedAt < 5000) return;
  if (document.querySelector('dialog[open]') || document.activeElement?.matches?.('input, textarea, select')) return;
  const sign = () => JSON.stringify(state.entries.map((e) => [keyOf(e), e.status, e.lastChapter, e.newChapters, e.work.chaptersPosted]));
  const before = sign();
  load().then(() => {
    if (sign() === before) return; // nothing moved: leave the screen alone
    discoverStale();
    render();
  }, () => { /* still showing what it had */ });
});
if ('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js').catch(() => {});
start();
