import { randomBytes } from 'node:crypto';
import { SCRYPT, derive } from './auth.ts';
import type { Db } from './db.ts';

/**
 * The days a place stays known after its person last signed in from it. (The privacy page and
 * docs/API.md say it too: tests hold them together.)
 */
export const PLACE_DAYS = 30;

/** The moment PLACE_DAYS days before [now]: what was last signed in from before it is forgotten. */
const longAgo = (now: string) => new Date(Date.parse(now) - PLACE_DAYS * 86_400_000).toISOString();

/**
 * The value this server scrambles addresses with: made the first time one is scrambled, and kept
 * with the other small facts about its own data. Without it no note can be made ahead, for this
 * server or for every server at once.
 */
function saltOf(db: Db): Buffer {
  const held = db.prepare("SELECT value FROM app_state WHERE key = 'place_salt'").get() as { value: string } | undefined;
  if (held) return Buffer.from(held.value, 'base64');
  const made = randomBytes(16);
  db.prepare("INSERT INTO app_state (key, value) VALUES ('place_salt', ?)").run(made.toString('base64'));
  return made;
}

/**
 * The note kept of [address] as a place [userId] signed in from. It says whether an address is
 * that one, and not which it is: the address is scrambled as a password is (auth.ts SCRYPT; slow
 * on purpose, because the addresses there are can be tried one after another), together with
 * whose place it is, so that one address is a different note for each person and the notes do
 * not say who shares one.
 */
async function noteOf(db: Db, userId: number, address: string): Promise<string> {
  return (await derive(`${userId} ${address}`, saltOf(db), 32, SCRYPT)).toString('base64');
}

/**
 * Whether [userId] signed in from [address] in the last PLACE_DAYS days. The scrambling is done
 * whoever is asked about, also for a name that is nobody's (no [userId]): how long the answer
 * takes says nothing of whether a name is someone's, or of where they have been. No address is
 * no place.
 */
export async function signedInFrom(db: Db, userId: number | undefined, address: string, now: string): Promise<boolean> {
  const note = await noteOf(db, userId ?? 0, address);
  if (userId === undefined || !address) return false;
  return db.prepare('SELECT 1 FROM sign_in_places WHERE user_id = ? AND note = ? AND at >= ?').get(userId, note, longAgo(now)) !== undefined;
}

/**
 * Keeps the place [userId] has just signed in from: its note, and when. Signed in from again, it
 * is the same note, and stays known from then. (An account deleted while the note was being made
 * has no place kept: there is nobody to keep it for.)
 */
export async function rememberPlace(db: Db, userId: number, address: string, now: string): Promise<void> {
  if (!address) return;
  const note = await noteOf(db, userId, address);
  db.prepare('INSERT INTO sign_in_places (user_id, note, at) SELECT id, ?, ? FROM users WHERE id = ? ON CONFLICT (user_id, note) DO UPDATE SET at = excluded.at').run(note, now, userId);
}

/** Forgets every place last signed in from more than PLACE_DAYS days ago. */
export function forgetOldPlaces(db: Db, now: string): void {
  db.prepare('DELETE FROM sign_in_places WHERE at < ?').run(longAgo(now));
}

/** When [userId] last signed in from each place still known, oldest first: what "Download my data" says of them. */
export function placesOf(db: Db, userId: number): { at: string }[] {
  return db.prepare('SELECT at FROM sign_in_places WHERE user_id = ? ORDER BY at, note').all(userId) as { at: string }[];
}
