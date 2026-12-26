import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalogue.freezed.dart';
part 'catalogue.g.dart';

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

/// A part of a series the catalogue holds.
typedef FoundPart = ({
  /// The series' number on its site.
  String series,
  int position,
  Found work,
});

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

/// A name fics of the catalogue carry (a character, a pairing, a tag),
/// and how many fics carry it.
@freezed
abstract class CatalogueName with _$CatalogueName {
  const factory({required String name, required int works}) = _CatalogueName;

  factory fromJson(Map<String, dynamic> json) => _$CatalogueNameFromJson(json);
}

/// The orders a search can come in. The counts are each site's own:
/// liked is kudos on Archive of Our Own, favourites on FanFiction.Net and
/// likes on a forum; followed is bookmarks, follows or watchers; commented
/// is comments, reviews or replies; read is hits or views.
enum BrowseOrder {
  updated,
  published,
  liked,
  followed,
  commented,
  read,
  longest,
  shortest,
  title,
}

/// How a fic stands in an order: what it is compared by, and which way.
extension BrowseOrderValues on BrowseOrder {
  /// True when the first is the largest (or newest); false for the
  /// shortest and by title.
  bool get descending => this != BrowseOrder.shortest && this != .title;

  /// What [work] is compared by in this order; null when its site does
  /// not say (it goes after everything that does).
  Comparable<Object>? valueOf(Found work) => switch (this) {
    .updated => work.updatedAt,
    .published => work.details.publishedAt,
    .liked => work.details.likes,
    .followed => work.details.follows,
    .commented => work.details.comments,
    .read => work.details.hits,
    .longest || .shortest => work.words,
    .title => work.title.toLowerCase(),
  } as Comparable<Object>?;

  /// [a] and [b] in this order: below zero when [a] comes first.
  int compare(Found a, Found b) {
    final x = valueOf(a);
    final y = valueOf(b);
    if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
    return descending ? y.compareTo(x) : x.compareTo(y);
  }
}

/// What is asked of the catalogue.
@freezed
abstract class BrowseQuery with _$BrowseQuery {
  const factory({
    /// What the reader typed into the search box: words, and words aimed
    /// at a kind of tag (`pairing:a/b`).
    @Default('') String q,

    /// What the search is narrowed by: a [Filters] line
    /// (`rating:teen fandom:"The Owl House"`), chosen in the form or typed.
    @Default('') String filters,
    @Default(BrowseOrder.updated) BrowseOrder sort,
  }) = _BrowseQuery;
}

/// A search of the catalogue, read.
extension BrowseQueryParts on BrowseQuery {
  /// The filters, taken apart.
  Filters get chosen => Filters.parse(filters);

  /// The whole search, as the server takes it: the words, then the
  /// filters.
  String get asked =>
      [q.trim(), filters.trim()].where((part) => part.isNotEmpty).join(' ');

  /// True when anything narrows the search.
  bool get narrowed => asked.isNotEmpty;
}
