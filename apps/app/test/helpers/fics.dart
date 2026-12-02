import 'package:fic_hoard/core/api/models.dart';
import 'package:fic_hoard/core/app_store.dart';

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
};

/// How the server is told which fic a report made with [fic] is about.
WorkId idOf(Map<String, dynamic> fic) => WorkId(
  site: fic['site'] as String,
  siteWorkId: fic['siteWorkId'] as String,
);

/// Being read, and two chapters have been posted since.
final Map<String, dynamic> longWay = fic();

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
  await api.observe([longWay, threeRooms, paperBoats, oldRoads]);
  await api.hoard(unopened);
  await api.progress(idOf(oldRoads), chapter: 6);
  await api.move(idOf(oldRoads), Shelf.dropped);
  hoard.now = today.subtract(const Duration(days: 9));
  await api.progress(idOf(paperBoats), chapter: 2);
  hoard.now = today.subtract(const Duration(days: 5));
  await api.progress(idOf(longWay), chapter: 3);
  hoard.now = today.subtract(const Duration(days: 2));
  await api.progress(idOf(threeRooms), chapter: 3);
  await api.observe([fic(chapters: 7, words: 55900, updatedAt: '2026-06-12')]);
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
