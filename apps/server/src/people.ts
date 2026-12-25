/**
 * Running an instance: who is on it, and removing or suspending accounts.
 *
 * What this exposes about a person is deliberately little: their username,
 * when they joined and were last active, who invited them, and whether they
 * are suspended. Never their library, ratings, notes or reading log.
 */
import type { Db } from './db.ts';

export interface Person {
  username: string;
  createdAt: string;
  /** Day of the last request made with any of their tokens; null = never. */
  lastActiveAt: string | null;
  invitedBy: string | null;
  /** Accounts that exist because of this one: the people they invited, and so on down. */
  invited: number;
  suspended: boolean;
  admin: boolean;
}

interface UserRow {
  id: number;
  username: string;
  created_at: string;
  invited_by: number | null;
  disabled_at: string | null;
}

/** Everyone let in by `id`, directly or through the people they invited. */
export function downstream(db: Db, id: number): number[] {
  const rows = db
    .prepare(
      `WITH RECURSIVE tree(id) AS (
         SELECT id FROM users WHERE invited_by = ?
         UNION SELECT u.id FROM users u JOIN tree t ON u.invited_by = t.id
       ) SELECT id FROM tree`,
    )
    .all(id) as { id: number }[];
  return rows.map((r) => r.id);
}

export function listPeople(db: Db, isAdmin: (username: string) => boolean): Person[] {
  const users = db.prepare('SELECT id, username, created_at, invited_by, disabled_at FROM users ORDER BY id').all() as unknown as UserRow[];
  const name = new Map(users.map((u) => [u.id, u.username]));
  const active = db.prepare('SELECT MAX(last_used_at) AS at FROM tokens WHERE user_id = ?');
  return users.map((u) => ({
    username: u.username,
    createdAt: u.created_at,
    lastActiveAt: (active.get(u.id) as { at: string | null }).at?.slice(0, 10) ?? null,
    invitedBy: u.invited_by === null ? null : (name.get(u.invited_by) ?? null),
    invited: downstream(db, u.id).length,
    suspended: u.disabled_at !== null,
    admin: isAdmin(u.username),
  }));
}

export function findUser(db: Db, username: string): { id: number; username: string } | undefined {
  return db.prepare('SELECT id, username FROM users WHERE username = ?').get(username) as { id: number; username: string } | undefined;
}

/**
 * Erase an account: the person, their library, reading log, signals, exclusions, saved
 * searches, tokens and the places they signed in from, and any invites they made that nobody
 * has used. Fic details in the shared catalogue are not about a person and stay.
 */
export function deleteAccount(db: Db, userId: number): void {
  // The people this account let in stay answerable to whoever let THIS account in: taking one
  // link out of the chain must not cut everyone below it loose from the person at the top.
  db.prepare('UPDATE users SET invited_by = (SELECT invited_by FROM users WHERE id = ?) WHERE invited_by = ?').run(userId, userId);
  db.prepare('DELETE FROM invites WHERE created_by = ? AND used_at IS NULL').run(userId);
  db.prepare('DELETE FROM signals WHERE user_id = ?').run(userId);
  db.prepare('DELETE FROM library WHERE user_id = ?').run(userId);
  db.prepare('DELETE FROM users WHERE id = ?').run(userId); // tokens, reads, exclusions, saved searches, places signed in from go with it
}

/** Suspend (or restore) an account. Suspending also ends every session and token it has, and withdraws its unused invites. */
export function setSuspended(db: Db, userId: number, suspended: boolean, now: string): void {
  db.prepare('UPDATE users SET disabled_at = ? WHERE id = ?').run(suspended ? now : null, userId);
  if (!suspended) return;
  db.prepare('DELETE FROM tokens WHERE user_id = ?').run(userId);
  // An invite already handed out would be this person's way back in under another name.
  db.prepare('DELETE FROM invites WHERE created_by = ? AND used_at IS NULL').run(userId);
}

export function signOutEverywhere(db: Db, userId: number, exceptTokenId?: number): number {
  return Number(db.prepare(`DELETE FROM tokens WHERE user_id = ? ${exceptTokenId === undefined ? '' : "AND id <> ? AND kind = 'session'"}`).run(...(exceptTokenId === undefined ? [userId] : [userId, exceptTokenId])).changes);
}
