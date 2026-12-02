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

/// A token made for one device or program (an e-reader bridge, the browser
/// script): it works in the reader's hoard only, and cannot change their
/// account.
@freezed
abstract class DeviceToken with _$DeviceToken {
  const factory({
    required int id,
    required String name,
    required String createdAt,

    /// The moment of its first use on the last day it was used. Null: never.
    String? lastUsedAt,
  }) = _DeviceToken;

  factory fromJson(Map<String, dynamic> json) => _$DeviceTokenFromJson(json);
}

/// One place the reader is signed in with their password: a browser, an
/// app.
@freezed
abstract class OpenSignIn with _$OpenSignIn {
  const factory({
    required int id,

    /// What signed in said it was: the device's name, or how it came to be.
    required String name,
    required String createdAt,
    String? lastUsedAt,

    /// True for the sign-in that asked.
    @Default(false) bool current,
  }) = _OpenSignIn;

  factory fromJson(Map<String, dynamic> json) => _$OpenSignInFromJson(json);
}

/// Everything that can act as the reader (`GET /v1/tokens`).
@freezed
abstract class Access with _$Access {
  const factory({
    @Default(<DeviceToken>[]) List<DeviceToken> tokens,
    @Default(<OpenSignIn>[]) List<OpenSignIn> sessions,
  }) = _Access;

  factory fromJson(Map<String, dynamic> json) => _$AccessFromJson(json);
}

/// A device token just made. [token] is said this once and never again.
@freezed
abstract class NewToken with _$NewToken {
  const factory({
    required int id,
    required String name,
    required String token,
  }) = _NewToken;

  factory fromJson(Map<String, dynamic> json) => _$NewTokenFromJson(json);
}

/// An invite to make an account on this server. It works once.
@freezed
abstract class Invite with _$Invite {
  const factory({
    required int id,
    required String createdAt,
    required bool used,

    /// The reminder its maker wrote on it.
    String? note,

    /// Who made it. Null: made from the server's command line.
    String? by,

    /// Who used it. Null when unused, or when that account has gone.
    String? usedBy,
  }) = _Invite;

  factory fromJson(Map<String, dynamic> json) => _$InviteFromJson(json);
}

/// An invite just made. [code] is said this once and never again.
@freezed
abstract class NewInvite with _$NewInvite {
  const factory({required String code, String? note}) = _NewInvite;

  factory fromJson(Map<String, dynamic> json) => _$NewInviteFromJson(json);
}

/// What the people who run a server see of an account: never its hoard,
/// ratings, notes or reading log.
@freezed
abstract class Person with _$Person {
  const factory({
    required String username,
    required String createdAt,

    /// The day of their last request. Null: never active.
    String? lastActiveAt,
    String? invitedBy,

    /// How many accounts exist because of this one: the people they
    /// invited, and the people those invited.
    @Default(0) int invited,
    @Default(false) bool suspended,

    /// True when they help run the server.
    @Default(false) bool admin,
  }) = _Person;

  factory fromJson(Map<String, dynamic> json) => _$PersonFromJson(json);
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

  String? get summary => _text('summary');

  String? get rating => _text('rating');

  String? get language => _text('language');

  /// The day it was first posted, as its site gives it.
  String? get publishedAt => _text('publishedAt');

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

/// A fic of the catalogue as it is shown outside the hoard: in a search,
/// as a suggestion, in the list of what the reader has said.
@freezed
abstract class Found with _$Found {
  const factory({
    required String site,
    required String siteWorkId,

    /// Its first page on its site.
    required String url,
    required String title,
    required bool complete,
    int? chaptersPosted,
    int? chaptersPlanned,
    int? words,
    String? updatedAt,
    @Default(<String, dynamic>{}) Map<String, dynamic> meta,

    /// The shelf it is on, when it is in the reader's hoard.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Shelf? shelf,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) Steer? signal,
    @Default(<String>[]) List<String> aspects,

    /// True once the reader has said "not interested".
    @Default(false) bool hidden,
  }) = _Found;

  factory fromJson(Map<String, dynamic> json) => _$FoundFromJson(json);
}

/// What a fic's details say, read out of what a client last saw of it.
extension FoundDetails on Found {
  WorkId get id => WorkId(site: site, siteWorkId: siteWorkId);

  /// The same for the same fic everywhere: `site:id`.
  String get key => '$site:$siteWorkId';

  Details get details => Details(meta);
}

/// One thing a suggested fic shares with a fic on the reader's side.
@freezed
abstract class Reason with _$Reason {
  const factory({
    /// fandom, relationship, tag, author or character.
    required String kind,
    required String tag,

    /// The title of the reader's fic it is shared with.
    required String because,

    /// True when that fic is one the reader chose "more like this" on.
    @Default(false) bool explicit,
  }) = _Reason;

  factory fromJson(Map<String, dynamic> json) => _$ReasonFromJson(json);
}

/// A fic suggested to the reader, and why.
@freezed
abstract class Suggestion with _$Suggestion {
  const factory({
    required Found work,
    @Default(<Reason>[]) List<Reason> reasons,
  }) = _Suggestion;

  factory fromJson(Map<String, dynamic> json) => _$SuggestionFromJson(json);
}

/// One page of suggestions.
@freezed
abstract class Suggestions with _$Suggestions {
  const factory({
    /// How many fics the server has seen at all.
    required int catalogue,

    /// How many it suggests to this reader.
    required int total,
    required List<Suggestion> recommendations,
  }) = _Suggestions;

  factory fromJson(Map<String, dynamic> json) => _$SuggestionsFromJson(json);
}

/// One page of a search of the catalogue.
@freezed
abstract class SearchPage with _$SearchPage {
  const factory({
    /// How many fics match and are shown (those in the hoard are not).
    required int total,

    /// How many fics match and are in the reader's hoard.
    required int inLibrary,
    required List<Found> works,
  }) = _SearchPage;

  factory fromJson(Map<String, dynamic> json) => _$SearchPageFromJson(json);
}

/// A fandom of the catalogue, under the name most of its fics use.
@freezed
abstract class Fandom with _$Fandom {
  const factory({
    /// What the server knows it by, whatever each site calls it.
    required String key,
    required String fandom,
    required int works,
  }) = _Fandom;

  factory fromJson(Map<String, dynamic> json) => _$FandomFromJson(json);
}

/// The orders a search of the catalogue can come in.
enum BrowseOrder { updated, longest, shortest, title }

/// What is asked of the catalogue.
@freezed
abstract class BrowseQuery with _$BrowseQuery {
  const factory({
    /// Words, and words aimed at a kind of tag (`pairing:a/b`).
    @Default('') String q,

    /// A [Fandom.key]; null: any fandom.
    String? fandom,

    /// True: only fics that are complete.
    @Default(false) bool complete,
    @Default(BrowseOrder.updated) BrowseOrder sort,
  }) = _BrowseQuery;
}

/// One fic of a list being brought into a hoard. A list of links has only
/// [work]; another Fic Hoard's export also says where the reader was.
@freezed
abstract class ImportWork with _$ImportWork {
  const factory({
    required WorkRef work,
    Shelf? status,
    int? chapter,
    int? rating,
    String? note,

    /// What the place it comes from knew about the fic (the `WorkMeta`
    /// shape of `packages/core`).
    Map<String, dynamic>? meta,
  }) = _ImportWork;
}

/// What bringing a list in would do: which of its fics are new to the
/// hoard and which are in it (each as `site:id`), and the links in it that
/// are not fics on a site the server knows.
@freezed
abstract class ImportPreview with _$ImportPreview {
  const factory({
    @JsonKey(name: 'new') required List<String> fresh,
    required List<String> have,
    required int unsupportedCount,

    /// The first fifty of them.
    required List<String> unsupported,
  }) = _ImportPreview;

  factory fromJson(Map<String, dynamic> json) => _$ImportPreviewFromJson(json);
}

/// What bringing a list in did.
@freezed
abstract class ImportDone with _$ImportDone {
  const factory({
    required int added,
    required int already,
    required int unsupportedCount,
    required List<String> unsupported,
  }) = _ImportDone;

  factory fromJson(Map<String, dynamic> json) => _$ImportDoneFromJson(json);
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
