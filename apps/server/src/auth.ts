import { createHash, randomBytes, scryptSync, timingSafeEqual } from 'node:crypto';
import type { Db } from './db.ts';

export interface User {
  id: number;
  username: string;
  /** The token used for this request. */
  tokenId: number;
}

const SCRYPT = { N: 16384, r: 8, p: 1 };
const KEY_LEN = 64;

export function hashPassword(password: string): string {
  const salt = randomBytes(16);
  const key = scryptSync(password, salt, KEY_LEN, SCRYPT);
  return `scrypt$${SCRYPT.N}$${SCRYPT.r}$${SCRYPT.p}$${salt.toString('base64')}$${key.toString('base64')}`;
}

export function verifyPassword(password: string, stored: string): boolean {
  const [scheme, n, r, p, salt, key] = stored.split('$');
  if (scheme !== 'scrypt' || !n || !r || !p || !salt || !key) return false;
  const want = Buffer.from(key, 'base64');
  const got = scryptSync(password, Buffer.from(salt, 'base64'), want.length, { N: Number(n), r: Number(r), p: Number(p) });
  return timingSafeEqual(got, want);
}

const hashToken = (token: string) => createHash('sha256').update(token).digest('hex');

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
    .prepare('SELECT t.id AS tokenId, t.last_used_at AS lastUsed, u.id AS id, u.username AS username FROM tokens t JOIN users u ON u.id = t.user_id WHERE t.hash = ?')
    .get(hashToken(m[1]!)) as { tokenId: number; lastUsed: string | null; id: number; username: string } | undefined;
  if (!row) return null;
  // Day precision is enough to show "last used", and avoids a write on every request.
  if (row.lastUsed?.slice(0, 10) !== now.slice(0, 10)) db.prepare('UPDATE tokens SET last_used_at = ? WHERE id = ?').run(now, row.tokenId);
  return { id: row.id, username: row.username, tokenId: row.tokenId };
}

/** Create a single-use invite code and return it (shown once; only its hash is stored). */
export function createInvite(db: Db, note: string | null, now: string): string {
  const code = `hoard-${randomBytes(9).toString('base64url')}`;
  db.prepare('INSERT INTO invites (hash, note, created_at) VALUES (?, ?, ?)').run(hashToken(code), note, now);
  return code;
}

export interface InviteRow {
  id: number;
  note: string | null;
  createdAt: string;
  used: boolean;
}

export function listInvites(db: Db): InviteRow[] {
  const rows = db.prepare('SELECT id, note, created_at AS createdAt, used_at AS usedAt FROM invites ORDER BY id DESC').all() as unknown as { id: number; note: string | null; createdAt: string; usedAt: string | null }[];
  return rows.map((r) => ({ id: r.id, note: r.note, createdAt: r.createdAt, used: r.usedAt !== null }));
}

/** Withdraw an invite that nobody has used. Returns false when there is none. */
export function deleteInvite(db: Db, id: number): boolean {
  return db.prepare('DELETE FROM invites WHERE id = ? AND used_at IS NULL').run(id).changes === 1;
}

/** Spend an invite code for a new account. Returns false when it is unknown or already used. */
export function useInvite(db: Db, code: string, userId: number, now: string): boolean {
  const r = db.prepare('UPDATE invites SET used_at = ?, used_by = ? WHERE hash = ? AND used_at IS NULL').run(now, userId, hashToken(code.trim()));
  return r.changes === 1;
}
