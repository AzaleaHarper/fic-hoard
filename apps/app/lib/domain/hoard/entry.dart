import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'entry.freezed.dart';
part 'entry.g.dart';

/// The shelves a fic can be on. The server calls this the status.
@JsonEnum(fieldRename: FieldRename.snake)
enum Shelf { toRead, reading, waiting, finished, dropped }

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
    // A shelf that a newer server has and this app does not know: the fic
    // is still in the hoard, on To read, until it is moved.
    @JsonKey(unknownEnumValue: Shelf.toRead) required Shelf status,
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

/// A hoard entry's own name for its fic.
extension EntryKey on Entry {
  /// The same for the same fic everywhere: `site:id`.
  String get key => '${work.site}:${work.siteWorkId}';
}
