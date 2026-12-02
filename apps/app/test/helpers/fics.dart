import 'package:fic_hoard/core/api/models.dart';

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
