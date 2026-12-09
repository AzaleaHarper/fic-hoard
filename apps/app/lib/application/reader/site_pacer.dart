import 'dart:async';

/// The fic sites are asked for pages out of the reader's sight by more
/// than one part of the app: Browse reading a site's list, a download
/// reading a chapter. Each of them asks through this, which keeps one
/// site's pages apart: none is asked for sooner after the last page
/// asked of that site than its asker says, whoever asked for that one.
/// (Each site by itself: one site waits for nothing asked of another.)
class SitePacer {
  new({DateTime Function()? now, Future<void> Function(Duration)? pause})
    : _now = now ?? DateTime.now,
      _pause = pause ?? Future<void>.delayed;

  final DateTime Function() _now;
  final Future<void> Function(Duration) _pause;

  /// When each site was last asked for a page out of sight.
  final _asked = <String, DateTime>{};

  /// Waits until [site] can be asked for a page: [after] the page last
  /// asked of it, and then counts this one as asked. False: [still] said
  /// meanwhile that the page is no longer wanted; it is not counted.
  Future<bool> turn(
    String site,
    Duration after, {
    bool Function()? still,
  }) async {
    while (true) {
      if (still != null && !still()) return false;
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
