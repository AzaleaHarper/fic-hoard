import 'package:fic_hoard/domain/hoard/entry.dart';

/// When a chapter counts as read: its end is on screen, and it has been
/// there to be read for a few seconds. Opening a page that happens to be
/// short, or flicking to the bottom and away, reads nothing.
class EndWatch {
  new(DateTime since) : _since = since;

  /// How long a chapter has to have been there to be read.
  static const dwell = Duration(seconds: 4);

  DateTime _since;
  DateTime? _due;

  /// The chapter is there to be read from [now] on: it was laid out, or
  /// the fic was hoarded.
  void restart(DateTime now) {
    _since = now;
    _due = null;
  }

  /// Looks at the page. True when the chapter counts as read.
  bool look({required bool atEnd, required DateTime now}) {
    if (!atEnd) {
      _due = null;
      return false;
    }
    final soonest = _since.add(dwell);
    final due = _due ??= now.isAfter(soonest) ? now : soonest;
    return !now.isBefore(due);
  }
}

/// Keeps the reader's place inside a chapter they have not finished: where
/// to open it, and when a new place is worth telling the server.
class PlaceWatch {
  /// How long the page has to rest before its place is told.
  static const still = Duration(seconds: 2);

  /// Less than this from the top is the top.
  static const _top = 0.02;

  double? _told;
  double _seen = 0;
  DateTime? _since;

  /// True once the first look has been had.
  bool get begun => _told != null;

  /// The first look at a chapter, [through] it. Answers how far to scroll
  /// to be back where the reader stopped, or null to stay: nothing was
  /// kept for this chapter, or the reader has moved already.
  double? begin({
    required double through,
    required int here,
    required Place? kept,
    required DateTime now,
  }) {
    final to = kept != null && kept.chapter == here ? kept.fraction : 0.0;
    _told = to;
    _seen = through;
    _since = now;
    return to >= _top && through <= _top ? to : null;
  }

  /// The reader went (or was taken) to [through] on purpose: that is where
  /// they are, with nothing new to tell until they move again.
  void moved(double through, DateTime now) {
    _seen = through;
    _since = now;
  }

  /// A later look. Answers the place to tell the server, or null: the
  /// page is still moving, or is where the server already has it.
  double? look({required double through, required DateTime now}) {
    final told = _told;
    if (told == null) return null;
    if ((through - _seen).abs() > 0.002) {
      _seen = through;
      _since = now;
      return null;
    }
    if (now.difference(_since!) < still) return null;
    return _tell(through, least: 0.01);
  }

  /// The reader is leaving. Answers the place to tell, or null.
  double? leave(double through) =>
      _told == null ? null : _tell(through, least: 0.005);

  /// Telling the server [place] did not work: it is told again at the next
  /// rest.
  void untold(double place, double before) {
    if (_told == place) _told = before;
  }

  /// What the server was last told.
  double get told => _told ?? 0;

  double? _tell(double through, {required double least}) {
    if ((through - _told!).abs() < least) return null;
    return _told = (through * 1000).round() / 1000;
  }
}
