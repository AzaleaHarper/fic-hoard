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
