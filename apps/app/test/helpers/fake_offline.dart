import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/offline/chapter_fetcher.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/infrastructure/offline/offline_site_view.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';

import 'fake_hoard.dart';
import 'fake_site.dart';
import 'fics.dart';

/// Downloaded fics, kept in memory as the phone keeps them in files.
class MemoryCopies implements CopyStore {
  final kept = <WorkId, KeptCopy>{};
  final text = <String, String>{};

  @override
  Future<List<KeptCopy>> copies() async => kept.values.toList();

  @override
  Future<void> keep(KeptCopy copy) async => kept[copy.fic] = copy;

  @override
  Future<void> keepChapter(WorkId fic, int here, String answer) async =>
      text['${fic.site}:${fic.siteWorkId}:$here'] = answer;

  @override
  Future<String?> chapter(WorkId fic, int here) async =>
      text['${fic.site}:${fic.siteWorkId}:$here'];

  @override
  Future<void> forget(WorkId fic) async {
    kept.remove(fic);
    text.removeWhere(
      (key, _) => key.startsWith('${fic.site}:${fic.siteWorkId}:'),
    );
  }

  @override
  Future<void> forgetAll() async {
    kept.clear();
    text.clear();
  }
}

/// A phone that keeps fics for reading offline: its downloads read the
/// pages [post] puts on the site, out of sight; whether it is on a
/// connection, or on Wi-Fi, is what the test says.
class FakeKeeping {
  final copies = MemoryCopies();
  final _pages = <Uri, String>{};

  /// The addresses read out of sight, in order.
  final asked = <Uri>[];

  /// The chapter a download gets no further than: its page is asked for,
  /// and never comes. Null: every page comes.
  int? stallAt;

  /// True: the site says it is being asked too often. No page is asked
  /// of it: it is left alone, until [aloneOver].
  bool tooOften = false;

  // (Made when it is first waited on, inside the test: one made with this
  // keeping, before the test's own clock runs, would be heard of too late
  // by what waits on it there.)
  Completer<void>? _alone;

  /// The time the site was to be left alone has passed.
  void aloneOver() {
    final over = _alone;
    _alone = null;
    over?.complete();
  }

  DateTime _now() => hoard?.now ?? DateTime.utc(2026, 6, 15, 12);

  bool online = true;

  /// (For a picture made in steps: the server, the phone's store and the
  /// phone this keeping is in.)
  FakeHoard? hoard;
  MemoryStore? store;
  FakePhone? phone;
  bool wifi = true;

  /// True once [fic]'s download has ended, kept or not, and nothing is
  /// left waiting for it.
  bool ended(WorkId fic) =>
      downloads.running(fic) == null &&
      !downloads.waiting(fic) &&
      (downloads.copyOf(fic) != null || downloads.trouble(fic) != null);

  /// The files saved: name, kind, and what is in them.
  final saved = <({String name, String type, List<int> bytes})>[];

  late final Downloads downloads = Downloads(
    copies,
    _Fetcher(this),
    gap: Duration.zero,
    // (A pause between pages is over at once; a wait for a site left
    // alone goes on until the test says it is over.)
    pause: (gap) => gap < const Duration(minutes: 1)
        ? Future.value()
        : (_alone ??= Completer<void>()).future,
    // (The server's clock, or the one it starts at: never the day the test
    // runs, which a picture of "Downloaded: …, 15 June" would show.)
    now: _now,
  );

  late final OfflineDevice device = OfflineDevice(
    downloads: downloads,
    store: copies,
    online: () async => online,
    onWifi: () async => wifi,
    openCopy: (copy, {start = 1}) =>
        OfflineSiteView(copies, copy, start: start),
    readKept: (copy, here) => readKept(copies, copy, here),
    saveBytes: ({required name, required bytes, required type}) async {
      saved.add((name: name, type: type, bytes: bytes));
      return true;
    },
  );

  /// Puts [fic]'s first [count] chapters on Archive of Our Own: chapter 1
  /// at the fic's own address, each leading on to the next.
  void post(Map<String, dynamic> fic, int count) {
    Uri at(int n) => n == 1 ? ficAddress(idOf(fic)) : ao3Chapter(fic, n);
    for (var n = 1; n <= count; n++) {
      _pages[at(n)] = jsonEncode({
        'site': 'ao3',
        'title': fic['title'],
        'authors': [
          for (final author in fic['authors'] as List) (author as Map)['name'],
        ],
        'here': n,
        'of': count,
        'parts': [
          {
            'title': 'Chapter $n',
            'html': [
              '<p>The kept text of chapter $n.</p>',
              for (var p = 2; p <= 12; p++) _paragraph(p),
            ].join(),
          },
        ],
        'prev': n > 1 ? '${at(n - 1)}' : null,
        'next': n < count ? '${at(n + 1)}' : null,
      });
    }
    _fics[idOf(fic)] = {...fic, 'chaptersPosted': count};
  }

  final _fics = <WorkId, Map<String, dynamic>>{};
}

class _Fetcher implements ChapterFetcher {
  new(this._phone);

  final FakeKeeping _phone;

  @override
  Future<Fetched?> fetch(Uri address) async {
    if (_phone.tooOften) {
      return LeftAlone(_phone._now().add(const Duration(minutes: 5)));
    }
    _phone.asked.add(address);
    final answer = _phone._pages[address];
    final fic = ficAt(address);
    final meta = fic == null ? null : _phone._fics[fic];
    if (answer == null || meta == null) return null;
    final chapter = chapterFrom(answer, address: address)!;
    final stall = _phone.stallAt;
    if (stall != null && chapter.here >= stall) {
      await Completer<void>().future;
    }
    return FetchedChapter(
      answer: answer,
      chapter: chapter,
      page: storyPage(meta, here: chapter.here),
    );
  }
}

String _paragraph(int p) =>
    '<p>Paragraph $p. The rain kept on over the harbour, and the ledger '
    'stayed open where it had been left.</p>';
