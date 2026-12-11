import { fandomKey, firstTitleKey, nameKey } from '@fic-hoard/core';
import type { ListChoice, ListChoices } from '@fic-hoard/core';
import { tx } from './db.ts';
import type { Db } from './db.ts';

/*
 * What the sites call things, kept as readers come across them (the `names` table): for now
 * FanFiction.Net's fandoms, and what each one's own form offers, so that a phone that searches
 * the site need not read a section's whole list of fandoms, or a fandom's page first, to learn
 * what another device, or another reader on this server, has read there before. Nothing kept
 * says who read what.
 */

/** FanFiction.Net's sections, each with its own list of fandoms: /anime/, /book/, ... */
export const FFN_SECTIONS = ['anime', 'book', 'cartoon', 'comic', 'game', 'misc', 'movie', 'play', 'tv'] as const;
export type FfnSection = (typeof FFN_SECTIONS)[number];

/** A FanFiction.Net fandom's page, as its address's path: /cartoon/Owl-House/. */
export const FFN_PAGE = /^\/(anime|book|cartoon|comic|game|misc|movie|play|tv)\/[^/?#\s]{1,300}\/$/;

/** For how long a section's list is taken to say which fandoms it does not have: the site adds some. */
export const LIST_KEPT_DAYS = 7;

/** The most of a section's fandoms one request may bring (a section has some thousands). */
export const MOST_LISTED_AT_ONCE = 2000;

/** The most languages, or characters, a fandom's form is taken to offer (the app takes as many). */
export const MOST_CHOICES = 5000;

export type FfnFandom =
  /** Its page, and what its form offered when last read (null: never read). */
  | { page: string; choices: ListChoices | null }
  /** Not known until this section's list is read: never yet, or not for a while. */
  | { page: null; read: FfnSection }
  /** In none of the sections asked about. */
  | { page: null };

/**
 * The page on FanFiction.Net of a fandom, named as any site names it: in the first of `sections`
 * (the likeliest first) whose list has it, by its key or by the key of its first title alone.
 */
export function ffnFandom(db: Db, fandom: string, sections: readonly FfnSection[], now: Date): FfnFandom {
  const key = fandomKey(fandom);
  const listed = db.prepare(
    `SELECT code FROM names WHERE source = 'ffn' AND kind = 'fandom' AND code LIKE ? AND (key = ? OR also = ?)
       ORDER BY key = ? DESC, id LIMIT 1`,
  );
  const read = db.prepare("SELECT read_at FROM name_lists WHERE source = 'ffn' AND list = ?");
  for (const section of sections) {
    const found = listed.get(`/${section}/%`, key, key, key) as { code: string } | undefined;
    if (found) return { page: found.code, choices: choicesOf(db, found.code) };
    const list = read.get(section) as { read_at: string } | undefined;
    if (!list || now.getTime() - Date.parse(list.read_at) > LIST_KEPT_DAYS * 86_400_000) return { page: null, read: section };
  }
  return { page: null };
}

/**
 * The fandom whose page is the one given, as first listed: what its page offers is kept with it,
 * whatever names the site has listed the page by since.
 */
const FANDOM_AT = "SELECT id FROM names WHERE source = 'ffn' AND kind = 'fandom' AND code = ? ORDER BY id LIMIT 1";

/** What a fandom's page offered in its form when last read; null if it never was. */
function choicesOf(db: Db, page: string): ListChoices | null {
  if (!db.prepare("SELECT 1 FROM name_lists WHERE source = 'ffn' AND list = ?").get(page)) return null;
  const rows = db.prepare(`SELECT kind, name, code FROM names WHERE within = (${FANDOM_AT}) AND offered = 1 ORDER BY id`).all(page) as unknown as { kind: string; name: string; code: string }[];
  const of = (kind: string): ListChoice[] => rows.filter((r) => r.kind === kind).map(({ name, code }) => ({ name, code }));
  return { languages: of('language'), characters: of('character') };
}

/**
 * Keeps fandoms of a section's list, as a phone read it there: all of them, or a part (a list
 * can be more than one request takes). `whole` with the last: from then on, what the list does
 * not have is known not to be there.
 */
export function keepFfnFandoms(db: Db, section: FfnSection, fandoms: { name: string; page: string }[], whole: boolean, now: Date): void {
  tx(db, () => {
    const keep = db.prepare("INSERT INTO names (source, kind, name, code, key, also) VALUES ('ffn', 'fandom', ?, ?, ?, ?) ON CONFLICT DO NOTHING");
    for (const { name, page } of fandoms) keep.run(name, page, fandomKey(name), firstTitleKey(name));
    if (whole) listRead(db, section, now);
  });
}

/**
 * Keeps what a fandom's page offered in its form: its languages and characters, with their
 * codes. What it no longer offers is kept, but not given out. A form read with nothing in it
 * does not take the place of one that had something (the page may have been one without it).
 * False, and nothing kept, for a page no list has had.
 */
export function keepFfnChoices(db: Db, page: string, choices: ListChoices, now: Date): boolean {
  return tx(db, () => {
    const fandom = db.prepare(FANDOM_AT).get(page) as { id: number } | undefined;
    if (!fandom) return false;
    if (choices.languages.length > 0 || choices.characters.length > 0) {
      db.prepare('UPDATE names SET offered = 0 WHERE within = ?').run(fandom.id);
      const keep = db.prepare("INSERT INTO names (source, kind, within, name, code, key) VALUES ('ffn', ?, ?, ?, ?, ?) ON CONFLICT DO UPDATE SET offered = 1");
      for (const [kind, list] of [['language', choices.languages], ['character', choices.characters]] as const) {
        for (const { name, code } of list) keep.run(kind, fandom.id, name, code, nameKey(kind, name));
      }
    }
    listRead(db, page, now);
    return true;
  });
}

function listRead(db: Db, list: string, now: Date): void {
  db.prepare("INSERT INTO name_lists (source, list, read_at) VALUES ('ffn', ?, ?) ON CONFLICT (source, list) DO UPDATE SET read_at = excluded.read_at")
    .run(list, now.toISOString());
}
