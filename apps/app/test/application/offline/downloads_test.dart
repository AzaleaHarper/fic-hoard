import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/offline/chapter_fetcher.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/shelf_keeper.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fics.dart';

/// A site's chapters, read out of sight: each address the test puts.
class _Site implements ChapterFetcher {
  final pages = <Uri, Fetched?>{};
  final asked = <Uri>[];

  @override
  Future<Fetched?> fetch(Uri address) async {
    asked.add(address);
    return pages[address];
  }
}

/// The phone's keeping, in memory.
class _Kept implements CopyStore {
  final kept = <WorkId, KeptCopy>{};
  final text = <String, String>{};
  bool full = false;

  /// While set, a chapter being kept waits for it: a write under way.
  Completer<void>? writing;

  @override
  Future<List<KeptCopy>> copies() async => kept.values.toList();

  @override
  Future<void> keep(KeptCopy copy) async => kept[copy.fic] = copy;

  @override
  Future<void> keepChapter(WorkId fic, int here, String answer) async {
    if (full) throw Exception('no room');
    await writing?.future;
    text['${fic.site}:${fic.siteWorkId}:$here'] = answer;
  }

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

void main() {
  final longWay = fic(id: '4040', chapters: 3, planned: 3);
  final id = idOf(longWay);
  Uri first() => Uri.parse('https://archiveofourown.org/works/4040');
  Uri at(int n) =>
      Uri.parse('https://archiveofourown.org/works/4040/chapters/${n * 10}');

  late _Site site;
  late _Kept kept;
  late List<Duration> paused;
  late DateTime now;
  late Downloads downloads;

  /// Chapter [n] of the fic, read from [address], leading on to [next].
  FetchedChapter chapter(
    int n, {
    Uri? next,
    WorkId? of,
    Map<String, dynamic>? said,
  }) => FetchedChapter(
    answer: 'chapter $n as told',
    chapter: Chapter(
      site: 'ao3',
      title: 'The Long Way Round',
      authors: const ['quillfeather'],
      here: n,
      of: 3,
      parts: [ChapterPart(title: 'Chapter $n', text: const [])],
      next: next,
    ),
    page: StoryPage(
      fic: of ?? id,
      meta: said ?? longWay,
      here: n,
      whole: false,
      atEnd: false,
      through: 0,
    ),
  );

  void postAll(int count) {
    site.pages[first()] = chapter(1, next: count > 1 ? at(2) : null);
    for (var n = 2; n <= count; n++) {
      site.pages[at(n)] = chapter(n, next: n < count ? at(n + 1) : null);
    }
  }

  Future<void> settled() async {
    for (var i = 0; i < 50; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  const minutes = Duration(minutes: 1);
  const hours = Duration(hours: 1);

  /// The fic on the Reading shelf, with [posted] chapters said to be
  /// posted.
  Entry reading({int posted = 3}) => Entry(
    work: Work.fromJson({
      ...longWay,
      'chaptersPosted': posted,
      'url': 'https://archiveofourown.org/works/4040',
      'readUrl': 'https://archiveofourown.org/works/4040',
    }),
    status: Shelf.reading,
    lastChapter: 0,
    unreadChapters: 0,
    newChapters: 0,
    newlyComplete: false,
    addedAt: '2026-01-01',
  );

  /// The pages the site is asked for when the shelf is kept up to date
  /// [later] than the last time.
  Future<List<Uri>> lookAfter(Duration later, {int posted = 3}) async {
    now = now.add(later);
    site.asked.clear();
    downloads.keepUpToDate([reading(posted: posted)]);
    await settled();
    return [...site.asked];
  }

  setUp(() {
    site = _Site();
    kept = _Kept();
    paused = [];
    now = DateTime.utc(2026, 12, 3, 12);
    downloads = Downloads(
      kept,
      site,
      now: () => now,
      pause: (gap) async => paused.add(gap),
    );
  });

  test('a fic is downloaded a chapter at a time, from the first, following '
      'each page on to the next, with a pause between pages', () async {
    postAll(3);
    downloads.download(id);
    await settled();

    expect(site.asked, [first(), at(2), at(3)]);
    expect(paused, hasLength(2), reason: 'none before the first page');
    final copy = downloads.copyOf(id)!;
    expect(copy.count, 3);
    expect(copy.title, 'The Long Way Round');
    expect(copy.chapters.map((c) => c.address), [first(), at(2), at(3)]);
    expect(copy.chapter(2)!.title, 'Chapter 2');
    expect(await kept.chapter(id, 3), 'chapter 3 as told');
    expect(kept.kept[id]!.count, 3, reason: 'kept on the phone as it goes');
    expect(downloads.running(id), isNull);
    expect(downloads.trouble(id), isNull);
  });

  test('what the fic’s page said of the fic is kept with its copy, and read '
      'back with it: the language it is written in among it, which the book '
      'made of the copy says', () async {
    site.pages[first()] = chapter(1, said: {...longWay, 'language': 'Русский'});
    downloads.download(id);
    await settled();

    final copy = downloads.copyOf(id)!;
    expect(Details(copy.meta).language, 'Русский');
    final again = KeptCopy.fromJson(jsonDecode(jsonEncode(copy.toJson())))!;
    expect(Details(again.meta).language, 'Русский');
  });

  test('brought up to date: its last kept chapter is read again (it says '
      'what comes after it), then only the new ones', () async {
    postAll(2);
    downloads.download(id);
    await settled();
    expect(downloads.copyOf(id)!.count, 2);

    postAll(3);
    site.asked.clear();
    downloads.download(id);
    await settled();

    expect(site.asked, [at(2), at(3)]);
    expect(downloads.copyOf(id)!.count, 3);
  });

  test('a look for new chapters that goes to its end is remembered, with '
      'how many it added: none is something to say', () async {
    postAll(2);
    downloads.download(id);
    await settled();
    expect(downloads.checked(id), isNull, reason: 'a first download is not');

    downloads.download(id);
    await settled();
    expect(downloads.checked(id), (
      at: DateTime.utc(2026, 12, 3, 12),
      added: 0,
    ));

    postAll(3);
    downloads.download(id);
    expect(downloads.checked(id), isNull, reason: 'looking again');
    await settled();
    expect(downloads.checked(id)!.added, 1);

    // One that stopped before its end found nothing out.
    site.pages[at(3)] = null;
    downloads.download(id);
    await settled();
    expect(downloads.trouble(id), DownloadTrouble.noAnswer);
    expect(downloads.checked(id), isNull);

    postAll(3);
    downloads.download(id);
    await settled();
    expect(downloads.checked(id)!.added, 0);
    await downloads.forget(id);
    expect(downloads.checked(id), isNull);
  });

  test('one fic after another: the pause between pages is kept between '
      'fics too, and taking the rest out of line ends it', () async {
    const other = WorkId(site: 'ao3', siteWorkId: '5050');
    const third = WorkId(site: 'ao3', siteWorkId: '6060');
    Uri start(WorkId fic) =>
        Uri.parse('https://archiveofourown.org/works/${fic.siteWorkId}');
    postAll(1);
    site.pages[start(other)] = chapter(1, of: other);
    site.pages[start(third)] = chapter(1, of: third);

    downloads
      ..download(id)
      ..download(other);
    await settled();

    expect(site.asked, [first(), start(other)]);
    expect(
      paused,
      hasLength(1),
      reason:
          'one page each: the pause is the '
          'one between the two fics',
    );

    // Stopped while it waits its turn, in the pause: not asked for.
    site.asked.clear();
    paused.clear();
    final waiting = Completer<void>();
    final slow = Downloads(
      kept,
      site,
      pause: (gap) {
        paused.add(gap);
        return waiting.future;
      },
    );
    await slow.load();
    slow
      ..download(id)
      ..download(third);
    await settled();
    expect(site.asked, [first()]);
    expect(slow.waiting(third), isTrue);
    slow.stop(third);
    waiting.complete();
    await settled();
    expect(site.asked, [first()]);
    expect(slow.copyOf(third), isNull);
  });

  test('a site that asks something first stops it, and says why; what '
      'was kept stays', () async {
    postAll(3);
    site.pages[at(2)] = const NoChapter(OtherPage(ofFic: true));
    downloads.download(id);
    await settled();

    expect(downloads.trouble(id), DownloadTrouble.siteAsks);
    expect(downloads.copyOf(id)!.count, 1);
  });

  test('a page of another fic, or not the chapter that comes next, is '
      'never kept', () async {
    postAll(3);
    site.pages[at(2)] = chapter(3);
    downloads.download(id);
    await settled();
    expect(downloads.trouble(id), DownloadTrouble.notTheChapter);
    expect(downloads.copyOf(id)!.count, 1);

    final other = setUpOther();
    site.pages[first()] = chapter(1, of: other);
    await downloads.forget(id);
    downloads.download(id);
    await settled();
    expect(downloads.copyOf(id), isNull);
    expect(downloads.trouble(id), DownloadTrouble.notTheChapter);
  });

  test('no answer, and no room on the phone, each say so', () async {
    downloads.download(id);
    await settled();
    expect(downloads.trouble(id), DownloadTrouble.noAnswer);

    postAll(1);
    kept.full = true;
    downloads.download(id);
    await settled();
    expect(downloads.trouble(id), DownloadTrouble.notKept);
  });

  test('taken off the phone: every chapter goes', () async {
    postAll(2);
    downloads.download(id);
    await settled();
    await downloads.forget(id);

    expect(downloads.copyOf(id), isNull);
    expect(kept.kept, isEmpty);
    expect(kept.text, isEmpty);
  });

  test('the reader signed out: every fic goes, and the one being written '
      'is waited for, so nothing it writes comes back after', () async {
    postAll(1);
    kept.writing = Completer<void>();
    downloads.download(id);
    await settled();
    expect(downloads.running(id), isNotNull, reason: 'a write is under way');

    final wiping = downloads.forgetAll();
    await settled();
    kept.writing!.complete();
    await wiping;

    expect(downloads.copies, isEmpty);
    expect(kept.kept, isEmpty);
    expect(kept.text, isEmpty);
  });

  test('the reader signed out before the phone was read (a cold start): '
      'what is kept goes all the same', () async {
    postAll(2);
    downloads.download(id);
    await settled();
    expect(kept.kept, isNotEmpty);

    // Started anew: nothing read from the phone yet.
    final cold = Downloads(kept, site);
    await cold.forgetAll();

    expect(kept.kept, isEmpty);
    expect(kept.text, isEmpty);
  });

  test('kept up to date: what is not kept yet, and what has more chapters '
      'posted than are kept; one at a time', () async {
    postAll(3);
    Entry reading(Map<String, dynamic> work) => Entry(
      work: Work.fromJson({
        ...work,
        'url': 'https://archiveofourown.org/works/4040',
        'readUrl': 'https://archiveofourown.org/works/4040',
      }),
      status: Shelf.reading,
      lastChapter: 0,
      unreadChapters: 0,
      newChapters: 0,
      newlyComplete: false,
      addedAt: '2026-01-01',
    );
    downloads.keepUpToDate([reading(longWay)]);
    expect(downloads.waiting(id) || downloads.running(id) != null, isTrue);
    await settled();
    expect(downloads.copyOf(id)!.count, 3);

    site.asked.clear();
    downloads.keepUpToDate([reading(longWay)]);
    // (Decided there and then, as above: nothing is put in line.)
    expect(
      downloads.waiting(id) || downloads.running(id) != null,
      isFalse,
      reason: 'all three kept: nothing to do',
    );
    await settled();
    expect(site.asked, isEmpty, reason: 'all three kept: nothing to do');
  });

  test('kept up to date, a fic its site shows fewer chapters of than the '
      'server says are posted: the site is asked once for them, then after '
      'an hour, after six more, and once a day, not at every look; at once '
      'when the server says another number, or the reader asks', () async {
    // (The server says 3 are posted; the site shows 2.)
    postAll(2);
    expect(await lookAfter(Duration.zero), [first(), at(2)]);
    expect(downloads.copyOf(id)!.count, 2);

    expect(await lookAfter(minutes * 15), isEmpty);
    expect(await lookAfter(minutes * 44), isEmpty);
    // An hour after it was asked: once more (a site's page can be a few
    // minutes behind the site).
    expect(await lookAfter(minutes), [at(2)]);
    expect(await lookAfter(hours * 5), isEmpty);
    expect(await lookAfter(hours), [at(2)]);
    expect(await lookAfter(hours * 23), isEmpty);
    expect(await lookAfter(hours), [at(2)]);
    expect(await lookAfter(hours * 23), isEmpty);
    expect(await lookAfter(hours), [at(2)]);

    // The server says another number: asked at once, and that number is
    // waited for from the start.
    expect(await lookAfter(minutes, posted: 4), [at(2)]);
    expect(await lookAfter(minutes * 59, posted: 4), isEmpty);
    expect(await lookAfter(minutes, posted: 4), [at(2)]);

    // The reader asks: at once, and what the shelf waits for starts again.
    now = now.add(minutes);
    site.asked.clear();
    downloads.download(id);
    await settled();
    expect(site.asked, [at(2)]);
    expect(await lookAfter(minutes, posted: 4), [at(2)]);
    expect(await lookAfter(minutes * 59, posted: 4), isEmpty);

    // The chapter is there at last: kept, and nothing is waited for.
    postAll(4);
    expect(await lookAfter(minutes, posted: 4), [at(2), at(3), at(4)]);
    expect(downloads.copyOf(id)!.count, 4);
    expect(await lookAfter(hours * 30, posted: 4), isEmpty);
  });

  test('taken off the phone, or the reader signed out: what the shelf '
      'waited for goes with it', () async {
    // (The server says 3 are posted; the site shows 2.)
    postAll(2);
    expect(await lookAfter(Duration.zero), [first(), at(2)]);
    expect(await lookAfter(hours), [at(2)]);

    // Not on the phone: downloaded at the next look, whatever was waited
    // for, and the waiting starts from its beginning.
    await downloads.forget(id);
    expect(await lookAfter(minutes), [first(), at(2)]);
    expect(await lookAfter(minutes * 59), isEmpty);
    expect(await lookAfter(minutes), [at(2)]);

    await downloads.forgetAll();
    expect(await lookAfter(minutes), [first(), at(2)]);
    expect(await lookAfter(minutes * 59), isEmpty);
    expect(await lookAfter(minutes), [at(2)]);
  });

  test('a look that the reader stopped half-way is not one that went to '
      'its end: nothing is said of it, and the shelf waits no longer for '
      'it', () async {
    // (The server says 3 are posted; the site shows 2.)
    postAll(2);
    expect(await lookAfter(Duration.zero), [first(), at(2)]);

    // An hour on, the next look: stopped while its chapter is written.
    now = now.add(hours);
    site.asked.clear();
    kept.writing = Completer<void>();
    downloads.keepUpToDate([reading()]);
    await settled();
    downloads.stop(id);
    kept.writing!.complete();
    kept.writing = null;
    await settled();
    expect(site.asked, [at(2)]);
    expect(downloads.checked(id), isNull);

    expect(await lookAfter(minutes), [at(2)]);
    expect(downloads.checked(id), isNotNull);
  });

  test('asked for again while it is being downloaded, or while it waits '
      'its turn, a fic is downloaded once', () async {
    const other = WorkId(site: 'ao3', siteWorkId: '5050');
    final start = Uri.parse('https://archiveofourown.org/works/5050');
    postAll(2);
    site.pages[start] = chapter(1, of: other);

    downloads
      ..download(other)
      // (The first is being downloaded; this one waits.)
      ..download(id)
      ..download(id)
      ..download(other);
    await settled();

    expect(site.asked, [start, first(), at(2)]);
  });

  group('a site that says it is being asked too often', () {
    const fiveMinutes = Duration(minutes: 5);
    const other = WorkId(site: 'ao3', siteWorkId: '5050');
    const elsewhere = WorkId(site: 'ffn', siteWorkId: '77');

    /// The long waits asked for, and the one going on.
    late List<Duration> waited;
    late Completer<void> wait;
    late Downloads patient;

    setUp(() async {
      waited = [];
      var pauses = 0;
      // (A pause between pages is over at once; a wait for a site goes
      // on until the test says it is over.)
      patient = Downloads(
        kept,
        site,
        now: () => now,
        pause: (gap) {
          if (gap < minutes) {
            // (Downloads that go round and round, asking a site left
            // alone again and again, fail the test: they do not hang it.)
            if (++pauses > 500) throw StateError('the downloads never rest');
            return Future.value();
          }
          waited.add(gap);
          return (wait = Completer<void>()).future;
        },
      );
      await patient.load();
      site.pages[ficAddress(other)] = chapter(1, of: other);
      site.pages[ficAddress(elsewhere)] = chapter(1, of: elsewhere);
    });

    /// The wait going on is over, and the clock has moved on by it.
    Future<void> waitOver() async {
      now = now.add(waited.last);
      wait.complete();
      await settled();
    }

    test('a download waits where it is, and says why; when its site has '
        'been left alone five minutes it goes on by itself', () async {
      postAll(3);
      site.pages[at(2)] = LeftAlone(now.add(fiveMinutes));

      patient.download(id);
      await settled();

      expect(site.asked, [first(), at(2)]);
      expect(patient.copyOf(id)!.count, 1);
      expect(patient.trouble(id), isNull, reason: 'no trouble of the fic’s');
      expect(patient.running(id), isNull);
      expect(patient.waiting(id), isTrue);
      expect(patient.leftAlone(id), isTrue);
      expect(waited, [fiveMinutes]);

      site.asked.clear();
      site.pages[at(2)] = chapter(2, next: at(3));
      await waitOver();

      // (From its last kept chapter, which says what comes after it.)
      expect(site.asked, [first(), at(2), at(3)]);
      expect(patient.copyOf(id)!.count, 3);
      expect(patient.waiting(id), isFalse);
      expect(patient.leftAlone(id), isFalse);
      expect(waited, [fiveMinutes]);
    });

    test('a fic of the same site behind it waits with it, unasked; one of '
        'another site is downloaded meanwhile', () async {
      postAll(1);
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));

      patient
        ..download(id)
        ..download(other)
        ..download(elsewhere);
      await settled();

      expect(site.asked, [first(), ficAddress(elsewhere)]);
      expect(patient.copyOf(elsewhere)!.count, 1);
      expect(patient.leftAlone(id), isTrue);
      expect(patient.leftAlone(other), isTrue);
      expect(patient.leftAlone(elsewhere), isFalse);

      // Then they go on in the order they were asked for.
      site.asked.clear();
      postAll(1);
      await waitOver();

      expect(site.asked, [first(), ficAddress(other)]);
      expect(patient.copyOf(id)!.count, 1);
      expect(patient.copyOf(other)!.count, 1);
    });

    test('one asked for while its site is left alone waits too, and one '
        'of another site does not wait for them', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient.download(id);
      await settled();
      site.asked.clear();

      patient
        ..download(other)
        ..download(elsewhere);
      await settled();

      expect(site.asked, [ficAddress(elsewhere)]);
      expect(patient.leftAlone(other), isTrue);
      expect(patient.copyOf(elsewhere)!.count, 1);
    });

    test('said again when it is asked after the wait: it is left alone '
        'again', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient.download(id);
      await settled();

      site.pages[first()] = LeftAlone(now.add(fiveMinutes * 2));
      await waitOver();

      expect(patient.leftAlone(id), isTrue);
      expect(waited, [fiveMinutes, fiveMinutes]);

      postAll(1);
      await waitOver();
      expect(patient.copyOf(id)!.count, 1);
    });

    test('stopped while it waits: out of line at once, and not asked for '
        'when the wait is over; the one behind it is', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient
        ..download(id)
        ..download(other);
      await settled();

      patient.stop(id);

      expect(patient.waiting(id), isFalse);
      expect(patient.leftAlone(id), isFalse);
      expect(patient.leftAlone(other), isTrue);

      site.asked.clear();
      postAll(1);
      await waitOver();

      expect(site.asked, [ficAddress(other)]);
      expect(patient.copyOf(id), isNull);
    });

    test('a wait that is over sooner than the clock says is over all the '
        'same: the site is asked, not waited for again', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient.download(id);
      await settled();
      site.asked.clear();
      postAll(1);

      // (The wait is over; the clock has not moved.)
      wait.complete();
      await settled();

      expect(site.asked, [first()]);
      expect(waited, [fiveMinutes]);
    });

    test('the wait is the one begun when the site said so, whatever the '
        'phone’s clock is set to meanwhile: a fic asked for then begins no '
        'other', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient.download(id);
      await settled();

      // (The phone's clock is put back a day.)
      now = now.subtract(const Duration(days: 1));
      patient.download(other);
      await settled();

      expect(patient.leftAlone(other), isTrue);
      expect(waited, [fiveMinutes]);

      site.asked.clear();
      postAll(1);
      wait.complete();
      await settled();
      expect(site.asked, [first(), ficAddress(other)]);
    });

    test('a wait from before the reader signed out does not end one begun '
        'since', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient.download(id);
      await settled();
      final before = wait;
      await patient.forgetAll();

      patient.download(id);
      await settled();
      expect(patient.leftAlone(id), isTrue);
      site.asked.clear();
      postAll(1);

      before.complete();
      await settled();

      expect(site.asked, isEmpty);
      expect(patient.leftAlone(id), isTrue);

      wait.complete();
      await settled();
      expect(site.asked, [first()]);
    });

    test('the reader signing out does not wait for it, and nothing is '
        'asked afterwards', () async {
      site.pages[first()] = LeftAlone(now.add(fiveMinutes));
      patient.download(id);
      await settled();
      site.asked.clear();

      await patient.forgetAll();

      expect(patient.waiting(id), isFalse);
      postAll(1);
      // (The wait it was in comes to its end: nobody is waiting on it.)
      wait.complete();
      await settled();
      expect(site.asked, isEmpty);

      // (What this knew of the site went with everything else: whoever
      // reads its pages says so again, if it still holds.)
      patient.download(id);
      await settled();
      expect(site.asked, [first()]);
    });

    test('kept up to date for the shelf: a look that was put off is not '
        'one that went to its end; the one it becomes is', () async {
      // (The server says 3 are posted; the site shows 2.)
      postAll(2);
      patient.keepUpToDate([reading()]);
      await settled();
      expect(patient.copyOf(id)!.count, 2);

      // An hour on, the shelf's next look: the site says it is asked
      // too often.
      now = now.add(hours);
      site.asked.clear();
      site.pages[at(2)] = LeftAlone(now.add(fiveMinutes));
      patient.keepUpToDate([reading()]);
      await settled();
      expect(site.asked, [at(2)]);
      expect(patient.checked(id), isNull);
      expect(patient.leftAlone(id), isTrue);

      // (The shelf looked at again meanwhile: it is in line already.)
      patient.keepUpToDate([reading()]);
      await settled();
      expect(site.asked, [at(2)]);

      // It goes on by itself, to its end: the second look for that
      // number, so the next is six hours after it.
      site.asked.clear();
      postAll(2);
      await waitOver();
      expect(site.asked, [at(2)]);
      expect(patient.checked(id), isNotNull);

      site.asked.clear();
      now = now.add(hours * 6 - minutes);
      patient.keepUpToDate([reading()]);
      await settled();
      expect(site.asked, isEmpty);
      now = now.add(minutes);
      patient.keepUpToDate([reading()]);
      await settled();
      expect(site.asked, [at(2)]);
    });
  });

  test('what was kept is there again when the app starts', () async {
    postAll(2);
    downloads.download(id);
    await settled();

    final again = Downloads(kept, site);
    await again.load();
    expect(again.copyOf(id)!.count, 2);
    expect(
      KeptCopy.fromJson(again.copyOf(id)!.toJson())!.chapters.last.address,
      at(2),
    );
  });

  group('the Reading shelf kept downloaded', () {
    Entry on(Shelf shelf, {int posted = 3}) => Entry(
      work: Work.fromJson({
        ...longWay,
        'chaptersPosted': posted,
        'url': 'https://archiveofourown.org/works/4040',
        'readUrl': 'https://archiveofourown.org/works/4040',
      }),
      status: shelf,
      lastChapter: 0,
      unreadChapters: 0,
      newChapters: 0,
      newlyComplete: false,
      addedAt: '2026-01-01',
    );
    late MemoryStore store;
    late bool wifi;
    late bool online;
    late DateTime clock;
    late ShelfKeeper keeper;

    setUp(() {
      store = MemoryStore();
      wifi = true;
      online = true;
      clock = DateTime.utc(2026, 12, 3, 12);
      keeper = ShelfKeeper(
        store: store,
        downloads: downloads,
        onWifi: () async => wifi,
        online: () async => online,
        now: () => clock,
      );
      postAll(3);
    });

    test('not chosen: nothing is downloaded', () async {
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(site.asked, isEmpty);
    });

    test('chosen: on Wi-Fi, what is on Reading is downloaded, and nothing '
        'else; the choice is kept on the phone', () async {
      await keeper.choose(on: true);
      expect(await store.read(StoreKey.keepReading), 'on');
      await keeper.look([on(Shelf.toRead)]);
      await settled();
      expect(site.asked, isEmpty, reason: 'not on Reading');

      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(downloads.copyOf(id)!.count, 3);

      final again = ShelfKeeper(
        store: store,
        downloads: downloads,
        onWifi: () async => wifi,
        online: () async => online,
      );
      await again.load();
      expect(again.on, isTrue);
    });

    test('off Wi-Fi, nothing is downloaded until it is on it', () async {
      await keeper.choose(on: true);
      wifi = false;
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(site.asked, isEmpty);

      wifi = true;
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(downloads.copyOf(id)!.count, 3);
    });

    test('over mobile data only where that was chosen too, and there is a '
        'connection', () async {
      await keeper.choose(on: true);
      await keeper.chooseMobile(on: true);
      expect(await store.read(StoreKey.downloadOverMobile), 'on');
      wifi = false;
      online = false;
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(site.asked, isEmpty, reason: 'no connection');

      online = true;
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(downloads.copyOf(id)!.count, 3);

      await keeper.chooseMobile(on: false);
      expect(await store.read(StoreKey.downloadOverMobile), isNull);
    });

    test('the site is not asked again for the same shelf until a while has '
        'passed, but is at once for a new chapter', () async {
      postAll(2);
      await keeper.choose(on: true);
      // (The server says 3 are posted; the site shows 2 so far.)
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(downloads.copyOf(id)!.count, 2);

      site.asked.clear();
      clock = clock.add(const Duration(minutes: 5));
      await keeper.look([on(Shelf.reading)]);
      await settled();
      expect(site.asked, isEmpty);

      postAll(4);
      await keeper.look([on(Shelf.reading, posted: 4)]);
      await settled();
      expect(downloads.copyOf(id)!.count, 4);
    });

    test('ended (the reader signed out) while it waits to hear whether the '
        'phone is on Wi-Fi: nothing is downloaded', () async {
      await keeper.choose(on: true);
      final heard = Completer<bool>();
      final ended = ShelfKeeper(
        store: store,
        downloads: downloads,
        onWifi: () => heard.future,
        online: () async => online,
        now: () => clock,
      );
      await ended.load();

      final looked = ended.look([on(Shelf.reading)]);
      ended.dispose();
      heard.complete(true);
      await looked;
      await settled();

      expect(site.asked, isEmpty);
    });

    test('ended while it reads what was chosen: nobody is told', () async {
      await keeper.choose(on: true);
      final ended = ShelfKeeper(
        store: store,
        downloads: downloads,
        onWifi: () async => wifi,
        online: () async => online,
      );

      final loaded = ended.load();
      ended.dispose();

      await loaded;
      expect(ended.on, isFalse);
    });
  });
}

WorkId setUpOther() => const WorkId(site: 'ao3', siteWorkId: '5050');
