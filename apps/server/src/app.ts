import type { WorkRef } from '@fic-hoard/core';
import { authenticate, createInvite, deleteInvite, hashPassword, issueToken, listInvites, useInvite, verifyPassword } from './auth.ts';
import type { User } from './auth.ts';
import { observe } from './catalogue.ts';
import { ASPECTS, SIGNALS, clearSignal, getExclusions, listFandoms, listSignals, recommend, searchCatalogue, setExclusions, setSignal } from './discover.ts';
import { tx } from './db.ts';
import type { Db } from './db.ts';
import { HttpError, RateLimiter, Router, bad, json, notFound } from './http.ts';
import { serveStatic } from './static.ts';
import type { WebFiles } from './static.ts';
import { STATUSES, exportAccount, getEntry, listLibrary, listUpdates, lookupEntries, markSeen, patchEntry, removeEntry, reportProgress, upsertEntry } from './library.ts';
import { eventTime, oneOf, optInt, optStr, str, workMeta, workRef } from './validate.ts';

export interface AppOptions {
  db: Db;
  /** Clock, injectable for tests. */
  now?: () => Date;
  /** Who may create an account: anyone, holders of an invite code, or nobody. Default "open". */
  signup?: SignupMode;
  /** How to reach whoever runs this instance; shown on the privacy page. */
  contact?: string;
  /** Usernames who run this instance: they can create invite codes. */
  admins?: string[];
  /** The web app's files; when given, every path outside /v1 serves it. */
  web?: WebFiles;
}

export type SignupMode = 'open' | 'invite' | 'closed';

const USERNAME = /^[A-Za-z0-9_-]{3,30}$/;

export function createApp(opts: AppOptions) {
  const { db } = opts;
  const clock = opts.now ?? (() => new Date());
  const now = () => clock().toISOString();
  const router = new Router<User>((req) => authenticate(db, req, now()));
  const signupLimit = new RateLimiter(10, 60 * 60_000);
  const loginLimit = new RateLimiter(10, 15 * 60_000);

  const admins = new Set((opts.admins ?? []).map((a) => a.toLowerCase()));
  const isAdmin = (user: User) => admins.has(user.username.toLowerCase());
  const requireAdmin = (user: User) => {
    if (!isAdmin(user)) throw new HttpError(403, 'not_allowed', 'Only the people who run this server can do that.');
  };

  const refFromParams = (p: Record<string, string>): WorkRef => workRef({ site: p.site, siteWorkId: p.id });

  const signup: SignupMode = opts.signup ?? 'open';

  router.on('GET', '/v1/health', () => ({ ok: true, signup, contact: opts.contact ?? null }), { auth: false });

  // --- Accounts -------------------------------------------------------------

  router.on('POST', '/v1/accounts', ({ body, ip }) => {
    if (signup === 'closed') throw new HttpError(403, 'signup_closed', 'This server is not accepting new accounts.');
    signupLimit.hit(ip, clock().getTime());
    const invite = signup === 'invite' ? str(body.invite, 'invite', 100) : undefined;
    const username = str(body.username, 'username', 30, 3);
    if (!USERNAME.test(username)) throw bad('"username" may use letters, digits, "_" and "-".');
    const password = str(body.password, 'password', 200, 10);
    const email = optStr(body.email, 'email', 254);
    if (email && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) throw bad('"email" does not look like an email address.');
    const at = now();
    return tx(db, () => {
      if (db.prepare('SELECT 1 FROM users WHERE username = ?').get(username)) throw new HttpError(409, 'username_taken', 'That username is taken.');
      const r = db.prepare('INSERT INTO users (username, pw_hash, email, created_at) VALUES (?, ?, ?, ?)').run(username, hashPassword(password), email ?? null, at);
      // Inside the transaction: a bad code rolls the new account back.
      if (invite !== undefined && !useInvite(db, invite, Number(r.lastInsertRowid), at)) throw new HttpError(403, 'bad_invite', 'That invite code is not valid, or has been used.');
      const { token } = issueToken(db, Number(r.lastInsertRowid), 'session', 'sign-up', at);
      return json({ username, token }, 201);
    });
  }, { auth: false });

  router.on('POST', '/v1/sessions', ({ body, ip }) => {
    const username = str(body.username, 'username', 30);
    const password = str(body.password, 'password', 200);
    loginLimit.hit(`${ip}|${username.toLowerCase()}`, clock().getTime());
    const row = db.prepare('SELECT id, username, pw_hash FROM users WHERE username = ?').get(username) as { id: number; username: string; pw_hash: string } | undefined;
    if (!row || !verifyPassword(password, row.pw_hash)) throw new HttpError(401, 'bad_credentials', 'Wrong username or password.');
    const { token } = issueToken(db, row.id, 'session', optStr(body.device, 'device', 100) ?? 'sign-in', now());
    return json({ username: row.username, token }, 201);
  }, { auth: false });

  router.on('DELETE', '/v1/sessions/current', ({ user }) => {
    db.prepare('DELETE FROM tokens WHERE id = ?').run(user.tokenId);
  });

  router.on('GET', '/v1/account', ({ user }) => ({
    ...(db.prepare('SELECT username, email, rec_opt_in AS recOptIn, created_at AS createdAt FROM users WHERE id = ?').get(user.id) as object),
    admin: isAdmin(user),
  }));

  // --- Invites (for the people who run the instance) -------------------------------

  router.on('GET', '/v1/invites', ({ user }) => {
    requireAdmin(user);
    return { invites: listInvites(db) };
  });

  router.on('POST', '/v1/invites', ({ user, body }) => {
    requireAdmin(user);
    const note = optStr(body.note, 'note', 100) ?? null;
    return json({ code: createInvite(db, note, now()), note }, 201);
  });

  router.on('DELETE', '/v1/invites/:id', ({ user, params }) => {
    requireAdmin(user);
    if (!deleteInvite(db, Number(params.id) || 0)) throw notFound('No unused invite with that id.');
  });

  router.on('GET', '/v1/account/export', ({ user }) => exportAccount(db, user.id));

  router.on('DELETE', '/v1/account', ({ user, body }) => {
    const row = db.prepare('SELECT pw_hash FROM users WHERE id = ?').get(user.id) as { pw_hash: string };
    if (!verifyPassword(str(body.password, 'password', 200), row.pw_hash)) throw new HttpError(401, 'bad_credentials', 'Wrong password.');
    // Cascades to tokens, library and reads. Catalogue rows are shared and stay.
    tx(db, () => {
      db.prepare('DELETE FROM signals WHERE user_id = ?').run(user.id);
      db.prepare('DELETE FROM library WHERE user_id = ?').run(user.id);
      db.prepare('DELETE FROM users WHERE id = ?').run(user.id);
    });
  });

  // --- API tokens for devices and bridges -------------------------------------

  router.on('GET', '/v1/tokens', ({ user }) => ({
    tokens: db.prepare("SELECT id, name, created_at AS createdAt, last_used_at AS lastUsedAt FROM tokens WHERE user_id = ? AND kind = 'api' ORDER BY id").all(user.id),
  }));

  router.on('POST', '/v1/tokens', ({ user, body }) => {
    const name = str(body.name, 'name', 100);
    const { id, token } = issueToken(db, user.id, 'api', name, now());
    return json({ id, name, token }, 201);
  });

  router.on('DELETE', '/v1/tokens/:id', ({ user, params }) => {
    const r = db.prepare("DELETE FROM tokens WHERE id = ? AND user_id = ? AND kind = 'api'").run(Number(params.id) || 0, user.id);
    if (r.changes === 0) throw notFound('No such token.');
  });

  // --- Library ------------------------------------------------------------------

  router.on('GET', '/v1/library', ({ user, url }) => {
    const status = url.searchParams.get('status');
    return { entries: listLibrary(db, user.id, status ? oneOf(status, 'status', STATUSES) : undefined) };
  });

  router.on('PUT', '/v1/library', ({ user, body }) => {
    const ref = workRef(body.work);
    const status = body.status === undefined ? undefined : oneOf(body.status, 'status', STATUSES);
    const at = now();
    return tx(db, () => {
      if (body.meta !== undefined) observe(db, sameWork(workMeta(body.meta), ref), at);
      return upsertEntry(db, user.id, ref, status, at);
    });
  });

  router.on('POST', '/v1/library/lookup', ({ user, body }) => {
    if (!Array.isArray(body.works) || body.works.length > 200) throw bad('"works" must be a list of at most 200 works.');
    return { entries: lookupEntries(db, user.id, body.works.map((w, i) => workRef(w, `works[${i}]`))) };
  });

  router.on('GET', '/v1/library/:site/:id', ({ user, params }) => getEntry(db, user.id, refFromParams(params)));

  router.on('PATCH', '/v1/library/:site/:id', ({ user, params, body }) => {
    const patch = {
      status: body.status === undefined ? undefined : oneOf(body.status, 'status', STATUSES),
      rating: body.rating === null ? null : optInt(body.rating, 'rating', 1, 5),
      note: body.note === null ? null : optStr(body.note, 'note', 5000),
    };
    return tx(db, () => patchEntry(db, user.id, refFromParams(params), patch, now()));
  });

  router.on('DELETE', '/v1/library/:site/:id', ({ user, params }) => {
    tx(db, () => removeEntry(db, user.id, refFromParams(params)));
  });

  // --- Progress: the one entry point for every client ---------------------------

  router.on('POST', '/v1/progress', ({ user, body }) => {
    const ref = workRef(body.work);
    const fraction = body.fraction;
    if (fraction !== undefined && (typeof fraction !== 'number' || !(fraction >= 0 && fraction <= 1))) throw bad('"fraction" must be a number from 0 to 1.');
    const input = {
      ref,
      chapter: optInt(body.chapter, 'chapter', 0, 100_000),
      fraction: fraction as number | undefined,
      chaptersInCopy: optInt(body.chaptersInCopy, 'chaptersInCopy', 1, 100_000),
      finished: body.finished === true,
      reread: body.reread === true,
      at: eventTime(body.at, clock()),
      client: optStr(body.client, 'client', 60),
    };
    const at = now();
    return tx(db, () => {
      if (body.meta !== undefined) observe(db, sameWork(workMeta(body.meta), ref), at);
      return reportProgress(db, user.id, input);
    });
  });

  // --- Observations: what clients saw while browsing ------------------------------

  router.on('POST', '/v1/observations', ({ body }) => {
    if (!Array.isArray(body.works) || body.works.length === 0 || body.works.length > 100) throw bad('"works" must be a list of 1-100 works.');
    const metas = body.works.map((w, i) => workMeta(w, `works[${i}]`));
    const at = now();
    tx(db, () => {
      for (const m of metas) observe(db, m, at);
    });
    return { accepted: metas.length };
  });

  // --- Discover: search the catalogue, recommendations, and what steers them ---------

  router.on('GET', '/v1/discover/search', ({ user, url }) => {
    const q = url.searchParams;
    const complete = q.get('complete');
    const sort = q.get('sort');
    return searchCatalogue(db, user.id, {
      q: q.get('q') ?? undefined,
      fandom: q.get('fandom') || undefined,
      site: q.get('site') || undefined,
      complete: complete === null || complete === '' ? undefined : complete === '1',
      sort: sort ? oneOf(sort, 'sort', ['updated', 'longest', 'shortest', 'title'] as const) : undefined,
      limit: Math.min(50, Math.max(1, Number(q.get('limit')) || 20)),
      offset: Math.max(0, Number(q.get('offset')) || 0),
    });
  });

  router.on('GET', '/v1/discover/fandoms', () => ({ fandoms: listFandoms(db) }));

  router.on('GET', '/v1/discover/recommendations', ({ user, url }) => {
    const complete = url.searchParams.get('complete');
    return recommend(db, user.id, { limit: Math.min(50, Math.max(1, Number(url.searchParams.get('limit')) || 20)), complete: complete === null || complete === '' ? undefined : complete === '1' });
  });

  router.on('GET', '/v1/signals', ({ user }) => ({ signals: listSignals(db, user.id) }));

  router.on('PUT', '/v1/signals/:site/:id', ({ user, params, body }) => {
    const change: Parameters<typeof setSignal>[3] = {};
    if (body.signal !== undefined) change.signal = body.signal === null ? null : oneOf(body.signal, 'signal', SIGNALS);
    if (body.aspects !== undefined) {
      if (!Array.isArray(body.aspects)) throw bad('"aspects" must be a list.');
      change.aspects = body.aspects.map((a) => oneOf(a, 'aspects', ASPECTS));
    }
    if (body.hidden !== undefined) change.hidden = body.hidden === true;
    return tx(db, () => setSignal(db, user.id, refFromParams(params), change, now()));
  });

  router.on('DELETE', '/v1/signals/:site/:id', ({ user, params }) => {
    tx(db, () => clearSignal(db, user.id, refFromParams(params)));
  });

  router.on('GET', '/v1/exclusions', ({ user }) => ({ tags: getExclusions(db, user.id) }));

  router.on('PUT', '/v1/exclusions', ({ user, body }) => {
    if (!Array.isArray(body.tags) || body.tags.length > 500) throw bad('"tags" must be a list of at most 500 tags.');
    const tags = body.tags.map((t, i) => str(t, `tags[${i}]`, 200));
    return { tags: tx(db, () => setExclusions(db, user.id, tags)) };
  });

  // --- Updates --------------------------------------------------------------------

  router.on('GET', '/v1/updates', ({ user }) => ({ updates: listUpdates(db, user.id) }));

  router.on('POST', '/v1/updates/seen', ({ user, body }) => {
    let refs: WorkRef[] | undefined;
    if (body.works !== undefined) {
      if (!Array.isArray(body.works) || body.works.length > 1000) throw bad('"works" must be a list.');
      refs = body.works.map((w, i) => workRef(w, `works[${i}]`));
    }
    tx(db, () => markSeen(db, user.id, refs));
  });

  return {
    handle(req: Request, ip = ''): Promise<Response> {
      const path = new URL(req.url).pathname;
      if (opts.web && !path.startsWith('/v1/') && (req.method === 'GET' || req.method === 'HEAD')) return Promise.resolve(serveStatic(opts.web, path));
      return router.handle(req, ip);
    },
  };
}

/** Metadata attached to a request must describe the work the request is about. */
function sameWork<T extends WorkRef>(meta: T, ref: WorkRef): T {
  if (meta.site !== ref.site || meta.siteWorkId !== ref.siteWorkId) throw bad('"meta" describes a different work.');
  return meta;
}

