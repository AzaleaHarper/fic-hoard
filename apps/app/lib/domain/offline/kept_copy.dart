import 'package:fic_hoard/domain/work/work.dart';

/// A fic downloaded to the reader's phone, for reading where there is no
/// connection: which fic, what it is called, and each chapter kept, in
/// order from the first. The chapters' text is kept beside this, one
/// chapter at a time, and only ever on the phone: never sent anywhere.
final class KeptCopy {
  const new({
    required this.fic,
    required this.title,
    required this.authors,
    required this.chapters,
    required this.keptAt,
    this.meta = const {},
    this.planned,
  });

  /// Made again from what [toJson] wrote. Null: it is not a copy's.
  static KeptCopy? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final site = json['site'];
    final id = json['siteWorkId'];
    final title = json['title'];
    final kept = DateTime.tryParse('${json['keptAt']}');
    if (site is! String || id is! String || title is! String || kept == null) {
      return null;
    }
    final chapters = <KeptChapter>[];
    for (final each in json['chapters'] as List<dynamic>? ?? const []) {
      final chapter = KeptChapter.fromJson(each);
      if (chapter == null || chapter.here != chapters.length + 1) return null;
      chapters.add(chapter);
    }
    return KeptCopy(
      fic: WorkId(site: site, siteWorkId: id),
      title: title,
      authors: [
        for (final author in json['authors'] as List<dynamic>? ?? const [])
          if (author is String) author,
      ],
      chapters: chapters,
      keptAt: kept,
      meta: json['meta'] is Map<String, dynamic>
          ? json['meta'] as Map<String, dynamic>
          : const {},
      planned: json['planned'] is int ? json['planned'] as int : null,
    );
  }

  final WorkId fic;
  final String title;
  final List<String> authors;

  /// Every chapter kept: chapter 1 first, and none missing between.
  final List<KeptChapter> chapters;

  /// When it was last downloaded or brought up to date.
  final DateTime keptAt;

  /// What the fic's page said of it, as the server takes it: so that the
  /// fic can be known where there is no connection.
  final Map<String, dynamic> meta;

  /// How many chapters there are to be, where its writer said.
  final int? planned;

  /// How many chapters are kept.
  int get count => chapters.length;

  /// Chapter [here], where it is kept.
  KeptChapter? chapter(int here) =>
      here >= 1 && here <= chapters.length ? chapters[here - 1] : null;

  /// The kept chapter at [address] (its site's address for it), if any.
  KeptChapter? at(Uri address) {
    for (final chapter in chapters) {
      if (chapter.address == address) return chapter;
    }
    return null;
  }

  /// This copy, with [chapter] kept (in place of a chapter of the same
  /// number, or after the last).
  KeptCopy keeping(KeptChapter chapter, {required DateTime at}) {
    final here = chapter.here;
    if (here < 1 || here > chapters.length + 1) return this;
    return KeptCopy(
      fic: fic,
      title: title,
      authors: authors,
      chapters: [...chapters.take(here - 1), chapter, ...chapters.skip(here)],
      keptAt: at,
      meta: meta,
      planned: planned,
    );
  }

  Map<String, dynamic> toJson() => {
    'site': fic.site,
    'siteWorkId': fic.siteWorkId,
    'title': title,
    'authors': authors,
    'chapters': [for (final chapter in chapters) chapter.toJson()],
    'keptAt': keptAt.toUtc().toIso8601String(),
    'meta': meta,
    'planned': planned,
  };
}

/// One chapter of a [KeptCopy]: which, where on its site it was read
/// from, and what it is called.
final class KeptChapter {
  const new({required this.here, required this.address, this.title});

  static KeptChapter? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final here = json['here'];
    final address = Uri.tryParse('${json['address']}');
    if (here is! int || address == null || !address.hasScheme) return null;
    return KeptChapter(
      here: here,
      address: address,
      title: json['title'] is String ? json['title'] as String : null,
    );
  }

  /// Which chapter, from 1.
  final int here;

  /// Its page on its site.
  final Uri address;
  final String? title;

  Map<String, dynamic> toJson() => {
    'here': here,
    'address': '$address',
    if (title != null) 'title': title,
  };
}
