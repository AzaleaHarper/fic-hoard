import 'dart:convert';

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// The most links looked at in one list.
const importMost = 10000;

/// The fics found in a piece of text.
class FoundWorks {
  const new({required this.works, this.export = false, this.over = 0});

  final List<ImportWork> works;

  /// True when the text was a Fic Hoard export: each fic comes with its
  /// shelf, the chapter reached, the rating and the note.
  final bool export;

  /// How many links past [importMost] were not looked at.
  final int over;

  /// [works] in pieces the server accepts. An export's fics carry what was
  /// known of them, so fewer go in a piece.
  Iterable<List<ImportWork>> get parts sync* {
    final size = export ? 25 : 500;
    for (var from = 0; from < works.length; from += size) {
      final to = from + size < works.length ? from + size : works.length;
      yield works.sublist(from, to);
    }
  }
}

/// What the server says bringing a list in would do.
class ImportCheck {
  const new({
    this.fresh = const {},
    this.have = const {},
    this.unsupportedCount = 0,
  });

  /// The fics new to the hoard, and those already in it, as `site:id`.
  final Set<String> fresh;
  final Set<String> have;

  /// How many links in the list are not fics on a site the server knows.
  final int unsupportedCount;
}

// A link ends at a space, a quote, a bracket closing what it is in, or a
// comma: what stands around links in lists, tables, pages and backups.
final _link = RegExp('https?://[^\\s"\'<>\\\\)\\]},]+');

/// The fics in [text]. A Fic Hoard export brings shelves, chapters reached,
/// ratings and notes with it; anything else is searched for links, whatever
/// it is (a list, a spreadsheet, a browser's bookmarks, another tracker's
/// backup). Which of the links are fics is for the server to say.
FoundWorks worksIn(String text) {
  final export = _export(text);
  if (export != null) return FoundWorks(works: export, export: true);
  final links = {for (final match in _link.allMatches(text)) match.group(0)!};
  return FoundWorks(
    works: [
      for (final link in links.take(importMost))
        ImportWork(work: WorkRef.url(link)),
    ],
    over: links.length > importMost ? links.length - importMost : 0,
  );
}

List<ImportWork>? _export(String text) {
  final Object? data;
  try {
    data = jsonDecode(text);
  } on FormatException {
    return null;
  }
  final library = data is Map<String, dynamic> ? data['library'] : null;
  if (library is! List || library.isEmpty) return null;
  final works = <ImportWork>[];
  for (final entry in library) {
    final work = entry is Map<String, dynamic> ? entry['work'] : null;
    if (entry is! Map<String, dynamic> || work is! Map<String, dynamic>) {
      return null;
    }
    final site = work['site'];
    final id = work['siteWorkId'];
    if (site is! String || id is! String || site.isEmpty || id.isEmpty) {
      return null;
    }
    final chapter = entry['lastChapter'];
    final rating = entry['rating'];
    final note = entry['note'];
    final meta = work['meta'];
    works.add(
      ImportWork(
        work: WorkRef.id(site: site, siteWorkId: id),
        status: _shelves[entry['status']],
        chapter: chapter is int && chapter > 0 ? chapter : null,
        rating: rating is int ? rating : null,
        note: note is String ? note : null,
        meta: meta is Map<String, dynamic> ? meta : null,
      ),
    );
  }
  return works;
}

const Map<String, Shelf> _shelves = {
  'to_read': Shelf.toRead,
  'reading': Shelf.reading,
  'waiting': Shelf.waiting,
  'finished': Shelf.finished,
  'dropped': Shelf.dropped,
};
