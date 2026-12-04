import 'package:freezed_annotation/freezed_annotation.dart';

part 'work.freezed.dart';
part 'work.g.dart';

/// A fic as the catalogue knows it.
@freezed
abstract class Work with _$Work {
  const factory({
    required String site,
    required String siteWorkId,
    required String url,

    /// Where to open the fic to carry on: the next unread chapter where the
    /// site can be linked by chapter, otherwise its chapter list.
    required String readUrl,
    required String title,
    required bool complete,
    int? chaptersPosted,
    int? chaptersPlanned,
    int? words,
    String? updatedAt,

    /// When the catalogue last heard about this fic. Null: never.
    String? observedAt,

    /// The fic's details as a client last saw them on its site.
    @Default(<String, dynamic>{}) Map<String, dynamic> meta,
  }) = _Work;

  factory fromJson(Map<String, dynamic> json) => _$WorkFromJson(json);
}

/// What the catalogue holds about a fic, read out of [Work.meta].
extension WorkDetails on Work {
  /// How the server is told which fic this is.
  WorkId get id => WorkId(site: site, siteWorkId: siteWorkId);

  /// False for a fic known only by its address: nobody has opened its page
  /// with a Fic Hoard reader yet, so there is no title to show.
  bool get known => observedAt != null;

  Details get details => Details(meta);

  List<String> get authors => details.authors;

  List<String> get fandoms => details.fandoms;

  List<String> get relationships => details.relationships;

  List<String> get characters => details.characters;

  List<String> get tags => details.tags;

  String? get summary => details.summary;
}

/// A fic's details as a client last saw them on its site (the `WorkMeta`
/// shape of `packages/core`), read with care: any of it may be missing.
extension type const Details(Map<String, dynamic> meta) {
  List<String> get authors => [
    for (final author in _list('authors'))
      if (author is Map && author['name'] is String) author['name'] as String,
  ];

  List<String> get fandoms => _strings('fandoms');

  List<String> get relationships => _strings('relationships');

  List<String> get characters => _strings('characters');

  List<String> get tags => _strings('tags');

  List<String> get warnings => _strings('warnings');

  /// Archive of Our Own's categories: "F/M", "Gen", …
  List<String> get categories => _strings('categories');

  String? get summary => _text('summary');

  String? get rating => _text('rating');

  String? get language => _text('language');

  /// The day it was first posted, as its site gives it.
  String? get publishedAt => _text('publishedAt');

  /// How many readers liked it, as its site counts them: kudos on Archive
  /// of Our Own, favourites on FanFiction.Net, likes on a forum.
  int? get likes => _count('likes');

  /// Bookmarks on Archive of Our Own, follows on FanFiction.Net, watchers
  /// on a forum.
  int? get follows => _count('follows');

  /// Comments on Archive of Our Own, reviews on FanFiction.Net, replies on
  /// a forum.
  int? get comments => _count('comments');

  /// Hits on Archive of Our Own, views on a forum.
  int? get hits => _count('hits');

  int? _count(String key) {
    final value = meta[key];
    return value is int && value >= 0 ? value : null;
  }

  String? _text(String key) {
    final value = meta[key];
    return value is String && value.isNotEmpty ? value : null;
  }

  List<dynamic> _list(String key) {
    final value = meta[key];
    return value is List ? value : const [];
  }

  List<String> _strings(String key) => _list(key).whereType<String>().toList();
}

/// How a client names a fic to the server: by any address of it, or by its
/// site and the site's own id for it.
@freezed
sealed class WorkRef with _$WorkRef {
  const factory url(String url) = WorkUrl;

  const factory id({required String site, required String siteWorkId}) = WorkId;

  const new _();

  Map<String, dynamic> toJson() => switch (this) {
    WorkUrl(:final url) => {'url': url},
    WorkId(:final site, :final siteWorkId) => {
      'site': site,
      'siteWorkId': siteWorkId,
    },
  };
}
