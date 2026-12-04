import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// The reader's hoard: the fics they keep, and where they are in each.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class HoardRepository {
  /// The reader's hoard, or one shelf of it.
  Future<List<Entry>> library({Shelf? shelf});

  /// Adds a fic to the hoard, or moves it to another shelf. [meta] is what
  /// a page of the fic's site says of it, for the catalogue.
  Future<Entry> hoard(WorkRef work, {Shelf? shelf, Map<String, dynamic>? meta});

  /// The entries, if any, of up to 200 fics: the ones among [works] that
  /// are in the hoard.
  Future<List<Entry>> lookup(List<WorkId> works);

  Future<Entry> entry(WorkId work);

  /// Removes the fic from the hoard, with its reading log.
  Future<void> unhoard(WorkId work);

  /// Says the reader has reached [chapter] (0: not started). Progress only
  /// goes forward unless [reread] says going back is meant. [meta] is what
  /// a page of the fic's site says of it, for the catalogue. [at] is when
  /// it was read, where that was a while ago (read with no connection, told
  /// later): going back from before newer reading is not taken. With
  /// [onlyIfHoarded], a fic not in the hoard is refused (a 404) rather than
  /// hoarded.
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
    Map<String, dynamic>? meta,
    DateTime? at,
    bool onlyIfHoarded = false,
  });

  /// Remembers where the reader stopped inside [chapter], which they have
  /// not finished: [fraction] of the way through it. It marks nothing
  /// read. A place in a chapter already read is not kept, and a fic
  /// outside the hoard has none (a 404). [at] is when the reader was
  /// there, where that was a while ago (read with no connection, told
  /// later): a newer place, from wherever it was told, is not undone by it.
  Future<Entry> keepPlace(
    WorkId work, {
    required int chapter,
    required double fraction,
    DateTime? at,
  });

  /// Puts a hoarded fic on another shelf.
  Future<Entry> move(WorkId work, Shelf shelf);

  /// The reader's own rating, 1 to 5; null takes it away.
  Future<Entry> rate(WorkId work, int? rating);

  /// The reader's own note; null takes it away.
  Future<Entry> annotate(WorkId work, String? note);

  /// Stops showing [works] (or, without them, everything) as new.
  Future<void> markSeen({List<WorkId>? works});

  /// Asks what bringing [works] (1 to 500 of them) in would do. Nothing is
  /// changed.
  Future<ImportPreview> previewImport(List<ImportWork> works);

  /// Brings [works] (1 to 500 of them) into the hoard: on the shelf each
  /// comes with, or else on [shelf]. It only adds: a fic already hoarded is
  /// left exactly as it is.
  Future<ImportDone> importWorks(List<ImportWork> works, {Shelf? shelf});
}
