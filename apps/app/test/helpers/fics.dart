import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';

import 'fake_hoard.dart';
import 'pump_app.dart';

/// What a reader app reports of a fic whose page is open (the `WorkMeta`
/// shape of `packages/core`): the fics the tests read.
Map<String, dynamic> fic({
  String site = 'ao3',
  String id = '1234567',
  String title = 'The Long Way Round',
  List<String> authors = const ['quillfeather'],
  List<String> fandoms = const ['Sherlock Holmes - Arthur Conan Doyle'],
  List<String> relationships = const ['Sherlock Holmes/John Watson'],
  List<String> tags = const ['Slow Burn', 'Case Fic'],
  String? summary = 'A case that will not stay closed.',
  int chapters = 5,
  int? planned = 12,
  bool complete = false,
  int? words = 41250,
  String updatedAt = '2026-03-01',
  List<Map<String, dynamic>> series = const [],
}) => {
  'site': site,
  'siteWorkId': id,
  'title': title,
  'authors': [
    for (final name in authors) {'name': name},
  ],
  'fandoms': fandoms,
  'relationships': relationships,
  'tags': tags,
  'summary': ?summary,
  'chaptersPosted': chapters,
  'chaptersPlanned': planned,
  'complete': complete,
  'words': ?words,
  'updatedAt': updatedAt,
  if (series.isNotEmpty) 'series': series,
};

/// That a fic is part [position] of the series called [name], as a page of
/// Archive of Our Own says it.
Map<String, dynamic> partOf(String name, int position, {String id = '55'}) => {
  'name': name,
  'url': 'https://archiveofourown.org/series/$id',
  'position': position,
};

/// How the server is told which fic a report made with [fic] is about.
WorkId idOf(Map<String, dynamic> fic) => WorkId(
  site: fic['site'] as String,
  siteWorkId: fic['siteWorkId'] as String,
);

/// Being read: as it was when it was hoarded, five chapters out. Two have
/// been posted since ([longWayNow]).
final Map<String, dynamic> longWay = fic();

/// [longWay] as its site has it today, seven chapters out: what the hoard
/// of [stockedPhone] last heard of it, and so what a page of it opened
/// there says.
final Map<String, dynamic> longWayNow = fic(
  chapters: 7,
  words: 55900,
  updatedAt: '2026-06-12',
);

/// Complete, and finished two days ago.
final Map<String, dynamic> threeRooms = fic(
  id: '777',
  title: 'Three Rooms',
  authors: ['inkwell', 'marginalia'],
  fandoms: ['Les Misérables - Victor Hugo'],
  relationships: [],
  tags: ['Character Study'],
  summary: null,
  chapters: 3,
  planned: 3,
  complete: true,
  words: 9800,
  updatedAt: '2025-11-30',
);

/// Being read on the other site, eight chapters to go.
final Map<String, dynamic> paperBoats = fic(
  site: 'ffn',
  id: '555',
  title: 'Paper Boats',
  authors: ['driftwood'],
  fandoms: ['Avatar: The Last Airbender'],
  relationships: [],
  tags: [],
  chapters: 10,
  planned: null,
  words: 61000,
  updatedAt: '2026-06-01',
);

/// Dropped, and not updated for over a year.
final Map<String, dynamic> oldRoads = fic(
  id: '31',
  title: 'Old Roads',
  authors: [],
  chapters: 14,
  planned: null,
  words: 120500,
  updatedAt: '2024-01-05',
);

/// Hoarded by its link alone: nobody has opened its page.
const unopened = WorkId(site: 'ao3', siteWorkId: '999');

/// A phone signed in as a reader whose hoard has one of everything:
/// something new, something to carry on with, something just finished,
/// something dropped, and a fic known only by its link.
Future<MemoryStore> stockedPhone(FakeHoard hoard) async {
  final token = hoard.join('reader');
  final api = hoard.client(token: token);
  final today = hoard.now;
  hoard.now = today.subtract(const Duration(days: 20));
  // (A second phone stocked from one hoard tells it again what it heard
  // first: older than what it holds by then, and meant.)
  final meant = hoard.oldCopiesMeant;
  hoard.oldCopiesMeant = true;
  await api.observe([longWay, threeRooms, paperBoats, oldRoads]);
  hoard.oldCopiesMeant = meant;
  await api.hoard(unopened);
  await api.progress(idOf(oldRoads), chapter: 6);
  await api.move(idOf(oldRoads), Shelf.dropped);
  hoard.now = today.subtract(const Duration(days: 9));
  await api.progress(idOf(paperBoats), chapter: 2);
  hoard.now = today.subtract(const Duration(days: 5));
  await api.progress(idOf(longWay), chapter: 3);
  hoard.now = today.subtract(const Duration(days: 2));
  await api.progress(idOf(threeRooms), chapter: 3);
  await api.observe([longWayNow]);
  hoard.now = today;
  api.close();
  return MemoryStore({StoreKey.server: phoneServer, StoreKey.token: token});
}

/// What the server now holds about [work] for the reader of [phone]: how a
/// test sees that what was pressed reached the server.
Future<Entry> held(FakeHoard hoard, MemoryStore phone, WorkId work) async =>
    await hoard.client(token: await phone.read(StoreKey.token)).entry(work);

/// Complete, of the fandom and pairing of [longWay] and [oldRoads].
final Map<String, dynamic> studyInRain = fic(
  id: '2',
  title: 'A Study in Rain',
  authors: ['otherwriter'],
  tags: ['Slow Burn', 'Hurt/Comfort'],
  summary: 'It rains in Baker Street.',
  chapters: 20,
  planned: 20,
  complete: true,
  words: 90000,
  updatedAt: '2026-04-01',
);

/// Of the fandom of [threeRooms], with more of everything than a card has
/// room for.
final Map<String, dynamic> barricadeDays = {
  ...fic(
    id: '23',
    title: 'Barricade Days',
    authors: ['amis', 'de', 'labc'],
    fandoms: ['Les Misérables - Victor Hugo', 'Les Misérables (2012)'],
    relationships: [
      'Enjolras/Grantaire',
      'Courfeyrac & Marius',
      'Joly/Bossuet',
    ],
    tags: ['Canon Era', 'Angst', 'Barricade', 'Pining', 'Wine', 'June 1832'],
    summary: 'Five days in June, and the people who did not sleep.',
    chapters: 9,
    planned: null,
    words: 48200,
    updatedAt: '2026-05-20',
  ),
  'characters': ['Enjolras', 'Grantaire'],
  'rating': 'Teen And Up Audiences',
  'warnings': ['Major Character Death'],
  'language': 'English',
  'publishedAt': '2025-12-24',
};

/// Of the fandom of [paperBoats], short and complete.
final Map<String, dynamic> kites = fic(
  site: 'ffn',
  id: '22',
  title: 'Kites Over Ba Sing Se',
  authors: ['windrider'],
  fandoms: ['Avatar: The Last Airbender'],
  relationships: [],
  tags: ['Found Family'],
  summary: null,
  chapters: 1,
  planned: 1,
  complete: true,
  words: 4000,
  updatedAt: '2025-01-10',
);

/// Shares nothing with anything, and has not been updated for years.
final Map<String, dynamic> elsewhere = fic(
  id: '24',
  title: 'Elsewhere',
  authors: [],
  fandoms: ['Original Work'],
  relationships: [],
  tags: ['Worldbuilding'],
  summary: null,
  chapters: 2,
  planned: null,
  words: null,
  updatedAt: '2023-02-02',
);

/// What the server has seen besides what [stockedPhone] hoards: four fics
/// nobody on it has. Two share a fandom with the stocked hoard's finished
/// and reading fics, and are suggested for it; one shares what the hoard
/// both reads and dropped, and is not; one shares nothing.
void stockCatalogue(FakeHoard hoard) =>
    [studyInRain, barricadeDays, kites, elsewhere].forEach(hoard.observe);

/// The first three parts of one series, of which the fourth is not known.
final Map<String, dynamic> lampOne = fic(
  id: '5501',
  title: 'A Lamp in the Window',
  authors: ['quillfeather'],
  tags: ['Post-Reichenbach'],
  summary: 'Someone still lights it every evening.',
  chapters: 3,
  planned: 3,
  complete: true,
  words: 14200,
  updatedAt: '2026-01-10',
  series: [partOf('The Baker Street Lamps', 1)],
);

final Map<String, dynamic> lampTwo = fic(
  id: '5502',
  title: 'The Lamplighter’s Apprentice',
  authors: ['quillfeather'],
  tags: ['Slow Burn'],
  summary: 'The lamp goes out in March. Nobody will say who let it.',
  chapters: 8,
  planned: 8,
  complete: true,
  words: 38900,
  updatedAt: '2026-05-02',
  series: [partOf('The Baker Street Lamps', 2)],
);

final Map<String, dynamic> lampThree = fic(
  id: '5503',
  title: 'What the Fog Kept',
  authors: ['quillfeather'],
  summary: null,
  chapters: 2,
  planned: null,
  words: 6100,
  updatedAt: '2026-06-10',
  series: [partOf('The Baker Street Lamps', 3)],
);

/// A complete fic of two series, one of them called as series really are.
final Map<String, dynamic> kettleYears = fic(
  id: '5601',
  title: 'the years the kettle was cold',
  authors: ['a_very_long_pseudonym_with_underscores (orphan_account_backup)'],
  fandoms: ['Boku no Hero Academia | My Hero Academia (Anime & Manga)'],
  relationships: [],
  tags: ['Found Family'],
  chapters: 1,
  planned: 1,
  complete: true,
  words: 5400,
  updatedAt: '2026-02-02',
  series: [
    partOf(
      'the kettle is always on (a house of teachers, one boy, and far too '
      'many cats: the whole of it, in the order it happened)',
      12,
      id: '56',
    ),
    partOf('Winter Exchange 2025', 104, id: '57'),
  ],
);

/// A phone signed in as a reader who has finished each of [finished] (the
/// first yesterday, each after it a day before), has [kept] on To read, and
/// whose server has seen [seen] besides.
Future<MemoryStore> seriesPhone(
  FakeHoard hoard, {
  required List<Map<String, dynamic>> finished,
  List<Map<String, dynamic>> kept = const [],
  List<Map<String, dynamic>> seen = const [],
}) async {
  final token = hoard.join('reader');
  final api = hoard.client(token: token);
  final today = hoard.now;
  hoard.now = today.subtract(const Duration(days: 20));
  await api.observe([...finished, ...kept, ...seen]);
  for (final fic in kept) {
    await api.hoard(idOf(fic));
  }
  for (final (n, fic) in finished.reversed.indexed) {
    hoard.now = today.subtract(Duration(days: finished.length - n));
    await api.hoard(idOf(fic), shelf: Shelf.finished);
  }
  hoard.now = today;
  api.close();
  return MemoryStore({StoreKey.server: phoneServer, StoreKey.token: token});
}

/// One word with no gap to break at, longer than a phone is wide.
const _unbroken =
    'Alternate_Universe_Canon_Divergence_After_The_Finale_But_Everyone_Lives_'
    'And_Nobody_Dies';

const List<String> _manyTags = [
  _unbroken,
  'Alternate Universe - Coffee Shops & Cafés',
  'Slow Burn',
  'Enemies to Friends to Lovers',
  'Hurt/Comfort',
  'Found Family',
  'Angst with a Happy Ending',
  'Canon-Typical Violence',
  'Post-Canon Fix-It',
  'Mutual Pining',
  'Idiots in Love',
  'Everyone Lives/Nobody Dies',
  'Minor Original Character(s)',
  'Not Beta Read We Die Like Men',
  'Tags Will Be Updated As The Story Goes On',
  'Time Travel Fix-It',
  'POV Alternating',
  'Epistolary',
  'Fluff and Humor',
  'Emotional Hurt/Comfort',
  'Developing Relationship',
  'Getting Together',
  'Domestic Fluff',
  'The author regrets nothing',
  'i wrote this instead of sleeping',
  'Crack Treated Seriously',
  'Slice of Life',
];

/// Invented fics shaped like the ones readers really have (the same as the
/// test environment's, `tests/env/seed.ts`): sample fics are tidy, and a
/// screen that holds "The Long Way Round" breaks on a fandom with three
/// names, a pseudonym as long as a sentence, a title of one letter, or a
/// writer who has not said how long the fic will be.
final Map<String, dynamic> heroHome = {
  ...fic(
    id: '31001',
    title:
        'the kettle is always on (a house of teachers, one boy, and too '
        'many cats)',
    authors: [
      'a_very_long_pseudonym_with_underscores (orphan_account_backup)',
      'cowriter',
    ],
    fandoms: [
      'Boku no Hero Academia | My Hero Academia (Anime & Manga)',
      'Marvel Cinematic Universe',
    ],
    relationships: [
      'Aizawa Shouta | Eraserhead/Yamada Hizashi | Present Mic',
      'Midoriya Izuku & Aizawa Shouta | Eraserhead',
      'Class 1-A & Midoriya Izuku',
    ],
    tags: _manyTags,
    summary:
        'Izuku comes to the house with one bag and a list of rules nobody '
        'gave him, and leaves the list on the kitchen table before the first '
        'winter is out.\n\nOr: the one where nobody is okay for '
        'about three hundred thousand words, and then, slowly, with a great '
        'deal of tea and several cats, they are.',
    chapters: 112,
    planned: null,
    words: 487213,
    updatedAt: '2026-06-12',
  ),
  'characters': ['Aizawa Shouta | Eraserhead', 'Midoriya Izuku'],
  'rating': 'Teen And Up Audiences',
  'warnings': ['Creator Chose Not To Use Archive Warnings'],
  'language': 'English',
};

/// A title that does not end, in three fandoms, waiting for years.
final Map<String, dynamic> lighthouse = fic(
  id: '31005',
  title:
      'The Lighthouse Keeper’s Daughter, or: Seven Winters at the Edge of '
      'the World — A Study in Salt & Silence',
  authors: ['tidewrack'],
  fandoms: [
    'Sherlock Holmes - Arthur Conan Doyle',
    'Sherlock (TV)',
    'Elementary (TV)',
  ],
  tags: ['Alternate Universe - Lighthouse', 'Period-Typical Homophobia'],
  chapters: 19,
  planned: 24,
  words: 198450,
  updatedAt: '2023-11-02',
);

/// As little as a fic can have: one letter, nobody's, of nothing.
final Map<String, dynamic> barest = fic(
  id: '31004',
  title: 'x',
  authors: [],
  fandoms: [],
  relationships: [],
  tags: [],
  summary: null,
  chapters: 1,
  planned: 1,
  complete: true,
  words: 100,
);

/// In nobody's hoard: more of everything than a suggestion has room for.
final Map<String, dynamic> treatise = {
  ...fic(
    id: '32005',
    title:
        'An Unreasonably Thorough Treatise on the Care and Feeding of One '
        '(1) Reluctant Dark Lord, with Appendices',
    authors: ['a_very_long_pseudonym_with_underscores (orphan_account_backup)'],
    fandoms: [
      'Boku no Hero Academia | My Hero Academia (Anime & Manga)',
      'Sherlock Holmes - Arthur Conan Doyle',
    ],
    relationships: ['Aizawa Shouta | Eraserhead/Yamada Hizashi | Present Mic'],
    tags: _manyTags,
    chapters: 64,
    planned: 80,
    words: 302117,
  ),
  'rating': 'Explicit',
  'warnings': ['Graphic Depictions Of Violence', 'Major Character Death'],
};

/// A phone signed in as a reader whose hoard is of fics shaped like real
/// ones, on a server that has seen one more.
Future<MemoryStore> realShapedPhone(FakeHoard hoard) async {
  final token = hoard.join('reader');
  final api = hoard.client(token: token);
  await api.observe([heroHome, lighthouse, barest]);
  await api.progress(idOf(heroHome), chapter: 37);
  await api.progress(idOf(lighthouse), chapter: 19);
  await api.move(idOf(lighthouse), Shelf.waiting);
  await api.hoard(idOf(barest));
  api.close();
  hoard.observe(treatise);
  return MemoryStore({StoreKey.server: phoneServer, StoreKey.token: token});
}

/// A phone signed in as a reader who keeps a dozen fics, tidy ones and
/// ones shaped like real ones, most of them begun: a hoard to scroll.
Future<MemoryStore> wellStockedPhone(FakeHoard hoard) async {
  final token = hoard.join('reader');
  final api = hoard.client(token: token);
  // Each with the chapter its reader is at (none: not begun), the one
  // read last first.
  final kept = <(Map<String, dynamic>, int?)>[
    (heroHome, 37),
    (longWay, 3),
    (barricadeDays, 5),
    (paperBoats, 2),
    (studyInRain, null),
    (lighthouse, 19),
    (threeRooms, 3),
    (kites, null),
    (treatise, 12),
    (oldRoads, 6),
    (elsewhere, null),
    (barest, null),
  ];
  final today = hoard.now;
  for (final (n, (fic, chapter)) in kept.reversed.indexed) {
    hoard.now = today.subtract(Duration(days: kept.length - n));
    await api.observe([fic]);
    if (chapter == null) {
      await api.hoard(idOf(fic));
    } else {
      await api.progress(idOf(fic), chapter: chapter);
    }
  }
  hoard.now = today;
  api.close();
  return MemoryStore({StoreKey.server: phoneServer, StoreKey.token: token});
}

/// Hoards a fic called [title] as another device of the reader of [phone]
/// does (or their browser script): later than anything in the hoard, so
/// the first of it.
Future<void> hoardElsewhere(
  FakeHoard hoard,
  MemoryStore phone,
  String title,
) async {
  final api = hoard.client(token: await phone.read(StoreKey.token));
  hoard.now = hoard.now.add(const Duration(minutes: 1));
  final story = fic(id: '${title.hashCode}', title: title);
  await api.hoard(idOf(story), meta: story);
  api.close();
}
