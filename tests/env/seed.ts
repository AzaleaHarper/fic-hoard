// A hoard to look at: invented fics shaped like real ones. Sample data is usually too tidy, and
// a screen that holds "A Title" breaks on what readers really have: fandoms with three names,
// forty tags, titles in other scripts, a writer who has not said how long the fic will be.
// Their numbers are past any either site has reached (AO3 900000000 on, FFN 99000000 on), so
// "Read" on a phone with no stand-in sites opens nobody's real fic.
import type { Hoard } from './hoard.ts';
import { refusedFic } from './sites.ts';

type Fic = Record<string, unknown> & { site: string; siteWorkId: string };

const fic = (site: 'ao3' | 'ffn', id: number, title: string, more: Record<string, unknown> = {}): Fic => ({
  site,
  siteWorkId: String(id),
  title,
  authors: [{ name: 'inkwell' }],
  fandoms: ['Original Work'],
  relationships: [],
  characters: [],
  tags: [],
  warnings: [],
  categories: [],
  rating: 'General Audiences',
  language: 'English',
  words: 12_000,
  chaptersPosted: 4,
  chaptersPlanned: 10,
  complete: false,
  publishedAt: '2025-03-01',
  updatedAt: '2026-04-18',
  summary: 'A summary of ordinary length, two sentences long. It says what the fic is about.',
  ...more,
});

const manyTags = [
  'Alternate Universe - Coffee Shops & Cafés', 'Slow Burn', 'Enemies to Friends to Lovers', 'Hurt/Comfort', 'Found Family', 'Angst with a Happy Ending',
  'Canon-Typical Violence', 'Post-Canon Fix-It', 'Mutual Pining', 'Idiots in Love', 'Everyone Lives/Nobody Dies', 'Minor Original Character(s)',
  'Not Beta Read We Die Like Men', 'Tags Will Be Updated As The Story Goes On', 'Time Travel Fix-It', 'POV Alternating', 'Epistolary', 'Fluff and Humor',
  'Emotional Hurt/Comfort', 'Developing Relationship', 'Getting Together', 'Domestic Fluff', 'Trans Character', 'Deaf Character', 'Dadzawa',
  'The author regrets nothing', 'no beta we die like the 9th division', 'i wrote this instead of sleeping', 'Crack Treated Seriously', 'Slice of Life',
];

/** In the hoard of {@link reader}: one of each state a card can be in, with real-shaped details. */
export const hoarded: { fic: Fic; status: string; chapter?: number }[] = [
  {
    status: 'reading',
    chapter: 37,
    fic: fic('ao3', 900031001, 'the kettle is always on (a house of teachers, one boy, and too many cats)', {
      authors: [{ name: 'a_very_long_pseudonym_with_underscores (orphan_account_backup)' }, { name: 'cowriter' }],
      fandoms: ['僕のヒーローアカデミア | Boku no Hero Academia | My Hero Academia', 'Marvel Cinematic Universe'],
      relationships: ['Aizawa Shouta | Eraserhead/Yamada Hizashi | Present Mic', 'Midoriya Izuku & Aizawa Shouta | Eraserhead', 'Class 1-A & Midoriya Izuku'],
      characters: ['Aizawa Shouta | Eraserhead', 'Midoriya Izuku', 'Yamada Hizashi | Present Mic'],
      tags: manyTags,
      warnings: ['Creator Chose Not To Use Archive Warnings'],
      rating: 'Teen And Up Audiences',
      words: 487_213,
      chaptersPosted: 112,
      chaptersPlanned: null,
      updatedAt: '2026-06-12',
      summary:
        'Izuku comes to the house with one bag and a list of rules nobody gave him, and leaves the list on the kitchen table before the first winter is out.\n\nOr: the one where nobody is okay for about three hundred thousand words, and then, slowly, with a great deal of tea and several cats, they are.',
    }),
  },
  {
    status: 'reading',
    chapter: 2,
    fic: fic('ao3', 900031002, '転生したら図書館の竜だった件', {
      authors: [{ name: '作者さん' }],
      fandoms: ['原神 | Genshin Impact (Video Game)'],
      relationships: ['鍾離/タルタリヤ'],
      tags: ['現代AU', 'ほのぼの', '🐉', 'Translation Available'],
      language: '日本語',
      words: 23_400,
      chaptersPosted: 6,
      chaptersPlanned: 6,
      complete: true,
      updatedAt: '2026-02-03',
      summary: '図書館に住む竜と、毎日本を借りに来る公子の話。',
    }),
  },
  {
    status: 'to_read',
    fic: fic('ffn', 99000442, 'Harry Potter and the Entirely Unreasonable Number of Timetables', {
      authors: [{ name: 'Ten Minutes Early' }],
      fandoms: ['Harry Potter'],
      characters: ['Harry P.', 'Hermione G.', 'Minerva M.'],
      tags: ['Humor', 'Adventure'],
      rating: 'Fiction T',
      words: 661_000,
      wordsRounded: true,
      chaptersPosted: 122,
      chaptersPlanned: 122,
      complete: true,
      updatedAt: '2015-03-14',
    }),
  },
  { status: 'to_read', fic: fic('ao3', 900031004, 'x', { authors: [], fandoms: [], words: 100, chaptersPosted: 1, chaptersPlanned: 1, complete: true, summary: '' }) },
  {
    status: 'waiting',
    chapter: 19,
    fic: fic('ao3', 900031005, 'The Lighthouse Keeper’s Daughter, or: Seven Winters at the Edge of the World — A Study in Salt & Silence', {
      authors: [{ name: 'tidewrack' }],
      fandoms: ['Sherlock Holmes - Arthur Conan Doyle', 'Sherlock (TV)', 'Elementary (TV)'],
      relationships: ['Sherlock Holmes/John Watson'],
      tags: ['Alternate Universe - Lighthouse', 'Slow Burn', 'Period-Typical Homophobia', 'Letters'],
      rating: 'Mature',
      words: 198_450,
      chaptersPosted: 19,
      chaptersPlanned: 24,
      updatedAt: '2023-11-02',
    }),
  },
  {
    status: 'finished',
    chapter: 1,
    fic: fic('ao3', 900031006, 'رسائل لم تُرسل', {
      authors: [{ name: 'layl' }],
      fandoms: ['Les Misérables - Victor Hugo'],
      language: 'العربية',
      words: 3_100,
      chaptersPosted: 1,
      chaptersPlanned: 1,
      complete: true,
      updatedAt: '2024-08-21',
    }),
  },
  { status: 'dropped', chapter: 3, fic: fic('ffn', 99000447, 'Письма из ниоткуда', { authors: [{ name: 'Зимняя Вишня' }], fandoms: ['Avatar: The Last Airbender'], language: 'Русский', updatedAt: '2019-01-09' }) },
];

/** Seen by someone else on the server, and in nobody's hoard: what Discover has to offer. */
export const catalogue: Fic[] = [
  fic('ao3', 900032001, 'Tea for Two (Hundred)', { fandoms: ['僕のヒーローアカデミア | Boku no Hero Academia | My Hero Academia'], tags: manyTags.slice(0, 12), relationships: ['Aizawa Shouta | Eraserhead/Yamada Hizashi | Present Mic'], words: 91_000, chaptersPosted: 30, chaptersPlanned: 30, complete: true }),
  fic('ao3', 900032002, 'A Scandal in Whitby', { fandoms: ['Sherlock Holmes - Arthur Conan Doyle'], tags: ['Slow Burn', 'Letters', 'Casefic'], relationships: ['Sherlock Holmes/John Watson'], words: 45_300 }),
  fic('ao3', 900032003, 'the cat distribution system has selected you (derogatory)', { fandoms: ['原神 | Genshin Impact (Video Game)'], tags: ['Crack Treated Seriously', 'Fluff and Humor', 'Cats'], words: 8_800, chaptersPosted: 3, chaptersPlanned: null }),
  fic('ffn', 99000501, 'Ember Island Summers', { fandoms: ['Avatar: The Last Airbender'], tags: ['Friendship', 'Humor'], rating: 'Fiction K+', words: 30_000, wordsRounded: true }),
  fic('ao3', 900032005, 'An Unreasonably Thorough Treatise on the Care and Feeding of One (1) Reluctant Dark Lord, with Appendices', { fandoms: ['Harry Potter - J. K. Rowling'], tags: manyTags.slice(8, 26), rating: 'Explicit', warnings: ['Graphic Depictions Of Violence', 'Major Character Death'], words: 302_117, chaptersPosted: 64, chaptersPlanned: 80 }),
];

/** Fills `hoard` with {@link hoarded} and {@link catalogue}. */
export async function seed(hoard: Hoard): Promise<void> {
  const other = await hoard.as('someone-else');
  await other('POST', '/observations', { works: catalogue });
  await hoard.api('POST', '/observations', { works: hoarded.map((entry) => entry.fic) });
  for (const { fic: work, status, chapter } of hoarded) {
    const ref = { site: work.site, siteWorkId: work.siteWorkId };
    await hoard.api('PUT', '/library', { work: ref });
    // Reading first, the shelf after: a chapter read puts a fic on Reading, wherever it was.
    if (chapter) await hoard.api('POST', '/progress', { work: ref, chapter, client: 'test-env' });
    await hoard.api('PUT', '/library', { work: ref, status });
  }
}

/** The fic the invented site pages are of (sites.ts), as their reader has it: two of its three chapters read. */
export const sampleFic = fic('ao3', 1234567, 'An Invented Title', { authors: [{ name: 'someone' }], fandoms: ['Example Fandom'], chaptersPosted: 3, chaptersPlanned: null });

/** Puts {@link sampleFic} in the hoard of the reader, at chapter 2: "Continue at chapter 3" leads to the invented pages. */
export async function seedSample(hoard: Hoard): Promise<void> {
  const ref = { site: sampleFic.site, siteWorkId: sampleFic.siteWorkId };
  await hoard.api('POST', '/observations', { works: [sampleFic] });
  await hoard.api('PUT', '/library', { work: ref });
  await hoard.api('POST', '/progress', { work: ref, chapter: 2, client: 'test-env' });
}

/**
 * A hoard whose server has heard nothing for a while: {@link sampleFic} as it was before its third chapter came out (its page
 * has three), both chapters read; and a fic on To read whose page its site refuses to give ({@link refusedFic}).
 */
export async function seedBehind(hoard: Hoard): Promise<void> {
  const behind = { ...sampleFic, chaptersPosted: 2, updatedAt: '2024-02-01' };
  const refused = fic('ffn', Number(refusedFic), 'An Invented Fic Out of Reach', { chaptersPosted: 2, updatedAt: '2024-02-01' });
  await hoard.api('POST', '/observations', { works: [behind, refused] });
  for (const { site, siteWorkId } of [behind, refused]) await hoard.api('PUT', '/library', { work: { site, siteWorkId } });
  await hoard.api('POST', '/progress', { work: { site: behind.site, siteWorkId: behind.siteWorkId }, chapter: 2, client: 'test-env' });
}
