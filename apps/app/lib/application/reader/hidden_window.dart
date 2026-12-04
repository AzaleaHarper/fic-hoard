import 'dart:async';

import 'package:fic_hoard/application/reader/site_view.dart';

/// A window on a fic site that is never shown (Browse reads the sites'
/// searches in them; downloads read chapters), and what has happened in it.
class HiddenWindow implements SiteEvents {
  new(this.view) {
    view.events = this;
  }

  final SiteView view;
  int starts = 0;
  int finishes = 0;
  bool died = false;
  final _happened = StreamController<void>.broadcast(sync: true);

  /// Waits for [done] to be true, for no longer than [within]. False: it
  /// was not, or the window died.
  Future<bool> until(bool Function() done, Duration within) async {
    if (done()) return true;
    if (died || within <= Duration.zero) return false;
    final ready = Completer<bool>();
    final timer = Timer(within, () {
      if (!ready.isCompleted) ready.complete(false);
    });
    final listening = _happened.stream.listen((_) {
      if (ready.isCompleted) return;
      if (died) {
        ready.complete(false);
      } else if (done()) {
        ready.complete(true);
      }
    });
    try {
      return await ready.future;
    } finally {
      timer.cancel();
      await listening.cancel();
    }
  }

  /// Asks the page something ([asking]), for no longer than [within]. A
  /// page that does not answer in time (its script hangs, or the device
  /// never calls back) is taken as dead: whoever keeps the window makes
  /// another. Null: no answer.
  Future<T?> ask<T>(
    Future<T> Function(SiteView view) asking,
    Duration within,
  ) async {
    if (died || within <= Duration.zero) return null;
    try {
      return await asking(view).timeout(within);
    } on TimeoutException {
      pageDied();
      return null;
    }
  }

  @override
  void pageStarted() {
    starts++;
    _happened.add(null);
  }

  @override
  void pageFinished() {
    finishes++;
    _happened.add(null);
  }

  @override
  void pageDied() {
    died = true;
    _happened.add(null);
  }

  // A page out of sight that tries to go elsewhere is stopped, as the
  // reader's is; nobody is told.
  @override
  void wentOutside(Uri address, {bool? pressed}) {}
}
