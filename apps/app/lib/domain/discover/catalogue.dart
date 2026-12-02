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
