import type { WorkMeta, WorkRef } from '@fic-hoard/core';
import { authenticate, countInvitesBy, createInvite, deleteInvite, endIdleSessions, hashPassword, issueToken, listInvites, unusedInvite, useInvite, verifyPasswordOf } from './auth.ts';
import type { User } from './auth.ts';
import { observe, resetWork } from './catalogue.ts';
import { ASPECTS, SIGNALS, SORTS, clearSignal, forgetSavedSearch, getExclusions, getSavedSearches, keepSavedSearch, listFandoms, listNames, listSignals, nextParts, recommend, searchCatalogue, setExclusions, setSignal } from './discover.ts';
import { COPY_DAYS, removeCopies, tx } from './db.ts';
import type { Db } from './db.ts';
import { HttpError, RateLimiter, Router, bad, json, notFound } from './http.ts';
import { FFN_PAGE, FFN_SECTIONS, MOST_CHOICES, MOST_LISTED_AT_ONCE, ffnFandom, keepFfnChoices, keepFfnFandoms } from './names.ts';
import type { FfnSection } from './names.ts';
import { deleteAccount, downstream, findUser, listPeople, setSuspended, signOutEverywhere } from './people.ts';
import { forgetOldPlaces, rememberPlace, signedInFrom } from './places.ts';
import { serveStatic } from './static.ts';
import type { WebFiles } from './static.ts';
import { STATUSES, exportAccount, getEntry, importEntries, previewImport, listLibrary, listUpdates, lookupEntries, markSeen, patchEntry, readingLog, removeEntry, reportProgress, setPlace, upsertEntry } from './library.ts';
import type { ImportItem } from './library.ts';
import { choiceList, eventTime, isObj, oneOf, optInt, optStr, str, workMeta, workRef } from './validate.ts';

export interface AppOptions {
  db: Db;
  /** Clock, injectable for tests. */
  now?: () => Date;
  /** Who may create an account: anyone, holders of an invite code, or nobody. Said every time: a
   * server started from its settings takes it from signupFromEnv, whose default is "invite". */
  signup: SignupMode;
  /** How to reach whoever runs this instance; shown on the privacy page. */
  contact?: string;
  /** Usernames who run this instance: they can invite without limit and manage accounts. */
  admins?: string[];
  /** How many invites every other account may make. Default 0: only admins invite. */
  invitesPerUser?: number;
  /** The web app's files; when given, every path outside /v1 serves it. */
  web?: WebFiles;
}

export type SignupMode = 'open' | 'invite' | 'closed';

/** How sign-up works on a server started from its settings: SIGNUP, else "invite". A new server is
 * not open to whoever finds its address until the person running it says so. ALLOW_SIGNUP=0 is the
 * older spelling of "closed". */
export function signupFromEnv(env: Record<string, string | undefined>): SignupMode {
  const mode = env.ALLOW_SIGNUP === '0' ? 'closed' : (env.SIGNUP ?? 'invite');
  if (mode !== 'open' && mode !== 'invite' && mode !== 'closed') throw new Error(`SIGNUP must be open, invite or closed (got "${mode}")`);
  return mode;
}

const USERNAME = /^[A-Za-z0-9_-]{3,30}$/;

export function createApp(opts: AppOptions) {
  const { db } = opts;
  const clock = opts.now ?? (() => new Date());
  const now = () => clock().toISOString();
  const router = new Router<User>((req) => authenticate(db, req, now()));
  // A copy of the database kept before a change of its layout (db.ts openDb) holds everyone as they
  // were: it goes after COPY_DAYS days (looked for when the server starts, then at most hourly), and
  // every one goes once an account is deleted, which would otherwise live on in it.
  const removeCopiesMadeBefore = (before: Date | undefined, why: string) => {
    try {
      for (const { path, error } of removeCopies(db, before)) {
        if (error === undefined) console.log(`removed ${path}: ${why}`);
        else console.error(`could not remove ${path} (${why}): ${error}`);
      }
    } catch (error) {
      console.error(`could not look for the copies of the database kept before a change of its layout (${why}): ${(error as Error).message}`);
    }
  };
  // The places a person signed in from (places.ts) are forgotten on the same rounds: a place
  // signed in from long enough ago is not known from that moment, and its note goes on the next.
  let lookedForWhatIsOld = 0;
  const removeWhatIsOld = () => {
    lookedForWhatIsOld = clock().getTime();
    removeCopiesMadeBefore(new Date(lookedForWhatIsOld - COPY_DAYS * 86_400_000), `kept ${COPY_DAYS} days`);
    forgetOldPlaces(db, now());
  };
  removeWhatIsOld();
  // What has run out goes when the server starts, and again before sign-ins are listed or counted.
  endIdleSessions(db, now());
  const signupLimit = new RateLimiter(10, 60 * 60_000);
  // Guessing is counted three ways, because each alone can be walked around: one address trying
  // one account, one address trying many accounts, and many addresses trying one account.
  const loginLimit = new RateLimiter(10, 15 * 60_000);
  const loginByAddress = new RateLimiter(40, 15 * 60_000);
  const loginByName = new RateLimiter(60, 15 * 60_000);
  // A token holder asking "is this the password?" (deleting the account, changing the password).
  const passwordLimit = new RateLimiter(10, 15 * 60_000);
  // Each account's share of the one server: what it may write (each write can add to the shared
  // catalogue, which is not tied to who sent it), and the searches that cost the most to answer.
  // Far above what reading, a browser script on a listing, an import or a bridge needs.
  const busy = 'Too many requests from this account. Try again in a minute.';
  const writeLimit = new RateLimiter(240, 60_000, busy);
  const searchLimit = new RateLimiter(60, 60_000, busy);
  const writes = (user: User) => writeLimit.hit(String(user.id), clock().getTime());
  const searches = (user: User) => searchLimit.hit(String(user.id), clock().getTime());

  const admins = new Set((opts.admins ?? []).map((a) => a.toLowerCase()));
  const isAdmin = (user: User) => admins.has(user.username.toLowerCase());
  const invitesPerUser = Math.max(0, Math.floor(opts.invitesPerUser ?? 0));
  /**
   * What only the person themself may do, signed in with their password: a token made for a
   * device or a bridge works in their own hoard and nowhere else, whoever comes to hold it.
   */
  const requireSession = (user: User) => {
    if (user.kind !== 'session') throw new HttpError(403, 'not_allowed', 'A device token cannot do that. Sign in with your password.');
  };
  /** A password given and right: where its hash was made at an older cost, it is made again at today's. */
  const rehashIfStale = async (userId: number, password: string, stored: string, stale: boolean) => {
    if (!stale) return;
    // (Only if it is still that hash: a password changed meanwhile is not undone.)
    db.prepare('UPDATE users SET pw_hash = ? WHERE id = ? AND pw_hash = ?').run(await hashPassword(password), userId, stored);
  };
  const checkPassword = async (user: User, given: unknown, name = 'password') => {
    passwordLimit.hit(String(user.id), clock().getTime());
    const password = str(given, name, 200);
    const row = db.prepare('SELECT pw_hash FROM users WHERE id = ?').get(user.id) as { pw_hash: string };
    const { ok, stale } = await verifyPasswordOf(password, row.pw_hash);
    if (!ok) throw new HttpError(401, 'bad_credentials', 'Wrong password.');
    await rehashIfStale(user.id, password, row.pw_hash, stale);
  };
  const requireAdmin = (user: User) => {
    requireSession(user);
    if (!isAdmin(user)) throw new HttpError(403, 'not_allowed', 'Only the people who run this server can do that.');
  };

  const refFromParams = (p: Record<string, string>): WorkRef => workRef({ site: p.site, siteWorkId: p.id });

  const { signup } = opts;

  router.on('GET', '/v1/health', () => ({ ok: true, signup, contact: opts.contact ?? null }), { auth: false });

  // --- Accounts -------------------------------------------------------------

  router.on('POST', '/v1/accounts', async ({ body, ip }) => {
    if (signup === 'closed') throw new HttpError(403, 'signup_closed', 'This server is not accepting new accounts.');
    signupLimit.hit(ip, clock().getTime());
    const invite = signup === 'invite' ? str(body.invite, 'invite', 100) : undefined;
    const username = str(body.username, 'username', 30, 3);
    if (!USERNAME.test(username)) throw bad('"username" may use letters, digits, "_" and "-".');
    const password = str(body.password, 'password', 200, 10);
    const email = optStr(body.email, 'email', 254);
    if (email && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) throw bad('"email" does not look like an email address.');
    const at = now();
    // The invite is looked at first: without one, nothing is said about which names are taken,
    // and no password is hashed (the costly step) for someone with no way in.
    const invited = invite === undefined ? undefined : unusedInvite(db, invite);
    if (invite !== undefined && !invited) throw new HttpError(403, 'bad_invite', 'That invite code is not valid, or has been used.');
    const hash = await hashPassword(password);
    const made = tx(db, () => {
      if (db.prepare('SELECT 1 FROM users WHERE username = ?').get(username)) throw new HttpError(409, 'username_taken', 'That username is taken.');
      // A name on the admin list carries the running of the server with it. It can be taken by the
      // first account on a new server, or with an invite made from the command line: not by whoever asks first.
      if (admins.has(username.toLowerCase()) && invited?.createdBy !== null && db.prepare('SELECT 1 FROM users LIMIT 1').get()) throw new HttpError(409, 'username_taken', 'That username is taken.');
      const r = db.prepare('INSERT INTO users (username, pw_hash, email, created_at) VALUES (?, ?, ?, ?)').run(username, hash, email ?? null, at);
      // Inside the transaction: a bad code rolls the new account back.
      if (invite !== undefined && !useInvite(db, invite, Number(r.lastInsertRowid), at)) throw new HttpError(403, 'bad_invite', 'That invite code is not valid, or has been used.');
      const { token } = issueToken(db, Number(r.lastInsertRowid), 'session', 'sign-up', at);
      return { id: Number(r.lastInsertRowid), token };
    });
    // A new account is signed in where it was made: its first place.
    await rememberPlace(db, made.id, ip, at);
    return json({ username, token: made.token }, 201);
  }, { auth: false });

  router.on('POST', '/v1/sessions', async ({ body, ip }) => {
    const username = str(body.username, 'username', 30);
    const password = str(body.password, 'password', 200);
    const at = clock().getTime();
    const name = username.toLowerCase();
    loginLimit.hit(`${ip}|${name}`, at);
    loginByAddress.hit(ip, at);
    const row = db.prepare('SELECT id, username, pw_hash, disabled_at FROM users WHERE username = ?').get(username) as { id: number; username: string; pw_hash: string; disabled_at: string | null } | undefined;
    // A name's tries are counted whoever makes them: that alone lets anyone who knows a name keep
    // its owner out, by using them up with wrong passwords. So once they are used up, a try from
    // a place the owner has signed in from still goes on to the password (what one address may
    // try at one name, above, is its limit there). From anywhere else it is refused unlooked at,
    // as before, the right password too: the name's tries are all a stranger may guess with.
    if (!loginByName.spent(name, at)) loginByName.hit(name, at);
    else if (!(await signedInFrom(db, row?.id, ip, now()))) throw loginByName.refusal();
    const { ok, stale } = await verifyPasswordOf(password, row?.pw_hash);
    if (!ok || !row) throw new HttpError(401, 'bad_credentials', 'Wrong username or password.');
    if (row.disabled_at) throw new HttpError(403, 'suspended', 'This account has been suspended by the people who run this server.');
    await rehashIfStale(row.id, password, row.pw_hash, stale);
    await rememberPlace(db, row.id, ip, now());
    const { token } = issueToken(db, row.id, 'session', optStr(body.device, 'device', 100) ?? 'sign-in', now());
    return json({ username: row.username, token }, 201);
  }, { auth: false });

  router.on('DELETE', '/v1/sessions/current', ({ user }) => {
    db.prepare('DELETE FROM tokens WHERE id = ?').run(user.tokenId);
  });

  router.on('DELETE', '/v1/sessions/others', ({ user }) => {
    requireSession(user);
    endIdleSessions(db, now());
    return { ended: signOutEverywhere(db, user.id, user.tokenId) };
  });

  // A new password also ends every other browser session: whoever had the old one is out.
  router.on('POST', '/v1/account/password', async ({ user, body }) => {
    requireSession(user);
    await checkPassword(user, body.current, 'current');
    const password = str(body.password, 'password', 200, 10);
    const hash = await hashPassword(password);
    // Device tokens go too when asked: one made by someone who had the password would outlive it.
    // Left out, they keep working (a bridge on a reader's own e-reader would stop with them).
    const withdrawTokens = body.withdrawTokens === true;
    return tx(db, () => {
      endIdleSessions(db, now());
      db.prepare('UPDATE users SET pw_hash = ? WHERE id = ?').run(hash, user.id);
      const ended = signOutEverywhere(db, user.id, user.tokenId);
      const withdrawn = withdrawTokens ? Number(db.prepare("DELETE FROM tokens WHERE user_id = ? AND kind = 'api'").run(user.id).changes) : 0;
      return { ended, withdrawn };
    });
  });

  // A device token reaches the hoard and nothing else: not the email address, which only the
  // account's own sign-ins are told.
  router.on('GET', '/v1/account', ({ user }) => ({
    ...(db.prepare(`SELECT username, ${user.kind === 'session' ? 'email, ' : ''}rec_opt_in AS recOptIn, created_at AS createdAt FROM users WHERE id = ?`).get(user.id) as object),
    admin: isAdmin(user),
    // How many more invites this account may make: null = no limit.
    invitesLeft: isAdmin(user) ? null : Math.max(0, invitesPerUser - countInvitesBy(db, user.id)),
  }));

  // --- Invites (for the people who run the instance) -------------------------------

  router.on('GET', '/v1/invites', ({ user }) => {
    requireSession(user);
    return { invites: listInvites(db, isAdmin(user) ? undefined : user.id) };
  });

  router.on('POST', '/v1/invites', ({ user, body }) => {
    requireSession(user);
    if (!isAdmin(user) && countInvitesBy(db, user.id) >= invitesPerUser) throw new HttpError(403, 'not_allowed', invitesPerUser ? 'You have used all your invites.' : 'Only the people who run this server can invite.');
    const note = optStr(body.note, 'note', 100) ?? null;
    return json({ code: createInvite(db, note, now(), user.id), note }, 201);
  });

  router.on('DELETE', '/v1/invites/:id', ({ user, params }) => {
    requireSession(user);
    if (!deleteInvite(db, Number(params.id) || 0, isAdmin(user) ? undefined : user.id)) throw notFound('No unused invite with that id.');
  });

  // --- Running the instance: people -----------------------------------------------
  // Shows account facts only (never a library). Admins cannot act on themselves or each other.

  const target = (user: User, username: string) => {
    requireAdmin(user);
    const found = findUser(db, username ?? '');
    if (!found) throw notFound('No such account.');
    if (found.id === user.id) throw new HttpError(403, 'not_allowed', 'Use the Account screen for your own account.');
    if (admins.has(found.username.toLowerCase())) throw new HttpError(403, 'not_allowed', 'That account helps run this server. Remove it from the admin list first.');
    return found;
  };

  router.on('GET', '/v1/admin/people', ({ user }) => {
    requireAdmin(user);
    return { people: listPeople(db, (name) => admins.has(name.toLowerCase())) };
  });

  router.on('POST', '/v1/admin/people/:username/suspend', ({ user, params, body }) => {
    const who = target(user, params.username!);
    tx(db, () => setSuspended(db, who.id, body.suspended !== false, now()));
    return { username: who.username, suspended: body.suspended !== false };
  });

  router.on('POST', '/v1/admin/people/:username/sign-out', ({ user, params }) => {
    const who = target(user, params.username!);
    return { username: who.username, ended: signOutEverywhere(db, who.id) };
  });

  // What is held of one fic, forgotten, for real reports to fill in again: for details that are wrong,
  // or were sent to mislead (reports are not tied to who sent them, so they cannot be undone one by one).
  router.on('POST', '/v1/admin/works/:site/:id/reset', ({ user, params }) => {
    requireAdmin(user);
    if (!tx(db, () => resetWork(db, refFromParams(params)))) throw notFound('No such fic is known here.');
    return { reset: true };
  });

  // ?invited=1 also removes everyone this account let in, and everyone they let in.
  router.on('DELETE', '/v1/admin/people/:username', ({ user, params, url }) => {
    const who = target(user, params.username!);
    const deleted = tx(db, () => {
      const ids = [who.id, ...(url.searchParams.get('invited') === '1' ? downstream(db, who.id) : [])];
      const names = ids.map((id) => (db.prepare('SELECT username FROM users WHERE id = ?').get(id) as { username: string }).username);
      const kept = names.filter((n) => admins.has(n.toLowerCase()) || n.toLowerCase() === user.username.toLowerCase());
      if (kept.length) throw new HttpError(403, 'not_allowed', `That would remove ${kept.join(', ')}, who helps run this server.`);
      for (const id of ids) deleteAccount(db, id);
      return { deleted: names };
    });
    removeCopiesMadeBefore(undefined, 'an account was deleted');
    return deleted;
  });

  // (The email address, every sign-in and token, and every invite with its note: not for a device token.)
  router.on('GET', '/v1/account/export', ({ user }) => {
    requireSession(user);
    return exportAccount(db, user.id);
  });

  router.on('DELETE', '/v1/account', async ({ user, body }) => {
    requireSession(user);
    await checkPassword(user, body.password);
    // While a name is on the admin list, deleting its account would leave the name, and the
    // running of the server with it, for the next person to sign up as.
    if (isAdmin(user)) throw new HttpError(403, 'not_allowed', 'This account helps run this server. Take it off the admin list first.');
    tx(db, () => deleteAccount(db, user.id));
    removeCopiesMadeBefore(undefined, 'an account was deleted');
  });

  // --- API tokens for devices and bridges -------------------------------------

  router.on('GET', '/v1/tokens', ({ user }) => {
    requireSession(user);
    endIdleSessions(db, now());
    return {
      tokens: db.prepare("SELECT id, name, created_at AS createdAt, last_used_at AS lastUsedAt FROM tokens WHERE user_id = ? AND kind = 'api' ORDER BY id").all(user.id),
      // Browser sessions: how many places are signed in, and which was used last. "Sign out everywhere else" ends the others.
      sessions: db.prepare("SELECT id, name, created_at AS createdAt, last_used_at AS lastUsedAt, id = ? AS current FROM tokens WHERE user_id = ? AND kind = 'session' ORDER BY id").all(user.tokenId, user.id).map((r) => ({ ...r, current: r.current === 1 })),
    };
  });

  router.on('POST', '/v1/tokens', ({ user, body }) => {
    requireSession(user);
    const name = str(body.name, 'name', 100);
    const { id, token } = issueToken(db, user.id, 'api', name, now());
    return json({ id, name, token }, 201);
  });

  router.on('DELETE', '/v1/tokens/:id', ({ user, params }) => {
    requireSession(user);
    const r = db.prepare("DELETE FROM tokens WHERE id = ? AND user_id = ? AND kind = 'api'").run(Number(params.id) || 0, user.id);
    if (r.changes === 0) throw notFound('No such token.');
  });

  // --- Library ------------------------------------------------------------------

  router.on('GET', '/v1/library', ({ user, url }) => {
    const status = url.searchParams.get('status');
    return { entries: listLibrary(db, user.id, status ? oneOf(status, 'status', STATUSES) : undefined) };
  });

  router.on('PUT', '/v1/library', ({ user, body }) => {
    writes(user);
    const ref = workRef(body.work);
    const status = body.status === undefined ? undefined : oneOf(body.status, 'status', STATUSES);
    const at = now();
    return tx(db, () => {
      if (body.meta !== undefined) observe(db, sameWork(workMeta(body.meta, 'meta', clock()), ref), at);
      return upsertEntry(db, user.id, ref, status, at);
    });
  });

  // Many fics at once: links found in a list, or another tracker's export. Adds; never changes a fic already hoarded.
  router.on('POST', '/v1/library/import', ({ user, body }) => {
    writes(user);
    if (!Array.isArray(body.works) || body.works.length < 1 || body.works.length > 500) throw bad('"works" must be a list of 1 to 500 works.');
    const shelf = body.status === undefined ? 'to_read' : oneOf(body.status, 'status', STATUSES);
    const at = now();
    const items: ImportItem[] = [];
    const metas: WorkMeta[] = [];
    const unsupported: string[] = [];
    body.works.forEach((w: unknown, i: number) => {
      const name = `works[${i}]`;
      if (!isObj(w) || !isObj(w.work)) throw bad(`"${name}" must be an object with "work".`);
      let ref: WorkRef;
      try {
        ref = workRef(w.work, `${name}.work`);
      } catch {
        // A link to somewhere else in a long list is not a reason to refuse the list: it is counted and named.
        unsupported.push(String(w.work.url ?? `${String(w.work.site)}:${String(w.work.siteWorkId)}`).slice(0, 300));
        return;
      }
      items.push({
        ref,
        status: w.status === undefined ? undefined : oneOf(w.status, `${name}.status`, STATUSES),
        chapter: optInt(w.chapter, `${name}.chapter`, 0, 100_000),
        rating: optInt(w.rating, `${name}.rating`, 1, 5),
        note: optStr(w.note, `${name}.note`, 5000),
      });
      // What the other place knew about the fic is taken when it is well formed, and passed over when not.
      if (w.meta !== undefined) {
        try {
          metas.push(sameWork(workMeta(w.meta, `${name}.meta`, clock()), ref));
        } catch { /* the fic is still imported, by its link */ }
      }
    });
    const others = { unsupported: unsupported.slice(0, 50), unsupportedCount: unsupported.length };
    // Asked first, before anything is brought in: what would this do?
    if (body.dryRun === true) return { ...previewImport(db, user.id, items), ...others };
    return tx(db, () => {
      for (const meta of metas) observe(db, meta, at);
      return { ...importEntries(db, user.id, items, shelf, at), ...others };
    });
  });

  router.on('POST', '/v1/library/lookup', ({ user, body }) => {
    if (!Array.isArray(body.works) || body.works.length > 200) throw bad('"works" must be a list of at most 200 works.');
    return { entries: lookupEntries(db, user.id, body.works.map((w, i) => workRef(w, `works[${i}]`))) };
  });

  // (Whose moves they are is told to nobody else: there is no way to ask for another reader's.)
  router.on('GET', '/v1/reads', ({ user }) => readingLog(db, user.id));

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

  // Where the reader stopped inside a chapter, so that any of their devices can open it there.
  router.on('PUT', '/v1/library/:site/:id/place', ({ user, params, body }) => {
    writes(user);
    const chapter = optInt(body.chapter, 'chapter', 1, 100_000);
    const fraction = body.fraction;
    if (chapter === undefined) throw bad('Send "chapter": the chapter the place is in.');
    if (typeof fraction !== 'number' || !(fraction >= 0 && fraction <= 1)) throw bad('"fraction" must be a number from 0 to 1.');
    return tx(db, () => setPlace(db, user.id, refFromParams(params), chapter, fraction, eventTime(body.at, clock())));
  });

  // --- Progress: the one entry point for every client ---------------------------

  router.on('POST', '/v1/progress', ({ user, body }) => {
    writes(user);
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
      ifHoarded: body.ifHoarded === true,
      at: eventTime(body.at, clock()),
      client: optStr(body.client, 'client', 60),
    };
    const at = now();
    return tx(db, () => {
      if (body.meta !== undefined) observe(db, sameWork(workMeta(body.meta, 'meta', clock()), ref), at);
      return reportProgress(db, user.id, input);
    });
  });

  // --- Observations: what clients saw while browsing ------------------------------

  router.on('POST', '/v1/observations', ({ user, body }) => {
    writes(user);
    if (!Array.isArray(body.works) || body.works.length === 0 || body.works.length > 100) throw bad('"works" must be a list of 1-100 works.');
    const metas = body.works.map((w, i) => workMeta(w, `works[${i}]`, clock()));
    const at = now();
    tx(db, () => {
      for (const m of metas) observe(db, m, at);
    });
    return { accepted: metas.length };
  });

  // --- Discover: search the catalogue, recommendations, and what steers them ---------

  router.on('GET', '/v1/discover/search', ({ user, url }) => {
    searches(user);
    const q = url.searchParams;
    const complete = q.get('complete');
    const sort = q.get('sort');
    return searchCatalogue(db, user.id, {
      q: q.get('q') ?? undefined,
      fandom: q.get('fandom') || undefined,
      site: q.get('site') || undefined,
      complete: complete === null || complete === '' ? undefined : complete === '1',
      sort: sort ? oneOf(sort, 'sort', SORTS) : undefined,
      hideMine: q.get('hideMine') === '1',
      limit: page(q.get('limit'), 20, 1, MOST_LISTED),
      offset: page(q.get('offset'), 0, 0, 1_000_000),
    });
  });

  router.on('GET', '/v1/discover/next-parts', ({ user }) => {
    searches(user);
    return { parts: nextParts(db, user.id) };
  });

  router.on('GET', '/v1/discover/fandoms', () => ({ fandoms: listFandoms(db) }));

  router.on('GET', '/v1/discover/names', ({ url }) => {
    const q = url.searchParams;
    return {
      names: listNames(db, {
        kind: oneOf(q.get('kind') ?? '', 'kind', ['character', 'relationship', 'tag', 'category', 'warning'] as const),
        fandom: q.get('fandom') || undefined,
        q: q.get('q') ?? undefined,
        limit: page(q.get('limit'), 12, 1, MOST_LISTED),
      }),
    };
  });

  // --- Names: what the sites call things, as readers came across them --------------------

  router.on('GET', '/v1/names/ffn/fandom', ({ user, url }) => {
    searches(user);
    const q = url.searchParams;
    const sections = q.get('sections')?.split(',');
    if (!sections || new Set(sections).size !== sections.length || !sections.every((s) => (FFN_SECTIONS as readonly string[]).includes(s))) {
      throw bad(`"sections" must be 1-${FFN_SECTIONS.length} of FanFiction.Net's sections, each once.`);
    }
    return ffnFandom(db, str(q.get('name'), 'name', 300), sections as FfnSection[], clock());
  });

  router.on('POST', '/v1/names/ffn/fandoms', ({ user, body }) => {
    writes(user);
    const section = oneOf(body.section, 'section', FFN_SECTIONS);
    if (!Array.isArray(body.fandoms) || body.fandoms.length > MOST_LISTED_AT_ONCE) throw bad(`"fandoms" must be a list of at most ${MOST_LISTED_AT_ONCE}.`);
    const fandoms = body.fandoms.map((f: unknown, i) => {
      const where = `fandoms[${i}]`;
      if (!isObj(f)) throw bad(`"${where}" must be a fandom: its name and its page.`);
      const page = str(f.page, `${where}.page`, 320);
      if (!FFN_PAGE.test(page) || !page.startsWith(`/${section}/`)) throw bad(`"${where}.page" must be a fandom's page in the section: /${section}/<name>/.`);
      return { name: str(f.name, `${where}.name`, 300), page };
    });
    if (typeof body.whole !== 'boolean') throw bad('"whole" must be true or false.');
    // (A list read with nothing in it is not a section's: every section has some. Taken as whole,
    // it would say that the section has none of them, to every device, for days.)
    if (body.whole && !fandoms.length) throw bad('"fandoms" must not be empty in a whole list: every section has some.');
    keepFfnFandoms(db, section, fandoms, body.whole, clock());
    return { kept: fandoms.length };
  });

  router.on('PUT', '/v1/names/ffn/choices', ({ user, body }) => {
    writes(user);
    const page = str(body.page, 'page', 320);
    if (!FFN_PAGE.test(page)) throw bad('"page" must be a fandom\'s page on FanFiction.Net: /<section>/<name>/.');
    const choices = { languages: choiceList(body.languages, 'languages', MOST_CHOICES), characters: choiceList(body.characters, 'characters', MOST_CHOICES) };
    return { kept: keepFfnChoices(db, page, choices, clock()) };
  });

  router.on('GET', '/v1/discover/recommendations', ({ user, url }) => {
    searches(user);
    const complete = url.searchParams.get('complete');
    return recommend(db, user.id, {
      limit: page(url.searchParams.get('limit'), 20, 1, MOST_LISTED),
      offset: page(url.searchParams.get('offset'), 0, 0, 1_000_000),
      complete: complete === null || complete === '' ? undefined : complete === '1',
    });
  });

  router.on('GET', '/v1/signals', ({ user }) => ({ signals: listSignals(db, user.id) }));

  router.on('PUT', '/v1/signals/:site/:id', ({ user, params, body }) => {
    writes(user);
    const change: Parameters<typeof setSignal>[3] = {};
    if (body.signal !== undefined) change.signal = body.signal === null ? null : oneOf(body.signal, 'signal', SIGNALS);
    if (body.aspects !== undefined) {
      if (!Array.isArray(body.aspects)) throw bad('"aspects" must be a list.');
      if (body.aspects.length > ASPECTS.length * 4) throw bad('"aspects" has too many items.');
      change.aspects = [...new Set(body.aspects.map((a) => oneOf(a, 'aspects', ASPECTS)))];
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

  // --- Saved searches: Browse's searches a reader keeps, to come back to --------------

  router.on('GET', '/v1/saved-searches', ({ user }) => ({ searches: getSavedSearches(db, user.id) }));

  // One at a time, named in the body (a name can be anything, "/" and ".." too).
  router.on('POST', '/v1/saved-searches', ({ user, body }) => {
    writes(user);
    if (body.places !== undefined && (!Array.isArray(body.places) || body.places.length > 20)) throw bad('"places" must be a list of at most 20.');
    const search = {
      name: str(body.name, 'name', 100),
      q: str(body.q ?? '', 'q', 1000, 0),
      filters: str(body.filters ?? '', 'filters', 4000, 0),
      // The app's own names for an order and a place: a newer app may know more of them.
      sort: word(body.sort, 'sort'),
      places: [...new Set(((body.places as unknown[] | undefined) ?? []).map((p, i) => word(p, `places[${i}]`)))],
    };
    return { searches: tx(db, () => keepSavedSearch(db, user.id, search)) };
  });

  router.on('DELETE', '/v1/saved-searches', ({ user, body }) => {
    writes(user);
    return { searches: tx(db, () => forgetSavedSearch(db, user.id, str(body.name, 'name', 100))) };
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
      if (clock().getTime() - lookedForWhatIsOld >= 3_600_000) removeWhatIsOld();
      const path = new URL(req.url).pathname;
      if (opts.web && !path.startsWith('/v1/') && (req.method === 'GET' || req.method === 'HEAD')) return Promise.resolve(serveStatic(opts.web, path, req.headers));
      return router.handle(req, ip);
    },
  };
}

/** A whole number from a query string, kept inside its range ("1.5", "Infinity" and "x" are not errors, only wrong). */
/** The most a list answers with at a time, whatever `limit` asks for. (docs/API.md says it too: a test holds the two together.) */
export const MOST_LISTED = 50;

/** A name the app gives a thing (an order, a place to search): letters and digits, at most 30. */
function word(v: unknown, name: string): string {
  if (typeof v !== 'string' || !/^[A-Za-z0-9]{1,30}$/.test(v)) throw bad(`"${name}" must be a word of letters and digits.`);
  return v;
}

function page(given: string | null, fallback: number, min: number, max: number): number {
  const n = Math.trunc(Number(given));
  return Number.isFinite(n) && given !== null && given !== '' ? Math.min(max, Math.max(min, n)) : fallback;
}

/** Metadata attached to a request must describe the work the request is about. */
function sameWork<T extends WorkRef>(meta: T, ref: WorkRef): T {
  if (meta.site !== ref.site || meta.siteWorkId !== ref.siteWorkId) throw bad('"meta" describes a different work.');
  return meta;
}

