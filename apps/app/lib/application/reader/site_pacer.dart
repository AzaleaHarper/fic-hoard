import 'dart:async';

/// The fic sites are asked for pages out of the reader's sight by more
/// than one part of the app: Browse reading a site's list, a download
/// reading a chapter. Each of them asks through this, which keeps one
/// site's pages apart: none is asked for sooner after the last page
/// asked of that site than its asker says, whoever asked for that one.
/// (Each site by itself: one site waits for nothing asked of another.)
///
/// A site that says it is being asked too often is left alone a while:
/// no page of it is asked for out of sight, whoever would ask.
class SitePacer {
  new({DateTime Function()? now, Future<void> Function(Duration)? pause})
    : _now = now ?? DateTime.now,
      _pause = pause ?? Future<void>.delayed;

  final DateTime Function() _now;
  final Future<void> Function(Duration) _pause;

  /// How long a site that said it is being asked too often is left alone.
  /// (Archive of Our Own, by its published settings, counts what it is
  /// asked over five minutes, and refuses until they are over. What a
  /// site says of how long to wait does not reach the app from the
  /// phone's web view.)
  static const leftAloneFor = Duration(minutes: 5);

  /// When each site was last asked for a page out of sight.
  final _asked = <String, DateTime>{};

  /// Until when each site that said it is asked too often is left alone.
  final _alone = <String, DateTime>{};

  /// [site] said it is being asked too often (it answered a page with
  /// "429 Too Many Requests"): it is left alone for [leftAloneFor] from
  /// now. Says until when.
  DateTime tooOften(String site) => _alone[site] = _now().add(leftAloneFor);

  /// Until when [site] is left alone. Null: it is not.
  DateTime? leftAloneUntil(String site) {
    final until = _alone[site];
    if (until == null) return null;
    final now = _now();
    if (!until.isAfter(now)) {
      _alone.remove(site);
      return null;
    }
    // (A clock set back: it is left alone from now, not longer.)
    if (until.difference(now) > leftAloneFor) {
      return _alone[site] = now.add(leftAloneFor);
    }
    return until;
  }

  /// Waits until [site] can be asked for a page: [after] the page last
  /// asked of it, and then counts this one as asked. False: the page is
  /// not to be asked for, and is not counted: [still] said meanwhile that
  /// it is no longer wanted, or the site is left alone
  /// ([leftAloneUntil]).
  Future<bool> turn(
    String site,
    Duration after, {
    bool Function()? still,
  }) async {
    while (true) {
      if (still != null && !still()) return false;
      if (leftAloneUntil(site) != null) return false;
      final now = _now();
      var last = _asked[site];
      // (A clock set back: the last page was asked for now, not later.)
      if (last != null && last.isAfter(now)) last = _asked[site] = now;
      final wait = last == null ? Duration.zero : after - now.difference(last);
      if (wait <= Duration.zero) {
        _asked[site] = now;
        return true;
      }
      await _pause(wait);
    }
  }
}
