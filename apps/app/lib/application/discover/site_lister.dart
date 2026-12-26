import 'package:fic_hoard/application/reader/hidden_window.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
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
  /// something first; [TooOften], where the site says it is asked too
  /// often, or said so a short while ago and was not asked). Null: it did
  /// not answer in time, or the same site was asked for another page
  /// meanwhile.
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
    this._pacer,
    this.within = const Duration(seconds: 20),
    this.settle = const Duration(seconds: 3),
    this.rest = const Duration(seconds: 1),
  });

  final SiteView Function() _window;

  /// What shows a site's page on this device, where it is a part with a
  /// version of its own (Android's): asked each time.
  final Future<WebViewPart?> Function()? _webView;

  /// What keeps the pages asked of one site out of sight apart, whoever
  /// asks for them. Null: nothing does.
  final SitePacer? _pacer;

  /// How long after the last page asked of a site out of sight its list
  /// is asked for, at the soonest. (Short: the reader is waiting for it.)
  final Duration rest;

  /// How long a site has to show its list.
  final Duration within;

  /// How long a page that lists nothing is given to go on to another by
  /// itself (a site checking that a person is asking, then showing its
  /// page) before it is taken as the answer.
  final Duration settle;

  final _windows = <String, HiddenWindow>{};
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
    // (One overtaken while it waited its turn is not asked for at all;
    // nor is one of a site that said it is asked too often, and is left
    // alone: that is said in its place.)
    if (_pacer case final pacer?
        when !await pacer.turn(site, rest, still: () => !overtaken())) {
      return overtaken() || pacer.leftAloneUntil(site) == null
          ? null
          : const TooOften();
    }
    // (A window the device ended is made again.)
    final window = switch (_windows[site]) {
      final kept? when !kept.died => kept,
      _ => _windows[site] = HiddenWindow(_window()),
    };
    final until = DateTime.now().add(within);
    Duration left() => until.difference(DateTime.now());

    final started = window.starts;
    final finished = window.finishes;
    await window.ask((view) => view.open(address), left());
    if (window.died) return null;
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
      seen = await window.ask<SitePage?>((view) => view.look(), left());
      if (overtaken()) return null;
      if (seen is ListingPage) return seen;
      // The site would not give the page, saying it is asked too often:
      // it is left alone a while, by whoever asks it out of sight.
      if (seen is TooOften) {
        _pacer?.tooOften(site, wait: seen.wait);
        return seen;
      }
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
