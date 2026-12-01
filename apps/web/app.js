// Fic Hoard web app. Plain modules, no build step. All text reaches the page
// through textContent, never as HTML: titles and tags come from a shared catalogue.

const API = '/v1';
const TOKEN_KEY = 'fichoard.token';
const STATUSES = [
  ['reading', 'Reading'],
  ['to_read', 'To read'],
  ['waiting', 'Waiting for the end'],
  ['finished', 'Finished'],
  ['dropped', 'Dropped'],
];

const state = { token: localStorage.getItem(TOKEN_KEY), tab: 'reading', entries: [], user: null, signup: 'open', contact: null, flash: null, newToken: null, filter: null };
const root = document.getElementById('app');

// --- helpers ---------------------------------------------------------------

/** Build an element. Children may be nodes, strings, arrays or null. */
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

function flash(text, isError = false) {
  state.flash = { text, isError };
  render();
}

function signedOut() {
  localStorage.removeItem(TOKEN_KEY);
  Object.assign(state, { token: null, user: null, entries: [], newToken: null });
}

const fmt = (n) => (n == null ? '?' : n.toLocaleString());

/** "2026-03-04" -> "3 days ago". Dates only, so anything inside a day is "today". */
function ago(isoDate) {
  const days = Math.floor((Date.now() - Date.parse(isoDate)) / 86_400_000);
  if (!Number.isFinite(days)) return '';
  if (days <= 0) return 'today';
  if (days === 1) return 'yesterday';
  if (days < 14) return `${days} days ago`;
  if (days < 60) return `${Math.floor(days / 7)} weeks ago`;
  if (days < 730) return `${Math.floor(days / 30.44)} months ago`;
  return `${Math.floor(days / 365.25)} years ago`;
}
const daysSince = (isoDate) => (isoDate ? Math.floor((Date.now() - Date.parse(isoDate)) / 86_400_000) : null);
const longDate = (isoDate) => new Date(`${isoDate}T00:00:00`).toLocaleDateString(undefined, { day: 'numeric', month: 'short', year: 'numeric' });

const FILTER_KEY = 'fichoard.filter';
const SORTS = [
  ['recent', 'Recently read'],
  ['updated', 'Newest update'],
  ['stale', 'Oldest update'],
  ['unread', 'Most unread'],
  ['shortest', 'Shortest'],
  ['longest', 'Longest'],
  ['title', 'Title'],
];
const defaultFilter = () => ({ q: '', done: 'all', fandom: '', site: '', sort: 'recent' });
function loadFilter() {
  try {
    return { ...defaultFilter(), ...JSON.parse(localStorage.getItem(FILTER_KEY) ?? '{}'), q: '' };
  } catch {
    return defaultFilter();
  }
}

state.filter = loadFilter();

/** Apply the search box, filters and sort order to a list of entries. */
function applyFilter(entries, f) {
  const q = f.q.trim().toLowerCase();
  const text = (e) => {
    const m = e.work.meta ?? {};
    return [e.work.title, e.work.url, e.note, ...(m.authors ?? []).map((a) => a.name), ...(m.fandoms ?? []), ...(m.relationships ?? []), ...(m.characters ?? []), ...(m.tags ?? [])].filter(Boolean).join('\n').toLowerCase();
  };
  const out = entries.filter((e) =>
    (f.done === 'all' || (f.done === 'complete') === e.work.complete) &&
    (!f.fandom || (e.work.meta?.fandoms ?? []).includes(f.fandom)) &&
    (!f.site || e.work.site === f.site) &&
    (!q || q.split(/\s+/).every((word) => text(e).includes(word))));
  const by = {
    recent: (a, b) => (b.progressAt ?? b.addedAt).localeCompare(a.progressAt ?? a.addedAt),
    updated: (a, b) => (b.work.updatedAt ?? '').localeCompare(a.work.updatedAt ?? ''),
    stale: (a, b) => (a.work.updatedAt ?? '9999').localeCompare(b.work.updatedAt ?? '9999'),
    unread: (a, b) => b.unreadChapters - a.unreadChapters,
    shortest: (a, b) => (a.work.words ?? Infinity) - (b.work.words ?? Infinity),
    longest: (a, b) => (b.work.words ?? -1) - (a.work.words ?? -1),
    title: (a, b) => (a.work.title || a.work.url).localeCompare(b.work.title || b.work.url, undefined, { sensitivity: 'base' }),
  };
  return out.sort(by[f.sort] ?? by.recent);
}
const plural = (n, word) => `${fmt(n)} ${word}${n === 1 ? '' : 's'}`;

/** Find a story link in whatever a share sheet sent (the URL may be inside the text). */
function sharedUrl(params) {
  const direct = params.get('url');
  if (direct) return direct;
  const m = /https?:\/\/\S+/.exec(`${params.get('text') ?? ''} ${params.get('title') ?? ''}`);
  return m ? m[0] : null;
}

// --- data --------------------------------------------------------------------

async function load() {
  const [account, library] = await Promise.all([api('GET', '/account'), api('GET', '/library')]);
  state.user = account;
  state.entries = library.entries;
}

function replaceEntry(entry) {
  const i = state.entries.findIndex((e) => e.work.site === entry.work.site && e.work.siteWorkId === entry.work.siteWorkId);
  if (i >= 0) state.entries[i] = entry;
  else state.entries.unshift(entry);
}

const entryPath = (e) => `/library/${e.work.site}/${encodeURIComponent(e.work.siteWorkId)}`;

async function act(fn, done) {
  try {
    state.flash = null;
    const out = await fn();
    if (done) done(out);
    render();
  } catch (e) {
    flash(e.message, true);
  }
}

const hasUpdate = (e) => e.status !== 'dropped' && e.status !== 'finished' && (e.newChapters > 0 || e.newlyComplete);

// --- views -------------------------------------------------------------------

function authView() {
  let mode = 'in';
  const box = h('div', { class: 'auth' });
  const draw = () => {
    const user = h('input', { name: 'username', placeholder: 'Username', 'aria-label': 'Username', autocomplete: 'username', required: true, autocapitalize: 'none' });
    const pass = h('input', { name: 'password', type: 'password', 'aria-label': 'Password', placeholder: mode === 'in' ? 'Password' : 'Password (10 or more characters)', autocomplete: mode === 'in' ? 'current-password' : 'new-password', required: true });
    const invite = mode === 'up' && state.signup === 'invite' ? h('input', { name: 'invite', placeholder: 'Invite code', 'aria-label': 'Invite code', required: true, autocapitalize: 'none', autocomplete: 'off' }) : null;
    const submit = async (ev) => {
      ev.preventDefault();
      await act(
        () => api('POST', mode === 'in' ? '/sessions' : '/accounts', { username: user.value, password: pass.value, ...(invite ? { invite: invite.value } : {}) }),
        (r) => {
          state.token = r.token;
          localStorage.setItem(TOKEN_KEY, r.token);
          start();
        },
      );
    };
    fill(box,
      h('img', { src: '/icons/icon-192.png', alt: '' }),
      h('h1', {}, 'Fic Hoard'),
      h('p', {}, 'Keep track of the stories you are reading.'),
      state.flash && h('div', { class: `msg ${state.flash.isError ? 'err' : ''}` }, state.flash.text),
      h('form', { onsubmit: submit }, user, pass, invite, h('button', { class: 'primary' }, mode === 'in' ? 'Sign in' : 'Create account')),
      mode === 'up' && state.signup === 'invite' && h('p', { class: 'sub', style: 'margin-top:10px' }, 'This server is invite-only for now.'),
      state.signup !== 'closed' && h('div', { class: 'switch' }, h('button', { type: 'button', onclick: () => { mode = mode === 'in' ? 'up' : 'in'; state.flash = null; draw(); } }, mode === 'in' ? 'New here? Create an account' : 'Have an account? Sign in')),
      h('div', { class: 'switch' }, h('a', { class: 'link', href: '/privacy' }, 'Privacy')),
    );
  };
  draw();
  return box;
}

function privacyView() {
  const item = (label, text) => h('li', {}, h('span', {}, h('strong', {}, label), h('div', { class: 'sub' }, text)));
  return [
    h('header', { class: 'top' }, h('img', { src: '/icons/icon-48.png', alt: '' }), h('h1', {}, 'Fic Hoard'), h('button', { onclick: () => { history.replaceState(null, '', '/'); render(); } }, 'Back')),
    h('main', {},
      h('h2', {}, 'Privacy'),
      h('p', {}, 'This page describes what this Fic Hoard server keeps about you. It keeps as little as the features need.'),
      h('h3', {}, 'What is kept'),
      h('ul', { class: 'plain' },
        item('Your account', 'A username and a scrambled form of your password that cannot be turned back into the password. An email address only if you choose to give one.'),
        item('Your library', 'For each story: its status, the chapter you have reached, the dates you added, started and finished it, and your own rating and note.'),
        item('Your reading log', 'When your position in a story moved, and which app or device reported it.'),
        item('Device tokens', 'The names you gave them and when each was last used.'),
      ),
      h('h3', {}, 'What is never kept'),
      h('ul', { class: 'plain' },
        item('Story text', 'No chapters, summaries or author notes. Only titles, authors, tags, counts and dates, with a link back to the site.'),
        item('Passwords for other sites', 'This server never asks for or sees your sign-in for any fanfiction site.'),
        item('Tracking', 'No adverts, no analytics, no third-party scripts. Your address is used briefly to limit sign-in attempts and is not stored.'),
      ),
      h('h3', {}, 'Who can see it'),
      h('p', {}, 'Only you. Your library, ratings and notes are private. Nothing is sold or shared. Details about stories themselves (title, tags, chapter counts) go into a catalogue shared by everyone on this server, without any link to who reads them.'),
      h('h3', {}, 'Your controls'),
      h('p', {}, 'In Settings you can download everything held about you, and delete your account, which removes your library and reading log from this server.'),
      state.contact && [h('h3', {}, 'Contact'), h('p', {}, `The person running this server can be reached at: ${state.contact}`)],
      h('p', { class: 'sub' }, 'Fic Hoard is free, open-source software. Each server is run independently.'),
    ),
  ];
}

function entryCard(e) {
  const w = e.work;
  const known = w.observedAt !== null;
  const meta = w.meta ?? {};
  const posted = w.chaptersPosted ?? 0;
  const pct = posted ? Math.min(100, Math.round((e.lastChapter / posted) * 100)) : 0;
  // An unfinished story with no update for over a year is flagged, not hidden.
  const stale = !w.complete && (daysSince(w.updatedAt) ?? 0) > 365;
  const setChapter = (chapter, reread = false) => act(() => api('POST', '/progress', { work: w, chapter, reread, client: 'web' }), replaceEntry);

  return h('article', { class: 'card' },
    h('h2', {}, h('a', { href: w.url, target: '_blank', rel: 'noopener noreferrer' }, known && w.title ? w.title : w.url)),
    known
      ? h('div', { class: 'sub' }, [(meta.authors ?? []).map((a) => a.name).join(', ') || 'Anonymous', (meta.fandoms ?? []).slice(0, 2).join(', ')].filter(Boolean).join(' · '))
      : h('div', { class: 'sub' }, 'Details appear once this story has been read with the extension or a bridge.'),
    known && h('div', { class: `state ${w.complete ? 'done' : stale ? 'stale' : 'wip'}`, title: w.updatedAt ? `Last updated ${longDate(w.updatedAt)}` : '' },
      w.complete
        ? ['Complete', w.updatedAt && h('span', {}, ` · finished ${longDate(w.updatedAt)}`)]
        : ['In progress', w.updatedAt ? h('span', {}, ` · updated ${ago(w.updatedAt)} (${longDate(w.updatedAt)})`) : h('span', {}, ' · last update unknown'), stale && h('span', {}, ' · may be abandoned')]),
    h('div', { class: 'badges' },
      e.newChapters > 0 && hasUpdate(e) && h('span', { class: 'badge new' }, `${plural(e.newChapters, 'new chapter')}${e.newWords ? ` · ${fmt(e.newWords)} words` : ''}`),
      e.newlyComplete && hasUpdate(e) && h('span', { class: 'badge new' }, 'Now complete'),

      known && e.lastChapter === 0 && h('span', { class: 'badge' }, 'Not started'),
      known && e.lastChapter === 0 && w.chaptersPosted != null && h('span', { class: 'badge' }, `${plural(w.chaptersPosted, 'chapter')}${w.complete ? '' : ' so far'}`),
      known && e.lastChapter > 0 && h('span', { class: 'badge' }, `Chapter ${e.lastChapter} of ${fmt(w.chaptersPosted)}${w.complete || w.chaptersPlanned ? '' : '+'}`),
      e.lastChapter > 0 && e.unreadChapters > 0 && h('span', { class: 'badge' }, `${plural(e.unreadChapters, 'chapter')} unread${e.unreadWords ? ` · ${fmt(e.unreadWords)} words` : ''}`),
      w.words != null && h('span', { class: 'badge' }, `${fmt(w.words)} words`),
    ),
    posted > 0 && h('div', { class: 'bar', role: 'progressbar', 'aria-valuenow': pct, 'aria-valuemin': 0, 'aria-valuemax': 100 }, h('div', { style: `width:${pct}%` })),
    h('div', { class: 'row' },
      h('span', { class: 'stepper' },
        h('button', { title: 'Back one chapter', 'aria-label': 'Back one chapter', disabled: e.lastChapter <= 0, onclick: () => setChapter(e.lastChapter - 1, true) }, '−'),
        h('span', {}, `Ch ${e.lastChapter}`),
        h('button', { title: 'Read one more chapter', 'aria-label': 'Read one more chapter', onclick: () => setChapter(e.lastChapter + 1) }, '+'),
      ),
      e.unreadChapters > 1 && h('button', { class: 'plain', onclick: () => setChapter(posted) }, 'Caught up'),
      h('span', { class: 'grow' }),
      h('select', { 'aria-label': 'Status', onchange: (ev) => act(() => api('PATCH', entryPath(e), { status: ev.target.value }), replaceEntry) },
        STATUSES.map(([v, label]) => h('option', { value: v, selected: v === e.status }, label))),
    ),
    h('details', {},
      h('summary', {}, 'Rating, note, tags'),
      h('div', { class: 'row' },
        h('span', { class: 'stars', title: 'Your rating. Only you can see it.' },
          [1, 2, 3, 4, 5].map((n) => h('button', { class: e.rating >= n ? 'on' : '', 'aria-label': `${n} star${n > 1 ? 's' : ''}`, onclick: () => act(() => api('PATCH', entryPath(e), { rating: e.rating === n ? null : n }), replaceEntry) }, e.rating >= n ? '★' : '☆'))),
        h('span', { class: 'sub' }, 'Private to you'),
      ),
      noteBox(e),
      known && h('div', { class: 'badges' }, [...(meta.relationships ?? []), ...(meta.tags ?? [])].slice(0, 24).map((t) => h('span', { class: 'badge' }, t))),
      h('div', { class: 'row' }, h('button', { class: 'plain danger', onclick: () => confirm('Remove this story and its reading log from your library?') && act(() => api('DELETE', entryPath(e)), () => { state.entries = state.entries.filter((x) => x !== e); }) }, 'Remove')),
    ),
  );
}

function noteBox(e) {
  const area = h('textarea', { placeholder: 'A private note', 'aria-label': 'Private note', value: e.note ?? '' });
  return h('div', { class: 'row' }, area, h('button', { class: 'plain', onclick: () => act(() => api('PATCH', entryPath(e), { note: area.value.trim() || null }), replaceEntry) }, 'Save note'));
}

function settingsView() {
  const box = h('div', {});
  const draw = async () => {
    let tokens = [];
    try {
      tokens = (await api('GET', '/tokens')).tokens;
    } catch {
      return;
    }
    const name = h('input', { placeholder: 'Name, e.g. Kobo bridge', 'aria-label': 'Name for the new token', required: true });
    // Kept in state so it survives the redraw that follows creating it; cleared on leaving Settings.
    const fresh = state.newToken && h('div', { class: 'msg' }, `Copy the token for "${state.newToken.name}" now. It is not shown again.`, h('div', { class: 'token' }, state.newToken.token));
    fill(box,
      h('h3', {}, `Signed in as ${state.user?.username ?? ''}`),
      h('div', { class: 'row' },
        h('button', { class: 'plain', onclick: () => act(() => api('DELETE', '/sessions/current'), () => { signedOut(); }) }, 'Sign out'),
        h('button', { class: 'plain', onclick: () => act(() => api('GET', '/account/export'), download) }, 'Download my data'),
      ),
      h('h3', {}, 'Device and bridge tokens'),
      h('p', { class: 'sub' }, 'A token lets one device or script report your reading. Each can be removed on its own.'),
      h('form', { class: 'add', onsubmit: (ev) => { ev.preventDefault(); act(() => api('POST', '/tokens', { name: name.value }), (r) => { state.newToken = { name: r.name, token: r.token }; }); } },
        name, h('button', { class: 'primary' }, 'Create')),
      fresh,
      h('ul', { class: 'plain' }, tokens.map((t) => h('li', {}, h('span', {}, t.name, h('div', { class: 'sub' }, t.lastUsedAt ? `Last used ${t.lastUsedAt.slice(0, 10)}` : 'Never used')),
        h('button', { class: 'plain danger', onclick: () => confirm(`Remove the token "${t.name}"?`) && act(() => api('DELETE', `/tokens/${t.id}`), draw) }, 'Remove')))),
      h('p', {}, h('a', { class: 'link', href: '/privacy' }, 'What this server keeps about you')),
      h('h3', {}, 'Delete account'),
      h('p', { class: 'sub' }, 'Removes your account, library and reading log from this server. This cannot be undone.'),
      h('button', { class: 'plain danger', onclick: () => { const p = prompt('Type your password to delete your account.'); if (p) act(() => api('DELETE', '/account', { password: p }), () => { signedOut(); flash('Your account has been deleted.'); }); } }, 'Delete my account'),
    );
  };
  draw();
  return box;
}

function download(data) {
  const a = h('a', { href: URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' })), download: 'fic-hoard-export.json' });
  a.click();
  URL.revokeObjectURL(a.href);
}

function mainView() {
  const updates = state.entries.filter(hasUpdate);
  const tabs = [['updates', 'Updates', updates.length], ...STATUSES.map(([v, label]) => [v, label, state.entries.filter((e) => e.status === v).length]), ['settings', 'Settings', null]];
  const link = h('input', { type: 'url', placeholder: 'Paste a story link to add it', 'aria-label': 'Story link', required: true, inputmode: 'url' });
  const inTab = state.tab === 'updates' ? updates : state.entries.filter((e) => e.status === state.tab);
  const f = state.filter;

  const list = h('div', {});
  const count = h('span', { class: 'sub' });
  const clear = h('button', { class: 'plain', onclick: () => { Object.assign(f, { ...defaultFilter(), sort: f.sort }); localStorage.setItem(FILTER_KEY, JSON.stringify(f)); render(); } }, 'Clear filters');
  const drawList = () => {
    clear.hidden = !(f.q || f.done !== 'all' || f.fandom || f.site);
    const shown = applyFilter(inTab, f);
    const filtered = shown.length !== inTab.length;
    count.textContent = filtered ? `Showing ${shown.length} of ${inTab.length}` : '';
    fill(list, shown.length
      ? shown.map(entryCard)
      : h('div', { class: 'empty' }, inTab.length ? 'No stories match these filters.' : state.tab === 'updates' ? 'Nothing new. Stories you follow will show up here when they update or finish.' : 'Nothing here yet.'));
  };
  const set = (key) => (ev) => {
    f[key] = ev.target.value;
    localStorage.setItem(FILTER_KEY, JSON.stringify({ ...f, q: '' }));
    drawList();
  };
  const fandoms = [...new Set(inTab.flatMap((e) => e.work.meta?.fandoms ?? []))].sort((x, y) => x.localeCompare(y));
  const sites = [...new Set(inTab.map((e) => e.work.site))];
  // A saved fandom or site filter that no longer applies in this tab is ignored, not left hiding everything.
  if (f.fandom && !fandoms.includes(f.fandom)) f.fandom = '';
  if (f.site && !sites.includes(f.site)) f.site = '';
  const select = (key, label, options) => h('select', { 'aria-label': label, onchange: set(key) }, options.map(([v, text]) => h('option', { value: v, selected: f[key] === v }, text)));
  const SITE_NAMES = { ao3: 'Archive of Our Own', ffn: 'FanFiction.net' };

  const filters = inTab.length > 1 && h('div', { class: 'filters' },
    h('input', { type: 'search', placeholder: 'Search title, author, fandom, tag', value: f.q, 'aria-label': 'Search', oninput: set('q') }),
    select('done', 'Completion', [['all', 'Complete or not'], ['complete', 'Complete only'], ['wip', 'In progress only']]),
    fandoms.length > 1 && select('fandom', 'Fandom', [['', 'All fandoms'], ...fandoms.map((x) => [x, x])]),
    sites.length > 1 && select('site', 'Site', [['', 'All sites'], ...sites.map((x) => [x, SITE_NAMES[x] ?? x])]),
    select('sort', 'Sort by', SORTS),
    clear,
    count,
  );
  drawList();

  return [
    h('header', { class: 'top' }, h('img', { src: '/icons/icon-48.png', alt: '' }), h('h1', {}, 'Fic Hoard')),
    h('nav', { class: 'tabs' }, tabs.map(([id, label, n]) => h('button', { 'aria-current': String(state.tab === id), onclick: () => { state.tab = id; state.flash = null; state.newToken = null; f.q = ''; render(); } }, label, n ? h('span', { class: 'count' }, n) : null))),
    h('main', {},
      state.flash && h('div', { class: `msg ${state.flash.isError ? 'err' : ''}` }, state.flash.text),
      state.tab === 'settings'
        ? settingsView()
        : [
            h('form', { class: 'add', onsubmit: (ev) => { ev.preventDefault(); addLink(link.value); } }, link, h('button', { class: 'primary' }, 'Add')),
            state.tab === 'updates' && updates.length > 0 && h('div', { class: 'row', style: 'margin:0 0 12px' }, h('button', { class: 'plain', onclick: () => act(() => api('POST', '/updates/seen', {}).then(load)) }, 'Mark all as seen')),
            filters,
            list,
          ],
    ),
  ];
}

function addLink(url, status) {
  return act(() => api('PUT', '/library', { work: { url }, ...(status ? { status } : {}) }), (entry) => {
    replaceEntry(entry);
    state.tab = entry.status;
    state.flash = { text: `Added to "${STATUSES.find(([v]) => v === entry.status)[1]}".`, isError: false };
  });
}

function render() {
  const view = location.pathname === '/privacy' ? privacyView() : state.token && state.user ? mainView() : authView();
  fill(root, view);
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
      if (state.token) state.flash = { text: e.message, isError: true };
    }
  }
  // Opened from a phone's share sheet (see manifest share_target).
  if (location.pathname === '/share') {
    const url = sharedUrl(new URLSearchParams(location.search));
    history.replaceState(null, '', '/');
    if (url && state.token && state.user) await addLink(url);
    else if (url) state.flash = { text: 'Sign in, then share the link again.', isError: false };
  }
  render();
}

if ('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js').catch(() => {});
start();
