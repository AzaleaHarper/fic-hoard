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

  /// Adds a fic to the hoard, or moves it to another shelf.
  Future<Entry> hoard(WorkRef work, {Shelf? shelf});

  Future<Entry> entry(WorkId work);

  /// Removes the fic from the hoard, with its reading log.
  Future<void> unhoard(WorkId work);

  /// Says the reader has reached [chapter] (0: not started). Progress only
  /// goes forward unless [reread] says going back is meant.
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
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
