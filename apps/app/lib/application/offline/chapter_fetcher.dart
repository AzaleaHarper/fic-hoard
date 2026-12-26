import 'package:fic_hoard/application/reader/hidden_window.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';

/// What came of reading a chapter's page out of sight.
sealed class Fetched {
  const new();
}

/// The chapter, as its page told it ([answer], to be kept) and as it is
/// drawn ([chapter]); [page] is what the page said of the fic.
final class FetchedChapter extends Fetched {
  const new({required this.answer, required this.chapter, required this.page});

  final String answer;
  final Chapter chapter;
  final StoryPage page;
}

/// The page is not a chapter that can be read: the site asks something
/// first (to sign in; whether the reader is old enough), or there is no
/// such fic.
final class NoChapter extends Fetched {
  const new(this.page);

  final SitePage page;
}

/// The page was not read: the site says it is being asked too often, and
/// is left alone (asked for nothing out of sight) until [until].
final class LeftAlone extends Fetched {
  const new(this.until);

  final DateTime until;
}

/// Reads a chapter's page on its site out of the reader's sight: on the
/// reader's own phone, signed in as they are there. The server never asks
/// a site for anything.
abstract interface class ChapterFetcher {
  /// The chapter at [address]. Null: the site did not answer in time.
  /// (A site that is left alone is not asked: that is the answer.)
  Future<Fetched?> fetch(Uri address);
}

/// A [ChapterFetcher] over windows that are never shown, one for each
/// site, made when it is first asked for.
class HiddenChapterFetcher implements ChapterFetcher {
  new(
    this._window, {
    this._pacer,
    this.within = const Duration(seconds: 40),
    this.settle = const Duration(seconds: 3),
    this.rest = const Duration(seconds: 3),
  });

  final SiteView Function() _window;

  /// What keeps the pages asked of one site out of sight apart, whoever
  /// asks for them. Null: nothing does.
  final SitePacer? _pacer;

  /// How long after the last page asked of a site out of sight a chapter
  /// is asked for, at the soonest.
  final Duration rest;

  /// How long a page has to show its chapter.
  final Duration within;

  /// How long a page that is not a chapter is given to go on to another
  /// by itself (a site checking that a person is asking) before it is
  /// taken as the answer.
  final Duration settle;

  final _windows = <String, HiddenWindow>{};

  @override
  Future<Fetched?> fetch(Uri address) async {
    if (!isStorySite(address)) return null;
    final site = siteOf(address);
    if (_pacer case final pacer? when !await pacer.turn(site, rest)) {
      // (No turn: its site said it is asked too often, and is left alone.)
      return LeftAlone(pacer.leftAloneUntil(site) ?? DateTime.now());
    }
    // (A window the device ended is made again.)
    final window = switch (_windows[site]) {
      final kept? when !kept.died => kept,
      _ => _windows[site] = HiddenWindow(_window()),
    };
    final until = DateTime.now().add(within);
    Duration left() => until.difference(DateTime.now());

    /// The chapter on the page showing, which [seen] says it is.
    Future<FetchedChapter?> chapterOn(SitePage? seen) async {
      if (seen is! StoryPage) return null;
      final kept = await window.ask((view) => view.chapterToKeep(), left());
      if (kept == null) return null;
      return FetchedChapter(
        answer: kept.answer,
        chapter: kept.chapter,
        page: seen,
      );
    }

    var started = window.starts;
    var finished = window.finishes;
    final before = await window.ask((view) => view.address(), left());
    if (window.died) return null;
    await window.ask((view) => view.open(address), left());
    if (window.died) return null;
    // Its page loads, unless only the "#" changed (a forum's next chapter
    // on the same page): then nothing loads, and it is there already.
    if (before != null &&
        before != address &&
        before.removeFragment() == address.removeFragment()) {
      final there = await chapterOn(
        await window.ask<SitePage?>((view) => view.look(), left()),
      );
      if (there != null) return there;
      // What is there is not the chapter (a page the site had refused, or
      // one that asked something first), and the site was asked nothing
      // for it. It is asked now: opened at the address it is at, a page
      // loads again.
      started = window.starts;
      finished = window.finishes;
      await window.ask((view) => view.open(address), left());
      if (window.died) return null;
    }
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
      if (window.died) return null;
      // The site would not give the page, saying it is asked too often:
      // it is left alone a while, by whoever asks it out of sight.
      if (seen is TooOften) {
        return LeftAlone(
          _pacer?.tooOften(site, wait: seen.wait) ??
              DateTime.now().add(SitePacer.leftAloneFor),
        );
      }
      final chapter = await chapterOn(seen);
      if (chapter != null) return chapter;
      // Not a chapter (yet): given a moment to go on to another page, or
      // to finish drawing this one.
      final wait = left() < settle ? left() : settle;
      if (!await window.until(() => window.starts > moved, wait)) {
        if (seen is StoryPage) continue;
        break;
      }
      if (!await window.until(() => window.finishes > loaded, left())) {
        return null;
      }
    }
    return seen == null || window.died ? null : NoChapter(seen);
  }
}
