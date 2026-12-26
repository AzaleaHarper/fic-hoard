import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/updates/check_device.dart';
import 'package:fic_hoard/application/updates/fic_reader.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/updates/check_memory.dart';
import 'package:fic_hoard/domain/updates/check_plan.dart';
import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:fic_hoard/domain/updates/fic_news.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// How a check ended.
enum CheckEnd {
  /// It read what was due, and told what was new.
  done,

  /// It told what was new, and there was more due than it had time for.
  more,

  /// It was cut off: no connection, no answer from the server, or the
  /// phone wanted the time back. Nothing has been told: what it found is
  /// with the server, and the next check tells it.
  cut,

  /// The sign-in is no longer good.
  signedOut,
}

/// One check of the reader's fics for new chapters. Each fic that is due
/// has its page read on its site, and the server told what the page says;
/// then the reader is told, once, what is new to them in their hoard,
/// whoever found it.
///
/// What is new is worked out from the server's hoard and from what this
/// phone has told ([Told]), not from what this check read: so a check cut
/// off anywhere loses no news, and says none twice.
class FicCheck {
  new({
    required this._fics,
    required this._catalogue,
    required this._store,
    required this._device,
    required this._reader,
    required this._online,
    required this._words,
    this._now = DateTime.now,
    Duration Function()? elapsed,
    this.within = const Duration(minutes: 8),
  }) : _elapsed = elapsed ?? _watch();

  static Duration Function() _watch() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  final HoardRepository _fics;
  final CatalogueRepository _catalogue;
  final AppStore _store;
  final CheckDevice _device;
  final FicReader _reader;
  final Future<bool> Function() _online;

  /// The words of the notification.
  final ({String title, List<String> lines}) Function(List<FicNews> news)
  _words;
  final DateTime Function() _now;

  /// How long it has been going on: not by the clock, which can be set.
  final Duration Function() _elapsed;

  /// How long it may go on asking for pages. (The phone gives a check ten
  /// minutes.)
  final Duration within;

  /// How long a site that says it is asked too often is not asked by a
  /// check again, unless it says to wait longer: the rest of today's.
  static const siteAlone = Duration(hours: 12);

  /// How many pages in a row a site may leave unanswered before this check
  /// asks it for no more.
  static const _unanswered = 2;

  var _cut = false;

  /// Has it end where it is: nothing more is asked of anybody, and nothing
  /// told.
  void cut() => _cut = true;

  Future<CheckEnd> run() async {
    try {
      return await _run();
    } on ApiError catch (e) {
      return e.signedOut ? CheckEnd.signedOut : CheckEnd.cut;
    } on Unreachable {
      return CheckEnd.cut;
    }
  }

  Future<CheckEnd> _run() async {
    final before = await _fics.library();
    if (_cut) return CheckEnd.cut;
    final kept = await _device.told();
    if (Told.fromJson(kept) == null) {
      // The first check there is. What was new before it is on Home, and
      // no news of this check's. (Kept at once: cut off, the next one
      // tells what this one finds.)
      await _device.remember(Told.of(before).toJson(), after: kept);
    }
    final memory = CheckMemory.fromJson(await _store.read(StoreKey.checkMemory))
      ..keepOnly({for (final e in before.where(isWatched)) e.key});
    Future<void> keep() => _store.write(StoreKey.checkMemory, memory.toJson());

    var read = 0;
    var more = false;
    final silent = <String, int>{};
    final due = dueNow(before, asked: memory.askedAt, now: _now());
    // (Where no page can be read on this phone, none is asked for: they are
    // still due when it can.)
    final oldWebView = due.isEmpty ? null : await _reader.tooOld();
    for (final e in oldWebView == null ? due : const <Entry>[]) {
      if (_cut) return CheckEnd.cut;
      final site = e.work.site;
      if (memory.leftAlone(site, _now()) ||
          (silent[site] ?? 0) >= _unanswered) {
        continue;
      }
      if (_elapsed() >= within) {
        more = true;
        break;
      }
      final (at, was) = (memory.askedAt(e.key), memory.was(e.key));
      // Kept before it is asked for: a page that brought the app down each
      // time would otherwise be the first asked for each time.
      memory.ask(e.key, _now());
      await keep();
      final page = await _reader.read(e.work.id, still: () => !_cut);
      Future<CheckEnd> lost() async {
        memory.unask(e.key, at, was);
        await keep();
        return CheckEnd.cut;
      }

      if (_cut) return await lost();
      switch (page) {
        case StoryPage(:final meta):
          try {
            await _catalogue.observe([meta]);
          } on Unreachable {
            return await lost();
          } on ApiError catch (refused) {
            if (refused.signedOut || refused.status == 429) {
              await lost();
              rethrow;
            }
            // (The server will not have what this page says: no reason to
            // leave the others.)
            break;
          }
          read++;
          silent.remove(site);
          memory.ask(e.key, _now(), Asked.read);
        case TooOften(:final wait):
          memory
            ..unask(e.key, at, was)
            ..leaveAlone(
              site,
              _now(),
              wait != null && wait > siteAlone ? wait : siteAlone,
            );
        case OtherPage(gone: false):
          silent.remove(site);
          memory.ask(e.key, _now(), Asked.asks);
        case null when !await _online():
          return await lost();
        case null:
          silent[site] = (silent[site] ?? 0) + 1;
        case OtherPage() || ListingPage() || FandomsPage():
          silent.remove(site);
      }
      await keep();
    }

    final after = await _fics.library();
    if (_cut) return CheckEnd.cut;
    // (Asked again: the open app may have shown some of it on Home since. And
    // where nothing is kept any more, checking has been turned off.)
    final last = await _device.told();
    final told = Told.fromJson(last);
    if (told == null) return CheckEnd.done;
    final news = told.untold([...after]..sort(byRecent));
    final all = Told.of(after).toJson();
    if (news.isEmpty) {
      await _device.remember(all, after: last);
    } else {
      final said = _words(news);
      await _device.tell(
        title: said.title,
        lines: said.lines,
        fics: [for (final fic in news) fic.key],
        told: all,
      );
    }
    await _store.write(
      StoreKey.lastCheck,
      CheckRecord(
        at: _now(),
        read: read,
        news: news.length,
        asks: _asks(after, memory),
        unread: _with(after, memory, Asked.nothing).length,
        nothingDue: due.isEmpty,
        oldWebView: oldWebView == null
            ? null
            : (package: oldWebView.package, version: oldWebView.version),
      ).toJson(),
    );
    return more ? CheckEnd.more : CheckEnd.done;
  }

  static Iterable<Entry> _with(
    List<Entry> entries,
    CheckMemory memory,
    Asked was,
  ) => entries.where((e) => isWatched(e) && memory.was(e.key) == was);

  static Map<String, SiteAsks> _asks(List<Entry> entries, CheckMemory memory) {
    final asks = <String, SiteAsks>{};
    for (final e in _with(entries, memory, Asked.asks)) {
      asks[e.work.site] = (
        fics: (asks[e.work.site]?.fics ?? 0) + 1,
        url: asks[e.work.site]?.url ?? '${ficAddress(e.work.id)}',
      );
    }
    return asks;
  }
}
