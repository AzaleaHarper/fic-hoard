import 'dart:async';
import 'dart:collection';

import 'package:fic_hoard/application/offline/chapter_fetcher.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter/foundation.dart';

/// Where downloaded fics are kept: on the reader's phone, and nowhere
/// else.
abstract interface class CopyStore {
  /// Every fic downloaded.
  Future<List<KeptCopy>> copies();

  /// Keeps what is known of [copy] (its chapters' text is kept with
  /// [keepChapter]).
  Future<void> keep(KeptCopy copy);

  /// Keeps chapter [here] of [fic], as its page told it.
  Future<void> keepChapter(WorkId fic, int here, String answer);

  /// Chapter [here] of [fic], as kept. Null: it is not.
  Future<String?> chapter(WorkId fic, int here);

  /// Forgets [fic]: what is known of it, and every chapter.
  Future<void> forget(WorkId fic);

  /// Forgets every fic kept, and anything half kept: all of it.
  Future<void> forgetAll();
}

/// Why a download stopped before the end.
enum DownloadTrouble {
  /// The site asked something first: to sign in, or whether the reader is
  /// old enough. Opening the fic once in the reader answers it.
  siteAsks,

  /// The site did not answer (no connection, or too slow).
  noAnswer,

  /// The site showed something else than the chapter that comes next.
  notTheChapter,

  /// The phone could not keep it (it is full).
  notKept,
}

/// A download going on: how many chapters are kept, of how many.
typedef DownloadRun = ({int got, int? of});

/// A look for new chapters of a fic already downloaded, that went to its
/// end: when, and how many chapters it added to the copy.
typedef DownloadCheck = ({DateTime at, int added});

/// The fics downloaded to the phone, and the downloading of them: one at
/// a time, a chapter at a time, with a pause between pages so that a
/// site is never asked for much at once.
class Downloads extends ChangeNotifier {
  new(
    this._store,
    this._fetcher, {
    this.gap = const Duration(seconds: 3),
    DateTime Function()? now,
    Future<void> Function(Duration)? pause,
  }) : _now = now ?? DateTime.now,
       _pause = pause ?? Future<void>.delayed;

  final CopyStore _store;
  final ChapterFetcher _fetcher;

  /// The pause between one page and the next.
  final Duration gap;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _pause;

  final _copies = <WorkId, KeptCopy>{};
  final _queue = Queue<WorkId>();
  final _troubles = <WorkId, DownloadTrouble>{};
  final _checks = <WorkId, DownloadCheck>{};
  final _stopping = <WorkId>{};
  WorkId? _current;
  DownloadRun? _run;
  bool _loaded = false;
  bool _working = false;
  bool _disposed = false;

  /// Every fic downloaded, the most recently kept first.
  List<KeptCopy> get copies =>
      _copies.values.toList()..sort((a, b) => b.keptAt.compareTo(a.keptAt));

  /// [fic], where it is downloaded.
  KeptCopy? copyOf(WorkId fic) => _copies[fic];

  /// [fic]'s download, while it is going on.
  DownloadRun? running(WorkId fic) => _current == fic ? _run : null;

  /// True while [fic] waits for the downloads before it.
  bool waiting(WorkId fic) => _queue.contains(fic);

  /// Why [fic]'s last download stopped before the end. Null: it did not.
  DownloadTrouble? trouble(WorkId fic) => _troubles[fic];

  /// What the last look for new chapters of [fic] found, since the app was
  /// opened. Null: there was none (or it did not get to its end).
  DownloadCheck? checked(WorkId fic) => _checks[fic];

  /// Reads what is kept on the phone. Once.
  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    for (final copy in await _store.copies()) {
      _copies[copy.fic] = copy;
    }
    _changed();
  }

  /// Downloads [fic], or the chapters of it not kept yet (and its last
  /// kept chapter again: it says what comes after it).
  void download(WorkId fic) {
    if (_current == fic || _queue.contains(fic)) return;
    _troubles.remove(fic);
    _queue.add(fic);
    _changed();
    unawaited(_work());
  }

  /// Keeps every fic of [entries] downloaded, new chapters too: those not
  /// kept yet, and those with more chapters posted than are kept.
  void keepUpToDate(Iterable<Entry> entries) {
    for (final entry in entries) {
      final fic = entry.work.id;
      // (One that stopped is left until the reader asks again.)
      if (_troubles.containsKey(fic)) continue;
      final kept = _copies[fic]?.count ?? 0;
      final posted = entry.work.chaptersPosted;
      if (kept == 0 || (posted != null && posted > kept)) download(fic);
    }
  }

  /// Stops [fic]'s download, or takes it out of those waiting. What is
  /// kept so far stays.
  void stop(WorkId fic) {
    if (_queue.remove(fic)) _changed();
    if (_current == fic) _stopping.add(fic);
  }

  /// Takes [fic] off the phone.
  Future<void> forget(WorkId fic) async {
    stop(fic);
    _troubles.remove(fic);
    _checks.remove(fic);
    _copies.remove(fic);
    _changed();
    await _store.forget(fic);
  }

  /// Takes every fic off the phone, kept or half kept, known to this
  /// queue or not (at a cold start it may not have read the phone yet):
  /// the reader whose they were signed out. The download going on is
  /// stopped and waited for first, so that nothing it writes comes back
  /// after.
  Future<void> forgetAll() async {
    _queue.clear();
    final current = _current;
    if (current != null) _stopping.add(current);
    await _idle?.future;
    _copies.clear();
    _troubles.clear();
    _checks.clear();
    _stopping.clear();
    _loaded = true;
    _changed();
    await _store.forgetAll();
  }

  /// Completes when the download going on has stopped.
  Completer<void>? _idle;

  Future<void> _work() async {
    if (_working) return;
    _working = true;
    final idle = _idle = Completer<void>();
    try {
      var first = true;
      while (_queue.isNotEmpty && !_disposed) {
        // The pause between pages is kept between one fic and the next
        // too: a shelf of fics is not a run of pages asked for at once.
        if (!first) {
          await _pause(gap);
          if (_queue.isEmpty || _disposed) break;
        }
        first = false;
        final fic = _queue.removeFirst();
        final before = _copies[fic]?.count ?? 0;
        _current = fic;
        _run = (got: before, of: null);
        _checks.remove(fic);
        _changed();
        final trouble = await _download(fic);
        final stopped = _stopping.remove(fic);
        if (trouble != null) {
          _troubles[fic] = trouble;
        } else if (!stopped && before > 0 && _copies.containsKey(fic)) {
          // A copy looked at again, to its end: what that found is kept
          // to be said, for it may have found nothing.
          _checks[fic] = (at: _now(), added: _copies[fic]!.count - before);
        }
        _current = null;
        _run = null;
        _changed();
      }
    } finally {
      _working = false;
      _idle = null;
      idle.complete();
    }
  }

  Future<DownloadTrouble?> _download(WorkId fic) async {
    var copy = _copies[fic];
    // From the first chapter; or from the last kept, which says what
    // comes after it.
    Uri? address = copy == null || copy.count == 0
        ? ficAddress(fic)
        : copy.chapters.last.address;
    var expect = copy == null || copy.count == 0 ? 1 : copy.count;
    var first = true;
    while (address != null) {
      if (_disposed || _stopping.contains(fic)) return null;
      if (!first) await _pause(gap);
      first = false;
      if (_disposed || _stopping.contains(fic)) return null;
      final fetched = await _fetcher.fetch(address);
      // (Stopped, or taken off the phone, while the page was read.)
      if (_disposed || _stopping.contains(fic)) return null;
      switch (fetched) {
        case null:
          return DownloadTrouble.noAnswer;
        case NoChapter(:final page):
          return page is OtherPage && page.ofFic
              ? DownloadTrouble.siteAsks
              : DownloadTrouble.notTheChapter;
        case FetchedChapter(:final chapter, :final page, :final answer):
          // Only this fic, a chapter at a time, in order.
          if (page.fic != fic ||
              ficAt(address) != fic ||
              chapter.whole ||
              chapter.here != expect) {
            return DownloadTrouble.notTheChapter;
          }
          final now = _now();
          final title = chapter.parts.isEmpty
              ? null
              : chapter.parts.first.title;
          final kept = KeptChapter(
            here: chapter.here,
            address: address,
            title: title,
          );
          final made =
              (copy ??
                      KeptCopy(
                        fic: fic,
                        title: chapter.title,
                        authors: chapter.authors,
                        chapters: const [],
                        keptAt: now,
                      ))
                  .keeping(kept, at: now);
          final next = KeptCopy(
            fic: fic,
            title: chapter.title,
            authors: chapter.authors,
            chapters: made.chapters,
            keptAt: now,
            meta: page.meta,
            planned: chapter.of,
          );
          try {
            await _store.keepChapter(fic, chapter.here, answer);
            await _store.keep(next);
          } on Object {
            return DownloadTrouble.notKept;
          }
          copy = next;
          _copies[fic] = next;
          _run = (got: chapter.here, of: page.posted ?? chapter.of);
          _changed();
          address = chapter.next;
          expect = chapter.here + 1;
      }
    }
    return null;
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
