/**
 * One name for one thing, whatever a site calls it.
 *
 * Sites write the same fandom, character and pairing differently:
 *
 *   Archive of Our Own    "Harry Potter - J. K. Rowling"      "Hermione Granger/Draco Malfoy"
 *   FanFiction.Net        "Harry Potter"                      "[Draco M., Hermione G.]"
 *
 * Each function here turns a name into a KEY: a plain, lower-case form that comes out the
 * same for both. Keys are only ever compared and searched; the name a site gave is what is
 * shown. The rules are deliberately simple and will not catch everything (nicknames, ship
 * names, translated titles): what they miss is a job for a list of aliases, not for cleverer
 * guessing.
 */

/** Bump when the rules below change, so servers rebuild their keys. */
export const NAMES_VERSION = 4;

/** Latin letters that are not a letter and an accent, and so are not split by NFKD. */
const PLAIN: Record<string, string> = { ø: 'o', æ: 'ae', œ: 'oe', ß: 'ss', đ: 'd', ł: 'l', þ: 'th', ð: 'd', ı: 'i', ħ: 'h' };

/**
 * Lower case, no accents, no punctuation, single spaces. "&" reads as "and".
 *
 * Only the accents of Latin letters go (U+0300-036F); then what is left is put back together
 * (NFC), so the marks of kana (ガ is not カ) and the parts of a Hangul syllable stay as written.
 * Ligatures and full-width letters (ﬁ, Ｈ) become plain letters.
 *
 * The app keys names by the same rule (apps/app/lib/domain/work/names.dart): both are checked
 * against test/fixtures/names.json.
 */
export function fold(s: string): string {
  return s
    .normalize('NFKD')
    .replace(/[\u0300-\u036f]/g, '')
    .normalize('NFC')
    .toLowerCase()
    .replace(/[øæœßđłþðıħ]/g, (c) => PLAIN[c]!)
    .replace(/&/g, ' and ')
    .replace(/[^\p{L}\p{N}]+/gu, ' ')
    .trim();
}

const LETTER = /\p{L}/u;
const LATIN = /\p{Script=Latin}/u;

/** "Avatar: The Last Airbender (Cartoon)" and "Avatar: Last Airbender" -> "avatar last airbender". */
export function fandomKey(name: string): string {
  let s = name;
  // "原題 | English Title - Author": the last part is the one other sites use.
  if (s.includes(' | ')) s = s.split(' | ').pop()!;
  // "Overlord/オーバーロード" (FanFiction.Net): a title in another alphabet after the last stroke
  // goes too. ("Fate/stay night", "X/1999" and "22/7" stay whole.)
  const titles = s.split('/');
  const after = titles.pop()!;
  const before = titles.join('/');
  if (LATIN.test(before) && LETTER.test(after) && !LATIN.test(after)) s = before;
  s = s.replace(/\([^)]*\)/g, ' '); // (TV), (2022), (Cartoon)
  s = s.replace(/\s+-\s+All Media Types.*$/i, '').replace(/\s*&\s*Related Fandoms.*$/i, '');
  // "Title - Author": drop the author.
  const dash = s.lastIndexOf(' - ');
  if (dash > 0) s = s.slice(0, dash);
  const key = fold(s)
    .split(' ')
    .filter((w) => w !== 'the')
    .join(' ')
    .replace(/ (series|trilogy|saga)$/, '');
  return key || fold(name);
}

/**
 * "Gundam Wing/AC" -> "gundam wing": a fandom written with a second title after a stroke (as
 * FanFiction.Net writes some) may be known elsewhere by its first alone. The key of that first
 * title, where it is not the whole name's; otherwise null.
 */
export function firstTitleKey(name: string): string | null {
  const first = fandomKey(name.split('/')[0]!);
  return first && first !== fandomKey(name) ? first : null;
}

/** "Hermione Granger", "Hermione G." and "Hermione Granger (Harry Potter)" -> "hermione g". */
export function personKey(name: string): string {
  const key = fold(name.replace(/\([^)]*\)/g, ' ').replace(/\s\|.*$/, ''));
  const parts = key.split(' ').filter(Boolean);
  // One name, or a description rather than a name ("Original Female Character"): keep it whole.
  if (parts.length < 2 || parts[0] === 'original') return key;
  return `${parts[0]} ${parts[parts.length - 1]![0]}`;
}

/** "Hermione Granger/Draco Malfoy" and "Draco M./Hermione G." -> "draco m/hermione g". "A & B" stays a friendship. */
export function pairingKey(name: string): string {
  const friends = !name.includes('/') && /\s&\s/.test(name);
  const people = name
    .split(friends ? /\s&\s/ : '/')
    .map(personKey)
    .filter(Boolean)
    .sort();
  return people.join(friends ? ' & ' : '/');
}

/** The key for a tag of the given kind (fandom, relationship, character, tag, author). */
export function nameKey(kind: string, name: string): string {
  if (kind === 'fandom') return fandomKey(name);
  if (kind === 'relationship') return pairingKey(name);
  if (kind === 'character') return personKey(name);
  return fold(name);
}
