// Fic Hoard web app. Plain modules, no build step. All text reaches the page
// through textContent, never as HTML: titles and tags come from a shared catalogue.
// Structure and wording follow docs/UX.md.

const API = '/v1';
const TOKEN_KEY = 'fichoard.token';
const PREFS_KEY = 'fichoard.prefs';

/** Shelves, in the order a story usually moves through them: [id, short name, full name]. */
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
const SITE_NAMES = { ao3: 'Archive of Our Own', ffn: 'FanFiction.net' };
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
  toast: null,
  error: null,
  newToken: null,
  newInvite: null,
  newCode: null,
};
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
};

class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

async function api(method, path, body) {
  const res = await fetch(API + path, {
    method,
    headers: { ...(body ? { 'content-type': 'application/json' } : {}), ...(state.token ? { authorization: `Bearer ${state.token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = res.status === 204 ? null : await res.json().catch(() => null);
  if (!res.ok) {
    if (res.status === 401 && state.token && path !== '/sessions') signedOut();
    throw new ApiError(res.status, data?.error?.message ?? `Request failed (${res.status}).`);
  }
  return data;
}

/** A short confirmation that fades by itself. */
function toast(text) {
  const mine = { text };
  state.toast = mine;
  setTimeout(() => {
    if (state.toast === mine) {
      state.toast = null;
      render();
    }
  }, 4000);
}

/** Run an action; on failure show why and leave everything else as it was. */
async function act(fn, done) {
  try {
    state.error = null;
    const out = await fn();
    if (done) await done(out);
  } catch (e) {
    state.error = e.message;
  }
  render();
}

function signedOut() {
  localStorage.removeItem(TOKEN_KEY);
  Object.assign(state, { token: null, user: null, entries: [], newToken: null, newInvite: null, newCode: null, open: new Set() });
}

function go(path) {
  if (location.pathname !== path) history.pushState(null, '', path);
  Object.assign(state, { error: null, newToken: null, newInvite: null, newCode: null });
  render();
  window.scrollTo(0, 0);
}

const fmt = (n) => (n == null ? '?' : n.toLocaleString());
const plural = (n, one, many = `${one}s`) => `${fmt(n)} ${n === 1 ? one : many}`;
const daysSince = (isoDate) => (isoDate ? Math.floor((Date.now() - Date.parse(isoDate)) / 86_400_000) : null);
const longDate = (isoDate) => new Date(`${isoDate}T00:00:00`).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });

/** "2026-03-04" -> "3 days ago". Dates only, so anything inside a day is "today". */
function ago(isoDate) {
  const days = daysSince(isoDate);
  if (days == null || !Number.isFinite(days)) return '';
  if (days <= 0) return 'today';
  if (days === 1) return 'yesterday';
  if (days < 14) return `${days} days ago`;
  if (days < 60) return `${Math.floor(days / 7)} weeks ago`;
  if (days < 730) return `${Math.floor(days / 30.44)} months ago`;
  return `${Math.floor(days / 365.25)} years ago`;
}

/** Find a story link in whatever a share sheet sent (the URL may be inside the text). */
function sharedUrl(params) {
  const direct = params.get('url');
  if (direct) return direct;
  const m = /https?:\/\/\S+/.exec(`${params.get('text') ?? ''} ${params.get('title') ?? ''}`);
  return m ? m[0] : null;
}

// --- data ----------------------------------------------------------------------

async function load() {
  const [account, library] = await Promise.all([api('GET', '/account'), api('GET', '/library')]);
  state.user = account;
  state.entries = library.entries;
}

const keyOf = (e) => `${e.work.site}:${e.work.siteWorkId}`;
const entryPath = (e) => `/library/${e.work.site}/${encodeURIComponent(e.work.siteWorkId)}`;
const refOf = (e) => ({ site: e.work.site, siteWorkId: e.work.siteWorkId });
const hasUpdate = (e) => e.status !== 'dropped' && e.status !== 'finished' && (e.newChapters > 0 || e.newlyComplete);
const byRecent = (a, b) => (b.progressAt ?? b.addedAt).localeCompare(a.progressAt ?? a.addedAt);

function replaceEntry(entry) {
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

// --- a story card -----------------------------------------------------------------

function storyCard(e) {
  const w = e.work;
  const known = w.observedAt !== null;
  const meta = w.meta ?? {};
  const posted = w.chaptersPosted ?? 0;
  const pct = posted ? Math.min(100, Math.round((e.lastChapter / posted) * 100)) : 0;
  // An unfinished story with no update for over a year is flagged, not hidden.
  const stale = !w.complete && (daysSince(w.updatedAt) ?? 0) > 365;
  const setChapter = (chapter, reread = false) => act(() => api('POST', '/progress', { work: refOf(e), chapter, reread, client: 'web' }), replaceEntry);
  const patch = (body, message) => act(() => api('PATCH', entryPath(e), body), (entry) => { replaceEntry(entry); if (message) toast(message); });
  const key = keyOf(e);
  const words = w.words != null ? ` · ${fmt(w.words)} words` : '';

  const position = !known
    ? null
    : e.lastChapter === 0
      ? `Not started · ${plural(posted, 'chapter')}${w.complete ? '' : ' so far'}${words}`
      : e.unreadChapters === 0
        ? `Caught up · chapter ${e.lastChapter} of ${fmt(posted)}${words}`
        : `Chapter ${e.lastChapter} of ${fmt(posted)} · ${plural(e.unreadChapters, 'chapter')} to read${e.unreadWords ? ` (${fmt(e.unreadWords)} words)` : ''}`;

  const note = h('textarea', { placeholder: 'A note only you can see', 'aria-label': 'Private note', value: e.note ?? '' });
  const shelfId = `shelf-${key}`;

  return h('article', { class: 'card', 'data-work': key },
    hasUpdate(e) && h('div', { class: 'news' },
      e.newChapters > 0 && h('span', { class: 'badge new' }, `${plural(e.newChapters, 'new chapter')}${e.newWords ? ` · ${fmt(e.newWords)} words` : ''}`),
      e.newlyComplete && h('span', { class: 'badge new' }, 'Now complete'),
      h('button', { class: 'button quiet-button', title: 'Stop showing this as new', onclick: () => act(() => api('POST', '/updates/seen', { works: [refOf(e)] }).then(load)) }, 'Dismiss'),
    ),
    h('h3', {}, h('a', { href: w.url, target: '_blank', rel: 'noopener noreferrer', title: 'Open the story on its site' }, known && w.title ? w.title : w.url)),
    known
      ? h('div', { class: 'sub' }, [(meta.authors ?? []).map((a) => a.name).join(', ') || 'Anonymous', (meta.fandoms ?? []).slice(0, 2).join(', ')].filter(Boolean).join(' · '))
      : h('div', { class: 'sub' }, 'Details will appear once this story has been read with the extension or a bridge.'),
    known && h('div', { class: `state ${w.complete ? 'done' : stale ? 'stale' : 'wip'}`, title: w.updatedAt ? `Last updated ${longDate(w.updatedAt)}` : '' },
      w.complete
        ? ['Complete', w.updatedAt && h('span', {}, ` · finished ${longDate(w.updatedAt)}`)]
        : ['In progress', w.updatedAt ? h('span', {}, ` · updated ${ago(w.updatedAt)} (${longDate(w.updatedAt)})`) : h('span', {}, ' · last update unknown'), stale && h('span', {}, ' · may be abandoned')]),
    position && h('div', { class: 'position' }, position),
    posted > 0 && h('div', { class: 'bar', role: 'progressbar', 'aria-label': 'Reading progress', 'aria-valuenow': pct, 'aria-valuemin': 0, 'aria-valuemax': 100 }, h('div', { style: `width:${pct}%` })),
    h('div', { class: 'actions' },
      // The main thing a reader does with a story is read it: that is the prominent action.
      h('a', { class: 'button primary', href: w.readUrl ?? w.url, target: '_blank', rel: 'noopener noreferrer' },
        e.lastChapter === 0 ? 'Start reading' : e.unreadChapters > 0 ? `Continue at chapter ${e.lastChapter + 1}` : 'Open story'),
      (!known || e.unreadChapters > 0) && h('button', { class: 'button', onclick: () => setChapter(e.lastChapter + 1) }, `Mark chapter ${e.lastChapter + 1} read`),
    ),
    h('details', { open: state.open.has(key), ontoggle: (ev) => (ev.target.open ? state.open.add(key) : state.open.delete(key)) },
      h('summary', {}, 'More: shelf, chapter, rating, note'),
      h('div', { class: 'field' },
        h('label', { for: shelfId }, 'Shelf'),
        h('select', { id: shelfId, onchange: (ev) => patch({ status: ev.target.value }, `Moved to ${shelfName(ev.target.value)}.`) },
          SHELVES.map(([v, , long]) => h('option', { value: v, selected: v === e.status }, long))),
      ),
      h('div', { class: 'field' },
        h('span', { class: 'label' }, 'Chapter reached'),
        h('span', { class: 'stepper' },
          h('button', { class: 'button', 'aria-label': 'Back one chapter', disabled: e.lastChapter <= 0, onclick: () => setChapter(e.lastChapter - 1, true) }, '−'),
          h('span', { class: 'value' }, `${e.lastChapter}${posted ? ` of ${fmt(posted)}` : ''}`),
          h('button', { class: 'button', 'aria-label': 'Forward one chapter', onclick: () => setChapter(e.lastChapter + 1) }, '+'),
          e.unreadChapters > 1 && h('button', { class: 'button', onclick: () => setChapter(posted) }, 'Mark all read'),
        ),
      ),
      h('div', { class: 'field' },
        h('span', { class: 'label' }, 'Your rating'),
        h('span', { class: 'stars' },
          [1, 2, 3, 4, 5].map((n) => h('button', { class: e.rating >= n ? 'on' : '', 'aria-label': `${n} star${n > 1 ? 's' : ''}`, 'aria-pressed': String(e.rating === n), onclick: () => patch({ rating: e.rating === n ? null : n }) }, e.rating >= n ? '★' : '☆'))),
        h('span', { class: 'sub' }, 'Only you can see it'),
      ),
      h('div', { class: 'field column' }, note, h('button', { class: 'button', onclick: () => patch({ note: note.value.trim() || null }, 'Note saved.') }, 'Save note')),
      known && (meta.relationships?.length || meta.tags?.length) ? h('div', { class: 'tags' }, [...(meta.relationships ?? []), ...(meta.tags ?? [])].slice(0, 30).map((t) => h('span', { class: 'badge' }, t))) : null,
      h('div', { class: 'field' }, h('button', { class: 'button danger', onclick: () => confirm('Remove this story and its reading log from your library?') && act(() => api('DELETE', entryPath(e)), () => { state.entries = state.entries.filter((x) => keyOf(x) !== key); toast('Removed from your library.'); }) }, 'Remove from library')),
    ),
  );
}

// --- screens ------------------------------------------------------------------------

function homeScreen() {
  const updates = state.entries.filter(hasUpdate).sort(byRecent);
  const next = state.entries.filter((e) => e.status === 'reading' && e.unreadChapters > 0 && !hasUpdate(e)).sort(byRecent);
  if (!state.entries.length) {
    return h('div', { class: 'empty' },
      h('img', { src: '/icons/icon-192.png', alt: '', width: 96, height: 96 }),
      h('h2', {}, 'Your hoard is empty'),
      h('p', {}, 'Add a story you are reading or want to read. Fic Hoard remembers where you are and tells you when it updates.'),
      h('button', { class: 'button primary', onclick: openAdd }, 'Add your first story'),
      h('p', { class: 'sub' }, 'On a phone: install this app from your browser menu, then use Share on any story page.'),
    );
  }
  return [
    h('section', {},
      h('div', { class: 'heading' }, h('h2', {}, 'New since you last looked'),
        updates.length > 1 && h('button', { class: 'button', onclick: () => act(() => api('POST', '/updates/seen', {}).then(load), () => toast('All dismissed.')) }, 'Dismiss all')),
      updates.length ? updates.map(storyCard) : h('p', { class: 'quiet' }, 'Nothing new. Stories on your shelves appear here when they get new chapters or are finished.'),
    ),
    h('section', {},
      h('div', { class: 'heading' }, h('h2', {}, 'Continue reading')),
      next.length ? next.map(storyCard) : h('p', { class: 'quiet' }, 'You are caught up on everything you are reading. ',
        h('a', { href: '/library', onclick: (ev) => { ev.preventDefault(); state.prefs.shelf = 'to_read'; savePrefs(); go('/library'); } }, 'Pick something from To read')),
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
  const reset = h('button', { class: 'button', onclick: () => { Object.assign(p, { ...defaultPrefs(), shelf: p.shelf, sort: p.sort }); state.query = ''; savePrefs(); render(); } }, 'Clear search and filters');
  const narrowing = h('div', { class: 'heading' }, count, reset);
  const draw = () => {
    const shown = applyFilters(all, p, state.query);
    const active = [p.done !== 'all', p.fandom, p.site].filter(Boolean).length;
    summary.textContent = `Filter and sort${active ? ` (${active} on)` : ''}`;
    const narrowed = active > 0 || state.query.trim() !== '';
    narrowing.hidden = !narrowed;
    const onShelf = all.filter((e) => p.shelf === 'all' || e.status === p.shelf).length;
    count.textContent = narrowed ? `Showing ${shown.length} of ${plural(onShelf, 'story', 'stories')}` : '';
    fill(list, shown.length
      ? shown.map(storyCard)
      : h('div', { class: 'empty small' }, h('p', {}, narrowed ? 'No stories match your search and filters.' : p.shelf === 'all' ? 'Your library is empty.' : `Nothing on the ${shelfName(p.shelf)} shelf.`),
          !narrowed && h('button', { class: 'button primary', onclick: openAdd }, 'Add a story')));
  };
  const set = (key) => (ev) => { p[key] = ev.target.value; savePrefs(); draw(); };
  const select = (key, label, options) => {
    const id = `filter-${key}`;
    return h('div', { class: 'field' }, h('label', { for: id }, label), h('select', { id, onchange: set(key) }, options.map(([v, text]) => h('option', { value: v, selected: p[key] === v }, text))));
  };
  const chip = (id, label) => h('button', { class: 'chip', 'aria-pressed': String(p.shelf === id), onclick: () => { p.shelf = id; savePrefs(); render(); } },
    label, h('span', { class: 'count' }, id === 'all' ? all.length : all.filter((e) => e.status === id).length));
  draw();

  return [
    h('h2', {}, 'Library'),
    h('div', { class: 'chips', role: 'group', 'aria-label': 'Shelf' }, chip('all', 'All'), SHELVES.map(([id, label]) => chip(id, label))),
    h('input', { type: 'search', class: 'search', placeholder: 'Search title, author, fandom, tag', 'aria-label': 'Search your library', value: state.query, oninput: (ev) => { state.query = ev.target.value; draw(); } }),
    h('details', { class: 'filters' }, summary,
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
  const draw = async () => {
    let tokens = [];
    let invites = [];
    try {
      tokens = (await api('GET', '/tokens')).tokens;
      if (state.user?.admin) invites = (await api('GET', '/invites')).invites;
    } catch {
      return;
    }
    const inviteNote = h('input', { id: 'invite-note', placeholder: 'A friend' });
    const inviteLink = state.newInvite && `${location.origin}/?invite=${encodeURIComponent(state.newInvite.code)}`;
    const name = h('input', { id: 'token-name', placeholder: 'Kobo bridge', required: true });
    fill(box,
      h('h2', {}, 'Account'),
      h('section', { class: 'card' },
        h('h3', {}, `Signed in as ${state.user?.username ?? ''}`),
        h('div', { class: 'actions' }, h('button', { class: 'button', onclick: () => act(() => api('DELETE', '/sessions/current'), signedOut) }, 'Sign out')),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Track reading in your browser'),
        h('p', { class: 'sub' }, 'The Fic Hoard browser script marks chapters read as you finish them, and shows your shelves on Archive of Our Own and FanFiction.net listings, with a button to add any story.'),
        h('ol', { class: 'steps' },
          h('li', {}, 'Install a userscript manager in your browser, such as Violentmonkey or Tampermonkey.'),
          h('li', {}, h('a', { href: SCRIPT_URL, target: '_blank', rel: 'noopener noreferrer' }, 'Install the Fic Hoard script'), '.'),
          h('li', {}, 'Create a connection code here, open any story page, choose Connect in the Fic Hoard panel, and paste it.'),
        ),
        state.newCode && h('div', { class: 'notice' }, 'Your connection code. It is not shown again.', h('div', { class: 'token' }, state.newCode),
          navigator.clipboard && h('button', { class: 'button', onclick: () => navigator.clipboard.writeText(state.newCode).then(() => { toast('Code copied.'); render(); }) }, 'Copy code')),
        h('div', { class: 'actions' }, h('button', { class: 'button primary', onclick: () => act(() => api('POST', '/tokens', { name: 'Browser script' }), (r) => { state.newCode = connectionCode(r.token); }) }, 'Create connection code')),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Devices and bridges'),
        h('p', { class: 'sub' }, 'A token lets one device or script (an e-reader bridge, a browser extension) report your reading. Each can be removed by itself.'),
        state.newToken && h('div', { class: 'notice' }, `Copy the token for "${state.newToken.name}" now. It is not shown again.`, h('div', { class: 'token' }, state.newToken.token),
          navigator.clipboard && h('button', { class: 'button', onclick: () => navigator.clipboard.writeText(state.newToken.token).then(() => { toast('Token copied.'); render(); }) }, 'Copy token')),
        h('form', { class: 'inline', onsubmit: (ev) => { ev.preventDefault(); act(() => api('POST', '/tokens', { name: name.value }), (r) => { state.newToken = { name: r.name, token: r.token }; }); } },
          h('label', { for: 'token-name' }, 'Name for a new token'), name, h('button', { class: 'button primary' }, 'Create token')),
        tokens.length ? h('ul', { class: 'plain' }, tokens.map((t) => h('li', {}, h('span', {}, t.name, h('div', { class: 'sub' }, t.lastUsedAt ? `Last used ${longDate(t.lastUsedAt.slice(0, 10))}` : 'Never used')),
          h('button', { class: 'button danger', onclick: () => confirm(`Remove the token "${t.name}"? The device using it will stop syncing.`) && act(() => api('DELETE', `/tokens/${t.id}`), () => toast('Token removed.')) }, 'Remove')))) : null,
      ),
      state.user?.admin && h('section', { class: 'card' },
        h('h3', {}, 'Invite people'),
        h('p', { class: 'sub' }, state.signup === 'invite' ? 'This server takes new accounts by invite only. Each invite works once.' : 'Invites are only needed while sign-up is by invite. Right now sign-up is ' + state.signup + '.'),
        state.newInvite && h('div', { class: 'notice' }, 'Send this link. It is not shown again.',
          h('div', { class: 'token' }, inviteLink),
          h('div', { class: 'sub' }, `Or the code by itself: ${state.newInvite.code}`),
          navigator.clipboard && h('button', { class: 'button', onclick: () => navigator.clipboard.writeText(inviteLink).then(() => { toast('Link copied.'); render(); }) }, 'Copy link')),
        h('form', { class: 'inline', onsubmit: (ev) => { ev.preventDefault(); act(() => api('POST', '/invites', { note: inviteNote.value.trim() || undefined }), (r) => { state.newInvite = r; }); } },
          h('label', { for: 'invite-note' }, 'New invite: who is it for? (optional)'), inviteNote, h('button', { class: 'button primary' }, 'Create invite')),
        invites.length ? h('ul', { class: 'plain' }, invites.map((i) => h('li', {}, h('span', {}, i.note || 'No note', h('div', { class: 'sub' }, `${i.used ? 'Used' : 'Not used yet'} · made ${longDate(i.createdAt.slice(0, 10))}`)),
          !i.used && h('button', { class: 'button danger', onclick: () => act(() => api('DELETE', `/invites/${i.id}`), () => toast('Invite withdrawn.')) }, 'Withdraw')))) : null,
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Your data'),
        h('p', { class: 'sub' }, 'Everything this server holds about you, as one file.'),
        h('div', { class: 'actions' },
          h('button', { class: 'button', onclick: () => act(() => api('GET', '/account/export'), download) }, 'Download my data'),
          h('a', { class: 'button', href: '/privacy', onclick: (ev) => { ev.preventDefault(); go('/privacy'); } }, 'What is kept about me'),
        ),
      ),
      h('section', { class: 'card' },
        h('h3', {}, 'Delete account'),
        h('p', { class: 'sub' }, 'Removes your account, library and reading log from this server. This cannot be undone.'),
        h('div', { class: 'actions' }, h('button', { class: 'button danger', onclick: () => { const pw = prompt('Type your password to delete your account.'); if (pw) act(() => api('DELETE', '/account', { password: pw }), () => { signedOut(); toast('Your account has been deleted.'); }); } }, 'Delete my account')),
      ),
    );
  };
  draw();
  return box;
}

function download(data) {
  const a = h('a', { href: URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' })), download: 'fic-hoard-export.json' });
  a.click();
  URL.revokeObjectURL(a.href);
  toast('Download started.');
}

function privacyScreen() {
  const item = (label, text) => h('li', {}, h('span', {}, h('strong', {}, label), h('div', { class: 'sub' }, text)));
  return [
    h('h2', {}, 'Privacy'),
    h('p', {}, 'This page describes what this Fic Hoard server keeps about you. It keeps as little as the features need.'),
    h('section', { class: 'card' }, h('h3', {}, 'What is kept'),
      h('ul', { class: 'plain' },
        item('Your account', 'A username and a scrambled form of your password that cannot be turned back into the password. An email address only if you choose to give one.'),
        item('Your library', 'For each story: its shelf, the chapter you have reached, the dates you added, started and finished it, and your own rating and note.'),
        item('Your reading log', 'When your position in a story moved, and which app or device reported it.'),
        item('Device tokens', 'The names you gave them and when each was last used.'),
      )),
    h('section', { class: 'card' }, h('h3', {}, 'What is never kept'),
      h('ul', { class: 'plain' },
        item('Story text', 'No chapters, summaries or author notes. Only titles, authors, tags, counts and dates, with a link back to the site.'),
        item('Passwords for other sites', 'This server never asks for or sees your sign-in for any fanfiction site.'),
        item('Tracking', 'No adverts, no analytics, no third-party scripts. Your address is used briefly to limit sign-in attempts and is not stored.'),
      )),
    h('section', { class: 'card' }, h('h3', {}, 'Who can see it'),
      h('p', {}, 'Only you. Your library, ratings and notes are private. Nothing is sold or shared. Details about stories themselves (title, tags, chapter counts) go into a catalogue shared by everyone on this server, without any link to who reads them.')),
    h('section', { class: 'card' }, h('h3', {}, 'Your controls'),
      h('p', {}, 'On the Account screen you can download everything held about you, and delete your account, which removes your library and reading log from this server.')),
    state.contact && h('section', { class: 'card' }, h('h3', {}, 'Contact'), h('p', {}, `The person running this server can be reached at: ${state.contact}`)),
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
    const user = h('input', { name: 'username', placeholder: 'Username', 'aria-label': 'Username', autocomplete: 'username', required: true, autocapitalize: 'none', value: typed.username, oninput: keep('username') });
    const pass = h('input', { name: 'password', type: 'password', 'aria-label': 'Password', placeholder: mode === 'in' ? 'Password' : 'Password (10 or more characters)', autocomplete: mode === 'in' ? 'current-password' : 'new-password', required: true, value: typed.password, oninput: keep('password') });
    const invite = mode === 'up' && state.signup === 'invite' ? h('input', { name: 'invite', placeholder: 'Invite code', 'aria-label': 'Invite code', required: true, autocapitalize: 'none', autocomplete: 'off', value: typed.invite, oninput: keep('invite') }) : null;
    const submit = async (ev) => {
      ev.preventDefault();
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
    fill(box,
      h('img', { src: '/icons/icon-192.png', alt: '' }),
      h('h1', {}, 'Fic Hoard'),
      h('p', {}, 'Keep track of the stories you are reading.'),
      invited && mode === 'up' && h('div', { class: 'notice' }, 'You have been invited. Choose a username and password to start.'),
      state.error && h('div', { class: 'notice err', role: 'alert' }, state.error),
      h('form', { onsubmit: submit }, user, pass, invite, h('button', { class: 'button primary' }, mode === 'in' ? 'Sign in' : 'Create account')),
      mode === 'up' && state.signup === 'invite' && h('p', { class: 'sub' }, 'This server is invite-only for now.'),
      state.signup !== 'closed' && h('button', { class: 'linklike', type: 'button', onclick: () => { mode = mode === 'in' ? 'up' : 'in'; state.error = null; draw(); } }, mode === 'in' ? 'New here? Create an account' : 'Have an account? Sign in'),
      h('a', { class: 'linklike', href: '/privacy', onclick: (ev) => { ev.preventDefault(); go('/privacy'); } }, 'Privacy'),
    );
  };
  draw();
  return box;
}

// --- adding a story --------------------------------------------------------------------

let addDialog = null;
function openAdd() {
  const link = h('input', { type: 'url', id: 'add-link', placeholder: 'https://archiveofourown.org/works/…', required: true, inputmode: 'url' });
  const shelf = h('select', { id: 'add-shelf' }, SHELVES.slice(0, 3).map(([v, , long]) => h('option', { value: v, selected: v === 'to_read' }, long)));
  const problem = h('div', { class: 'notice err', role: 'alert', hidden: true });
  const close = () => addDialog?.close();
  addDialog = h('dialog', { 'aria-labelledby': 'add-title', onclose: () => { addDialog?.remove(); addDialog = null; } },
    h('form', {
      onsubmit: async (ev) => {
        ev.preventDefault();
        try {
          const entry = await api('PUT', '/library', { work: { url: link.value.trim() }, status: shelf.value });
          replaceEntry(entry);
          close();
          toast(`Added to ${shelfName(entry.status)}.`);
          render();
        } catch (e) {
          problem.textContent = e.message;
          problem.hidden = false;
        }
      },
    },
      h('h2', { id: 'add-title' }, 'Add a story'),
      h('div', { class: 'field column' }, h('label', { for: 'add-link' }, 'Link to the story'), link,
        h('span', { class: 'sub' }, 'Any page of the story on Archive of Our Own or FanFiction.net.')),
      h('div', { class: 'field column' }, h('label', { for: 'add-shelf' }, 'Put it on'), shelf),
      problem,
      h('div', { class: 'actions end' }, h('button', { class: 'button', type: 'button', onclick: close }, 'Cancel'), h('button', { class: 'button primary' }, 'Add story')),
    ),
  );
  document.body.append(addDialog);
  addDialog.showModal();
  link.focus();
}

// --- the frame around every signed-in screen ---------------------------------------------

function frame(path, content) {
  const news = state.entries.filter(hasUpdate).length;
  const tab = (to, label, ico, badge) => h('a', { href: to, 'aria-current': path === to ? 'page' : null, onclick: (ev) => { ev.preventDefault(); go(to); } },
    icon(ico), h('span', {}, label), badge ? h('span', { class: 'dot', title: `${badge} with something new` }, badge) : null);
  return [
    h('header', { class: 'top' },
      h('a', { class: 'brand', href: '/', onclick: (ev) => { ev.preventDefault(); go('/'); } }, h('img', { src: '/icons/icon-48.png', alt: '' }), h('span', {}, 'Fic Hoard')),
      h('nav', { class: 'main', 'aria-label': 'Main' }, tab('/', 'Home', ICONS.home, news), tab('/library', 'Library', ICONS.library), tab('/account', 'Account', ICONS.account)),
      h('button', { class: 'button add', onclick: openAdd }, icon(ICONS.add), h('span', {}, 'Add story')),
    ),
    h('main', {},
      state.error && h('div', { class: 'notice err', role: 'alert' }, h('span', {}, state.error), h('button', { class: 'button', onclick: () => { state.error = null; render(); } }, 'Dismiss')),
      content,
    ),
    state.toast && h('div', { class: 'toast', role: 'status' }, state.toast.text),
  ];
}

function render() {
  const path = location.pathname;
  if (!(state.token && state.user)) {
    fill(root, path === '/privacy' ? h('main', { class: 'solo' }, privacyScreen(), h('button', { class: 'button', onclick: () => go('/') }, 'Back to sign in')) : authScreen(),
      state.toast && h('div', { class: 'toast', role: 'status' }, state.toast.text));
    document.title = 'Fic Hoard';
    return;
  }
  const screens = { '/library': libraryScreen, '/account': accountScreen, '/privacy': privacyScreen };
  const known = path in screens ? path : '/';
  fill(root, frame(known === '/privacy' ? '/account' : known, (screens[known] ?? homeScreen)()));
  document.title = `${{ '/': 'Home', '/library': 'Library', '/account': 'Account', '/privacy': 'Privacy' }[known]} · Fic Hoard`;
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
      if (state.token) state.error = e.message;
    }
  }
  // Opened from a phone's share sheet (see manifest share_target).
  if (location.pathname === '/share') {
    const url = sharedUrl(new URLSearchParams(location.search));
    history.replaceState(null, '', '/library');
    if (url && state.token && state.user) {
      try {
        const entry = await api('PUT', '/library', { work: { url } });
        replaceEntry(entry);
        state.prefs.shelf = entry.status;
        savePrefs();
        toast(`Added to ${shelfName(entry.status)}.`);
      } catch (e) {
        state.error = e.message;
      }
    } else if (url) state.error = 'Sign in, then share the link again.';
  }
  render();
}

window.addEventListener('popstate', render);
if ('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js').catch(() => {});
start();
