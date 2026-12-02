import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// What the reader says about fics to steer what is suggested to them.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
/// A refusal or no answer is thrown as an `ApiFailure`.
abstract interface class SteeringRepository {
  /// Says "more like this", "less like this", "do not learn from this", or
  /// (null) nothing.
  Future<Steering> steer(WorkId work, Steer? signal);

  /// Narrows "more" or "less" to parts of the fic; empty: all of it.
  Future<Steering> steerBy(WorkId work, List<String> aspects);

  /// Says "not interested": the fic is never suggested again.
  Future<Found> hide(WorkId work);

  /// Everything the reader has said to steer suggestions, newest first.
  Future<List<Found>> signals();

  /// Takes back all that was said about [work].
  Future<void> clearSignal(WorkId work);

  /// The tags the reader never wants suggested.
  Future<List<String>> exclusions();

  /// Replaces them with [tags]; answers what is now kept.
  Future<List<String>> exclude(List<String> tags);
}
