import { createHash, randomBytes, scrypt, timingSafeEqual } from 'node:crypto';
import type { ScryptOptions } from 'node:crypto';
import type { Db } from './db.ts';

export interface User {
  id: number;
  username: string;
  /** The token used for this request. */
  tokenId: number;
  /**
   * How that token came to be: 'session' = the person signed in with their password;
   * 'api' = a token they made for a device or a bridge, which works in their own hoard only.
   */
  kind: 'session' | 'api';
}

/**
 * How hard a password is made to guess: one of OWASP's equal minimums for scrypt (N=2^14, r=8,
 * p=5, as strong as N=2^17 with p=1), chosen for its 16 MiB a hash rather than 128 MiB, on a small
 * home server where several may be worked out at once. A hash made at another cost is made again,
 * at this one, the next time its password is given.
 */
export const SCRYPT = { N: 2 ** 14, r: 8, p: 5 } as const;
const KEY_LEN = 64;

/** scrypt, off the one thread that answers everyone (in the pool Node keeps for such work). */
export const derive = (password: string, salt: Buffer, length: number, cost: ScryptOptions) =>
  new Promise<Buffer>((done, fail) => scrypt(password, salt, length, { ...cost, maxmem: 64 * 1024 * 1024 }, (e, key) => (e ? fail(e) : done(key))));

export async function hashPassword(password: string): Promise<string> {
  const salt = randomBytes(16);
  const key = await derive(password, salt, KEY_LEN, SCRYPT);
  return `scrypt$${SCRYPT.N}$${SCRYPT.r}$${SCRYPT.p}$${salt.toString('base64')}$${key.toString('base64')}`;
}

/** Whether `password` is the one `stored` was made from; and whether `stored` was made at another cost than today's. */
export async function verifyPassword(password: string, stored: string): Promise<{ ok: boolean; stale: boolean }> {
  const [scheme, n, r, p, salt, key] = stored.split('$');
  if (scheme !== 'scrypt' || !n || !r || !p || !salt || !key) return { ok: false, stale: false };
  const want = Buffer.from(key, 'base64');
  const got = await derive(password, Buffer.from(salt, 'base64'), want.length, { N: Number(n), r: Number(r), p: Number(p) });
  const stale = Number(n) !== SCRYPT.N || Number(r) !== SCRYPT.r || Number(p) !== SCRYPT.p;
  return { ok: timingSafeEqual(got, want), stale };
}

/**
 * Check a password for an account that may not exist. The work is done either way, so how
 * long a refusal takes does not say whether the username is real.
 */
let nobody: Promise<string> | undefined;
export async function verifyPasswordOf(password: string, stored: string | undefined): Promise<{ ok: boolean; stale: boolean }> {
  nobody ??= hashPassword(randomBytes(18).toString('base64'));
  const said = await verifyPassword(password, stored ?? (await nobody));
  return { ok: stored !== undefined && said.ok, stale: said.stale };
}

/** A browser session nobody has used for this long is over: a copied token does not work for ever. */
export const SESSION_IDLE_DAYS = 90;

const hashToken = (token: string) => createHash('sha256').update(token).digest('hex');

/**
 * Removes every browser session that has run out (unused for SESSION_IDLE_DAYS). One is otherwise
 * removed only when it is presented again, and one never used again would stay, listed and counted
 * as a place still signed in.
 */
export function endIdleSessions(db: Db, now: string): void {
  const before = new Date(Date.parse(now) - SESSION_IDLE_DAYS * 86_400_000).toISOString();
  db.prepare("DELETE FROM tokens WHERE kind = 'session' AND COALESCE(last_used_at, created_at) < ?").run(before);
}

/** Create a token and return it. This is the only time the token itself exists server-side. */
export function issueToken(db: Db, userId: number, kind: 'session' | 'api', name: string, now: string): { id: number; token: string } {
  const token = `fh_${randomBytes(32).toString('base64url')}`;
  const r = db.prepare('INSERT INTO tokens (user_id, kind, name, hash, created_at) VALUES (?, ?, ?, ?, ?)').run(userId, kind, name, hashToken(token), now);
  return { id: Number(r.lastInsertRowid), token };
}

/** Resolve "Authorization: Bearer fh_..." to a user. */
export function authenticate(db: Db, req: Request, now: string): User | null {
  const m = /^Bearer\s+(fh_[A-Za-z0-9_-]{20,})$/.exec(req.headers.get('authorization') ?? '');
  if (!m) return null;
  const row = db
    .prepare('SELECT t.id AS tokenId, t.kind AS kind, t.created_at AS createdAt, t.last_used_at AS lastUsed, u.id AS id, u.username AS username FROM tokens t JOIN users u ON u.id = t.user_id WHERE t.hash = ? AND u.disabled_at IS NULL')
    .get(hashToken(m[1]!)) as { tokenId: number; kind: 'session' | 'api'; createdAt: string; lastUsed: string | null; id: number; username: string } | undefined;
  if (!row) return null;
  if (row.kind === 'session' && Date.parse(now) - Date.parse(row.lastUsed ?? row.createdAt) > SESSION_IDLE_DAYS * 86_400_000) {
    db.prepare('DELETE FROM tokens WHERE id = ?').run(row.tokenId);
    return null;
  }
  // Day precision is enough to show "last used", and avoids a write on every request.
  if (row.lastUsed?.slice(0, 10) !== now.slice(0, 10)) db.prepare('UPDATE tokens SET last_used_at = ? WHERE id = ?').run(now, row.tokenId);
  return { id: row.id, username: row.username, tokenId: row.tokenId, kind: row.kind };
}

/** Create a single-use invite code and return it (shown once; only its hash is stored). */
export function createInvite(db: Db, note: string | null, now: string, createdBy: number | null = null): string {
  const code = `hoard-${randomBytes(9).toString('base64url')}`;
  db.prepare('INSERT INTO invites (hash, note, created_at, created_by) VALUES (?, ?, ?, ?)').run(hashToken(code), note, now, createdBy);
  return code;
}

export interface InviteRow {
  id: number;
  note: string | null;
  createdAt: string;
  used: boolean;
  /** Who made it (null for invites made from the command line). */
  by: string | null;
  /** Who used it, when it has been used and that account still exists. */
  usedBy: string | null;
}

/** Invites, newest first: all of them, or only those one account made. */
export function listInvites(db: Db, createdBy?: number): InviteRow[] {
  const rows = db
    .prepare(
      `SELECT i.id, i.note, i.created_at AS createdAt, i.used_at AS usedAt, c.username AS by, u.username AS usedBy
       FROM invites i LEFT JOIN users c ON c.id = i.created_by LEFT JOIN users u ON u.id = i.used_by
       ${createdBy === undefined ? '' : 'WHERE i.created_by = ?'} ORDER BY i.id DESC`,
    )
    .all(...(createdBy === undefined ? [] : [createdBy])) as unknown as { id: number; note: string | null; createdAt: string; usedAt: string | null; by: string | null; usedBy: string | null }[];
  return rows.map((r) => ({ id: r.id, note: r.note, createdAt: r.createdAt, used: r.usedAt !== null, by: r.by, usedBy: r.usedBy }));
}

/** Withdraw an invite that nobody has used (optionally only if `createdBy` made it). */
export function deleteInvite(db: Db, id: number, createdBy?: number): boolean {
  return db.prepare(`DELETE FROM invites WHERE id = ? AND used_at IS NULL ${createdBy === undefined ? '' : 'AND created_by = ?'}`).run(...(createdBy === undefined ? [id] : [id, createdBy])).changes === 1;
}

export function countInvitesBy(db: Db, userId: number): number {
  return (db.prepare('SELECT COUNT(*) AS n FROM invites WHERE created_by = ?').get(userId) as { n: number }).n;
}

/** An invite code nobody has used yet: who made it (null = made from the command line). Undefined = no such code. */
export function unusedInvite(db: Db, code: string): { createdBy: number | null } | undefined {
  const row = db.prepare('SELECT created_by AS createdBy FROM invites WHERE hash = ? AND used_at IS NULL').get(hashToken(code.trim())) as { createdBy: number | null } | undefined;
  return row;
}

/** Spend an invite code for a new account. Returns false when it is unknown or already used. */
export function useInvite(db: Db, code: string, userId: number, now: string): boolean {
  const hash = hashToken(code.trim());
  const r = db.prepare('UPDATE invites SET used_at = ?, used_by = ? WHERE hash = ? AND used_at IS NULL').run(now, userId, hash);
  if (r.changes !== 1) return false;
  // Remember who let this account in.
  db.prepare('UPDATE users SET invited_by = (SELECT created_by FROM invites WHERE hash = ?) WHERE id = ?').run(hash, userId);
  return true;
}
