import 'package:freezed_annotation/freezed_annotation.dart';

part 'models.freezed.dart';
part 'models.g.dart';

/// The shelves a fic can be on. The server calls this the status.
@JsonEnum(fieldRename: FieldRename.snake)
enum Shelf { toRead, reading, waiting, finished, dropped }

/// What a reader says about a fic to steer what Discover suggests.
@JsonEnum()
enum Steer { more, less, exclude }

/// How a server lets people in.
@JsonEnum()
enum Signup { open, invite, closed }

/// What `GET /v1/health` answers: that a Fic Hoard server is here.
@freezed
abstract class Health with _$Health {
  const factory({required bool ok, required Signup signup, String? contact}) =
      _Health;

  factory fromJson(Map<String, dynamic> json) => _$HealthFromJson(json);
}

/// A sign-in: who, and the token that says so.
@freezed
abstract class SignedIn with _$SignedIn {
  const factory({required String username, required String token}) = _SignedIn;

  factory fromJson(Map<String, dynamic> json) => _$SignedInFromJson(json);
}

/// What `GET /v1/account` answers.
@freezed
abstract class Account with _$Account {
  const factory({
    required String username,
    required bool admin,
    String? email,
    String? createdAt,

    /// How many more invites this account may make. Null: no limit.
    int? invitesLeft,
  }) = _Account;

  factory fromJson(Map<String, dynamic> json) => _$AccountFromJson(json);
}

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

/// Where the reader stopped inside a chapter they have not finished.
@freezed
abstract class Place with _$Place {
  const factory({
    required int chapter,

    /// How far through that chapter's text, 0 to 1.
    required double fraction,
    required String at,
  }) = _Place;

  factory fromJson(Map<String, dynamic> json) => _$PlaceFromJson(json);
}

/// One fic in the reader's hoard.
@freezed
abstract class Entry with _$Entry {
  const factory({
    required Work work,
    required Shelf status,
    required int lastChapter,
    required int unreadChapters,
    required int newChapters,
    required bool newlyComplete,
    required String addedAt,
    Place? place,
    int? unreadWords,
    int? newWords,
    int? rating,
    String? note,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal,
    @Default(<String>[]) List<String> aspects,
    String? startedAt,
    String? finishedAt,
    String? progressAt,
  }) = _Entry;

  factory fromJson(Map<String, dynamic> json) => _$EntryFromJson(json);
}

/// What the reader has said about a fic to steer suggestions.
@freezed
abstract class Steering with _$Steering {
  const factory({
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal,

    /// What about the fic "more" or "less" is meant for; empty: all of it.
    @Default(<String>[]) List<String> aspects,
  }) = _Steering;

  factory fromJson(Map<String, dynamic> json) => _$SteeringFromJson(json);
}

/// What the catalogue holds about a fic, read out of [Work.meta].
extension WorkDetails on Work {
  /// How the server is told which fic this is.
  WorkId get id => WorkId(site: site, siteWorkId: siteWorkId);

  /// False for a fic known only by its address: nobody has opened its page
  /// with a Fic Hoard reader yet, so there is no title to show.
  bool get known => observedAt != null;

  List<String> get authors => [
    for (final author in _list('authors'))
      if (author is Map && author['name'] is String) author['name'] as String,
  ];

  List<String> get fandoms => _strings('fandoms');

  List<String> get relationships => _strings('relationships');

  List<String> get characters => _strings('characters');

  List<String> get tags => _strings('tags');

  String? get summary {
    final summary = meta['summary'];
    return summary is String && summary.isNotEmpty ? summary : null;
  }

  List<dynamic> _list(String key) {
    final value = meta[key];
    return value is List ? value : const [];
  }

  List<String> _strings(String key) => _list(key).whereType<String>().toList();
}

/// A hoard entry's own name for its fic.
extension EntryKey on Entry {
  /// The same for the same fic everywhere: `site:id`.
  String get key => '${work.site}:${work.siteWorkId}';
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
