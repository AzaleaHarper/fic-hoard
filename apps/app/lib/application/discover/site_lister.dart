import 'dart:async';

import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';

/// Reads a fic site's own list of fics (its search) out of the reader's
/// sight, as the reader's window on the site would read it: on the
/// reader's device, signed in as they are there. Never anything else's
/// fetching: the server never asks a site for anything.
abstract interface class SiteLister {
  /// What the page at [address] is: a [ListingPage] of the fics it lists,
  /// or another page (one that lists nothing; one that asks the reader
  /// something first). Null: it did not answer in time, or the same site
  /// was asked for another page meanwhile.
  Future<SitePage?> read(Uri address);

  /// True when the device can read a site's page now. (On Android, what
  /// shows a page can be too old to run what reads it; it can be updated
  /// at any time.)
  Future<bool> usable();
}

/// A [SiteLister] over windows on the sites that are never shown: one for
/// each site, made when it is first asked for, each page read in it as
/// the reader's own window reads one.
class HiddenSiteLister implements SiteLister {
  new(
    this._window, {
    this._webView,
    this.within = const Duration(seconds: 20),
    this.settle = const Duration(seconds: 3),
  });

  final SiteView Function() _window;

  /// What shows a site's page on this device, where it is a part with a
  /// version of its own (Android's): asked each time.
  final Future<WebViewPart?> Function()? _webView;

  /// How long a site has to show its list.
  final Duration within;

  /// How long a page that lists nothing is given to go on to another by
  /// itself (a site checking that a person is asking, then showing its
  /// page) before it is taken as the answer.
  final Duration settle;

  final _windows = <String, _Window>{};
  final _turns = <String, int>{};

  @override
  Future<bool> usable() async {
    final part = await _webView?.call();
    return part == null || !part.tooOld;
  }

  @override
  Future<SitePage?> read(Uri address) async {
    if (!isStorySite(address)) return null;
    final site = siteOf(address);
    final turn = _turns[site] = (_turns[site] ?? 0) + 1;
    bool overtaken() => _turns[site] != turn;
    // (A window the device ended is made again.)
    final window = switch (_windows[site]) {
      final kept? when !kept.died => kept,
      _ => _windows[site] = _Window(_window()),
    };
    final until = DateTime.now().add(within);
    Duration left() => until.difference(DateTime.now());

    final started = window.starts;
    final finished = window.finishes;
    await window.view.open(address);
    // Its first page to finish after this one was asked for.
    if (!await window.until(
      () => window.starts > started && window.finishes > finished,
      left(),
    )) {
      return null;
    }
    SitePage? seen;
    while (!overtaken() && !window.died) {
      final moved = window.starts;
      final loaded = window.finishes;
      seen = await window.view.look();
      if (overtaken()) return null;
      if (seen is ListingPage) return seen;
      // Not a list (yet): given a moment to go on to another page.
      final wait = left() < settle ? left() : settle;
      if (!await window.until(() => window.starts > moved, wait)) break;
      if (!await window.until(() => window.finishes > loaded, left())) {
        return null;
      }
    }
    return overtaken() || window.died ? null : seen;
  }
}

/// A hidden window, and what has happened in it.
class _Window implements SiteEvents {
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
