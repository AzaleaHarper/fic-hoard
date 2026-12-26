import 'package:fic_hoard/application/reader/hidden_window.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// Reads a fic's page on its site for what the site says of the fic now.
abstract interface class FicReader {
  /// What shows a site's page on this device, where it is too old to read
  /// any page with. Null: pages can be read.
  Future<WebViewPart?> tooOld();

  /// The page of [fic]: a [StoryPage] of that fic; an [OtherPage], where
  /// its site asks something first or has no such fic; or [TooOften].
  /// Null: no answer came. [still] false: it is not wanted any more, and is
  /// not asked for if it has not been.
  Future<SitePage?> read(WorkId fic, {required bool Function() still});
}

/// A [FicReader] over windows that are never shown, one for each site,
/// asking through the [SitePacer] that all of the app asks through.
class HiddenFicReader implements FicReader {
  new(
    this._window, {
    required this._pacer,
    this._webView,
    this.within = const Duration(seconds: 40),
    this.settle = const Duration(seconds: 3),
    this.rest = const Duration(seconds: 3),
  });

  final SiteView Function() _window;
  final SitePacer _pacer;

  /// What shows a site's page on this device, where it is a part with a
  /// version of its own (Android's).
  final Future<WebViewPart?> Function()? _webView;

  /// How long a page has to be read.
  final Duration within;

  /// How long a page that is not the fic's is given to go on to it by
  /// itself before it is taken as the answer.
  final Duration settle;

  /// How long after the last page asked of its site out of sight a fic's
  /// is asked for, at the soonest.
  final Duration rest;

  final _windows = <String, HiddenWindow>{};

  @override
  Future<WebViewPart?> tooOld() async {
    final part = await _webView?.call();
    return part != null && part.tooOld ? part : null;
  }

  @override
  Future<SitePage?> read(WorkId fic, {required bool Function() still}) async {
    // (A site this app does not know has no address here.)
    if (storySite(fic.site) == null) return null;
    final address = ficAddress(fic);
    if (!await _pacer.turn(fic.site, rest, still: still)) {
      return _pacer.leftAloneUntil(fic.site) == null ? null : const TooOften();
    }
    final window = switch (_windows[fic.site]) {
      final kept? when !kept.died => kept,
      _ => _windows[fic.site] = HiddenWindow(_window()),
    };
    // (Counted by a watch and not by the clock, which can be set.)
    final watch = Stopwatch()..start();
    Duration left() => within - watch.elapsed;

    final started = window.starts;
    final finished = window.finishes;
    await window.ask((view) => view.open(address), left());
    if (!await window.until(
      () => window.starts > started && window.finishes > finished,
      left(),
    )) {
      return null;
    }
    SitePage? seen;
    while (!window.died && left() > Duration.zero) {
      final moved = window.starts;
      final loaded = window.finishes;
      seen = await window.ask<SitePage?>((view) => view.look(), left());
      if (seen is TooOften) {
        _pacer.tooOften(fic.site, wait: seen.wait);
        return seen;
      }
      if (seen is StoryPage && seen.fic == fic) return seen;
      // Not the fic's (yet): given a moment to go on to another page.
      final wait = left() < settle ? left() : settle;
      if (!await window.until(() => window.starts > moved, wait)) break;
      if (!await window.until(() => window.finishes > loaded, left())) {
        return null;
      }
    }
    // (Another fic's page than was asked for says nothing of this one.)
    return window.died || seen is StoryPage ? null : seen;
  }
}
