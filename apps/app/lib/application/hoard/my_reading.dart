import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/hoard/reading_numbers.dart';
import 'package:flutter/foundation.dart';

/// The reader's reading in numbers, counted here from what their server
/// has written down.
class MyReading extends ChangeNotifier {
  new({
    required this._log,
    required this._fics,
    required this._session,
    required this._now,
  });

  final ReadingLogRepository _log;
  final HoardRepository _fics;
  final Session _session;
  final DateTime Function() _now;

  /// Null until the server has answered.
  ReadingNumbers? get numbers => _numbers;
  ReadingNumbers? _numbers;

  /// Why there is nothing to count, while nothing has been counted.
  ApiFailure? get problem => _problem;
  ApiFailure? _problem;

  /// True when the server is from before it could be asked.
  bool get serverTooOld => switch (_problem) {
    ApiError(status: 404) => true,
    _ => false,
  };

  bool get loading => _loading;
  bool _loading = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Counts afresh. What was counted before stays until the answer is in.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    await null;
    _problem = null;
    _changed();
    try {
      final log = await _log.readingLog();
      _numbers = ReadingNumbers(await _fics.library(), log, now: _now());
    } on ApiFailure catch (failure) {
      if (failure is ApiError && failure.signedOut) {
        await _session.signedOutElsewhere();
      } else if (_numbers == null) {
        _problem = failure;
      }
    } finally {
      _loading = false;
      _changed();
    }
  }
}
