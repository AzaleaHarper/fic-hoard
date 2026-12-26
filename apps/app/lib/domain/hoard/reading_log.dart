import 'package:freezed_annotation/freezed_annotation.dart';

part 'reading_log.freezed.dart';
part 'reading_log.g.dart';

/// What the server has written down of the reader's reading: every move of
/// their place in a fic they keep.
@freezed
abstract class ReadingLog with _$ReadingLog {
  const factory({
    /// When the record begins: the day the reader's account was made.
    required String since,

    /// In the order the server was told.
    required List<Move> moves,
  }) = _ReadingLog;

  factory fromJson(Map<String, dynamic> json) => _$ReadingLogFromJson(json);
}

/// One move of the reader's place in a fic, forward or back.
@freezed
abstract class Move with _$Move {
  const factory({
    required String site,
    required String siteWorkId,

    /// When it was read, as whoever told of it said.
    required String at,
    required int fromChapter,
    required int toChapter,

    /// What told of it: the app, a browser, an e-reader's bridge.
    String? client,
  }) = _Move;

  factory fromJson(Map<String, dynamic> json) => _$MoveFromJson(json);
}

/// What a move says of itself.
extension MoveFacts on Move {
  /// The fic, as its entry in the hoard is called (`EntryKey`).
  String get key => '$site:$siteWorkId';

  /// True for a chapter that came with a list brought in from somewhere
  /// else: [at] is when it was brought in, and nobody knows when it was
  /// read.
  bool get imported => client == 'import';
}

/// Where the reader's reading log is asked for. No answer, or a refusal, is
/// thrown as an `ApiFailure`.
abstract interface class ReadingLogRepository {
  Future<ReadingLog> readingLog();
}
