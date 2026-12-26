import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/discover/next_part.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/hoard_view.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fics.dart';

void main() {
  late FakeHoard server;
  late MemoryStore store;
  late Hoard hoard;
  var signedOut = 0;

  /// A hoard asking [api], as the app wires one.
  Hoard hoardOf(
    HoardApi api, {
    DateTime Function()? now,
    void Function()? onSignedOut,
    void Function()? onChanged,
  }) => Hoard(
    fics: api,
    steering: api,
    catalogue: api,
    store: store,
    // (On the server's clock unless a test says otherwise: never the day
    // the test runs.)
    now: now ?? () => server.now,
    onSignedOut: onSignedOut,
    onChanged: onChanged,
  );

  setUp(() async {
    server = FakeHoard();
    store = await stockedPhone(server);
    signedOut = 0;
    hoard = hoardOf(
      server.client(token: await store.read(StoreKey.token)),
      now: () => server.now,
      onSignedOut: () => signedOut++,
    );
    await hoard.load();
  });

  List<String> titles(Iterable<Entry> entries) =>
      entries.map((e) => e.work.title).toList();

  test('nothing is known before the server has answered', () {
    final fresh = hoardOf(server.client());

    expect(fresh.entries, isNull);
    expect(fresh.news, isEmpty);
    expect(fresh.shown, isEmpty);
  });

  test('news, what to continue and what was just finished never overlap', () {
    expect(titles(hoard.news), ['The Long Way Round']);
    expect(titles(hoard.toContinue), ['Paper Boats']);
    expect(titles(hoard.justFinished), ['Three Rooms']);
    expect(hoard.readingHasNews, isTrue);
  });

  test('a fic dropped or finished with is never news', () async {
    final api = server.client(token: await store.read(StoreKey.token));
    await api.observe([
      fic(id: '31', title: 'Old Roads', chapters: 15, updatedAt: '2026-06-14'),
      fic(
        id: '777',
        title: 'Three Rooms',
        chapters: 4,
        planned: 4,
        complete: true,
        updatedAt: '2026-06-14',
      ),
    ]);

    await hoard.load();

    expect(titles(hoard.news), ['The Long Way Round']);
  });

  test('a fic finished over a month ago is not asked about', () async {
    server.now = server.now.add(const Duration(days: 40));

    expect(hoard.justFinished, isEmpty);
  });

  test('a second action while one is on its way does nothing', () async {
    final entry = hoard.toContinue.single;

    final first = hoard.reach(entry, 3);
    final second = hoard.reach(entry, 9);

    expect(await second, isFalse);
    expect(await first, isTrue);
    expect(hoard.toContinue.single.lastChapter, 3);
  });

  test('a fic acted on keeps its place until the hoard is put in order '
      'again', () async {
    final before = titles(hoard.shown);
    final boats = hoard.shown[2];
    expect(boats.work.title, 'Paper Boats');

    await hoard.reach(boats, 3);
    await hoard.rate(hoard.shown[2], 5);

    expect(titles(hoard.shown), before);
    expect(hoard.shown[2].lastChapter, 3);

    await hoard.show(hoard.view.inOrder(HoardOrder.recentlyRead));

    expect(hoard.shown.first.key, boats.key);
  });

  test('a fic just hoarded comes first', () async {
    await hoard.add('https://archiveofourown.org/works/4242', Shelf.toRead);

    expect(hoard.shown.first.key, 'ao3:4242');
  });

  test('a refusal is thrown on, and the next action goes through', () async {
    final entry = hoard.toContinue.single;
    server.unreachable = true;

    await expectLater(hoard.reach(entry, 3), throwsA(isA<Unreachable>()));

    server.unreachable = false;
    expect(await hoard.reach(entry, 3), isTrue);
  });

  test(
    'a sign-in that is no longer good is reported once per refusal',
    () async {
      server.endSignIns();

      await expectLater(
        hoard.reach(hoard.toContinue.single, 3),
        throwsA(isA<ApiError>()),
      );

      expect(signedOut, 1);
    },
  );

  test(
    'a new fic goes on the shelf asked for; one already hoarded stays',
    () async {
      final added = await hoard.add(
        'https://archiveofourown.org/works/4242',
        Shelf.waiting,
      );
      expect(added!.had, isFalse);
      expect(added.entry.status, Shelf.waiting);
      expect(hoard.entries!.first.key, 'ao3:4242');

      final again = await hoard.add(
        'https://archiveofourown.org/works/4242',
        Shelf.reading,
      );
      expect(again!.had, isTrue);
      expect(again.entry.status, Shelf.waiting);
      expect(hoard.count(null), 6);
    },
  );

  test('the view is kept for the next run, and read back', () async {
    await hoard.show(
      const HoardView(
        shelf: Shelf.reading,
        completion: Completion.inProgress,
        order: HoardOrder.title,
      ),
    );

    final next = hoardOf(
      server.client(token: await store.read(StoreKey.token)),
    );
    await next.load();

    expect(next.view.shelf, Shelf.reading);
    expect(next.view.completion, Completion.inProgress);
    expect(next.view.order, HoardOrder.title);
    expect(titles(next.shown), ['Paper Boats', 'The Long Way Round']);
  });

  test('a kept filter that matches nothing any more is off', () async {
    await hoard.show(
      const HoardView(fandom: 'A Fandom Since Unhoarded', site: 'wattpad'),
    );

    expect(hoard.view.fandom, isNull);
    expect(hoard.view.site, isNull);
    expect(hoard.shown, hasLength(5));
  });

  test('what was kept damaged is the plain view', () async {
    await store.write(StoreKey.hoardView, '{not json');
    await store.write(StoreKey.asked, '{"not": "a list"}');

    await hoard.load();

    expect(hoard.view.shelf, isNull);
    expect(hoard.view.filtersOn, 0);
    expect(titles(hoard.justFinished), ['Three Rooms']);
  });

  group('a view of the hoard', () {
    test('shows one shelf, or all', () {
      expect(hoard.count(null), 5);
      expect(hoard.count(Shelf.reading), 2);
      expect(
        titles(const HoardView(shelf: Shelf.dropped).apply(hoard.entries!)),
        ['Old Roads'],
      );
    });

    test('narrows by completion, fandom and site, and counts what is on', () {
      const view = HoardView(completion: Completion.complete);
      expect(titles(view.apply(hoard.entries!)), ['Three Rooms']);
      expect(view.filtersOn, 1);

      final narrowed = view
          .withCompletion(Completion.inProgress)
          .inFandom('Avatar: The Last Airbender')
          .onSite('ffn');
      expect(titles(narrowed.apply(hoard.entries!)), ['Paper Boats']);
      expect(narrowed.filtersOn, 3);
      expect(narrowed.unfiltered.filtersOn, 0);
    });

    test('searches for every word, anywhere in the fic', () {
      List<String> found(String query) =>
          titles(const HoardView().apply(hoard.entries!, query: query));

      expect(found('BOATS'), ['Paper Boats']);
      expect(found('driftwood avatar'), ['Paper Boats']);
      expect(found('watson'), ['The Long Way Round', 'Old Roads']);
      expect(found('works/999'), ['']);
      expect(found('boats watson'), isEmpty);
      expect(found('   '), hasLength(5));
    });

    test('orders the hoard', () {
      List<String> ordered(HoardOrder order) =>
          titles(HoardView(order: order).apply(hoard.entries!));

      // What was never read stands by when it was hoarded.
      expect(ordered(HoardOrder.recentlyRead), [
        'Three Rooms',
        'The Long Way Round',
        'Paper Boats',
        '',
        'Old Roads',
      ]);
      expect(ordered(HoardOrder.longest).first, 'Old Roads');
      // A length that is not known is neither short nor long: last.
      expect(ordered(HoardOrder.shortest), [
        'Three Rooms',
        'The Long Way Round',
        'Paper Boats',
        'Old Roads',
        '',
      ]);
      expect(ordered(HoardOrder.longest).last, '');
      expect(ordered(HoardOrder.newestUpdate).first, 'The Long Way Round');
      expect(ordered(HoardOrder.oldestUpdate), [
        'Old Roads',
        'Three Rooms',
        'Paper Boats',
        'The Long Way Round',
        '',
      ]);
      expect(ordered(HoardOrder.title).take(2), ['', 'Old Roads']);
    });

    test('by title, capitals and accents do not move a fic in the '
        'list', () async {
      for (final (id, title) in [
        ('9031', 'Éclairs at Midnight'),
        ('9032', 'zebra crossing'),
        ('9033', 'elsewhere, quietly'),
        ('9034', 'Über Alles Nicht'),
      ]) {
        server.observe(fic(id: id, title: title));
        await hoard.add('https://archiveofourown.org/works/$id', Shelf.toRead);
      }

      expect(
        titles(
          const HoardView(
            shelf: Shelf.toRead,
            order: HoardOrder.title,
          ).apply(hoard.entries!),
        ).where((title) => RegExp('^[EeÉzZÜ]').hasMatch(title)),
        [
          'Éclairs at Midnight',
          'elsewhere, quietly',
          'Über Alles Nicht',
          'zebra crossing',
        ],
      );
    });
  });

  group('coming back to the app', () {
    late int tellings;

    Future<void> readElsewhere() async {
      final other = server.client(token: await store.read(StoreKey.token));
      await other.progress(idOf(longWay), chapter: 5);
      other.close();
    }

    int chapterOf(Map<String, dynamic> fic) => hoard.entries!
        .singleWhere((e) => e.work.siteWorkId == fic['siteWorkId'])
        .lastChapter;

    setUp(() {
      tellings = 0;
      hoard.addListener(() => tellings++);
    });

    test('what was read somewhere else meanwhile is fetched', () async {
      await readElsewhere();
      expect(chapterOf(longWay), 3);

      expect(await hoard.refresh(), isTrue);

      expect(chapterOf(longWay), 5);
      expect(hoard.loading, isFalse);
      expect(tellings, 1);
    });

    test('nothing is said to the screens when nothing changed', () async {
      expect(await hoard.refresh(), isFalse);

      expect(tellings, 0);
    });

    test('what is suggested from the shelves is told that they changed, and '
        'only when they did', () async {
      var changes = 0;
      final watched = hoardOf(
        server.client(token: await store.read(StoreKey.token)),
        now: () => server.now,
        onChanged: () => changes++,
      );
      await watched.load();
      changes = 0;

      await watched.refresh();
      expect(changes, 0);

      await readElsewhere();
      await watched.refresh();
      expect(changes, 1);
    });

    test('what is shown stays while the answer is on its way', () async {
      await readElsewhere();
      final answer = server.holding = Completer<void>();

      final refreshed = hoard.refresh();
      await Future<void>.delayed(Duration.zero);

      expect(hoard.loading, isFalse);
      expect(chapterOf(longWay), 3);
      expect(tellings, 0);
      answer.complete();
      expect(await refreshed, isTrue);
    });

    test('a server that does not answer changes nothing', () async {
      await readElsewhere();
      server.unreachable = true;

      expect(await hoard.refresh(), isFalse);

      expect(chapterOf(longWay), 3);
      expect(hoard.problem, isNull);
      expect(tellings, 0);
    });

    test('what the reader did here while the answer was on its way is not '
        'undone by it', () async {
      final answer = server.holding = Completer<void>();
      final refreshed = hoard.refresh();
      await Future<void>.delayed(Duration.zero);
      server.holding = null;

      await hoard.move(
        hoard.entries!.singleWhere((e) => e.work.title == 'Paper Boats'),
        Shelf.finished,
      );
      answer.complete();

      expect(await refreshed, isFalse);
      expect(
        hoard.entries!.singleWhere((e) => e.work.title == 'Paper Boats').status,
        Shelf.finished,
      );
    });

    test('a fic unhoarded, or marked seen, while the answer was on its way '
        'does not come back with it', () async {
      Entry paperBoats() =>
          hoard.entries!.singleWhere((e) => e.work.title == 'Paper Boats');
      final answer = server.holding = Completer<void>();
      final refreshed = hoard.refresh();
      await Future<void>.delayed(Duration.zero);
      server.holding = null;

      expect(await hoard.unhoard(paperBoats()), isTrue);
      answer.complete();

      expect(await refreshed, isFalse);
      expect(
        hoard.entries!.where((e) => e.work.title == 'Paper Boats'),
        isEmpty,
      );

      // And all that came in again (marked seen) is not undone by a slower
      // answer either.
      final second = server.holding = Completer<void>();
      final again = hoard.refresh();
      await Future<void>.delayed(Duration.zero);
      server.holding = null;
      final shown = hoard.entries;
      expect(await hoard.markSeen(), isTrue);
      final seen = hoard.entries;
      second.complete();
      expect(await again, isFalse);
      expect(identical(hoard.entries, seen), isTrue);
      expect(identical(seen, shown), isFalse);
    });

    test('a sign-in found to have ended is passed on', () async {
      server.endSignIns();

      expect(await hoard.refresh(), isFalse);

      expect(signedOut, 1);
    });

    test('nothing is fetched before the hoard has first been', () async {
      final fresh = hoardOf(server.client());

      expect(await fresh.refresh(), isFalse);
      expect(fresh.entries, isNull);
    });
  });

  // (The reader is scrolled part-way down their hoard, and a fic arrives
  // at the top of it, hoarded on another device: everything on the screen
  // jumped down one card, and on a wide screen changed column.)
  group('a fic that arrives while the reader is part-way down the list', () {
    late HoardApi other;
    late int tellings;

    final arrives = fic(id: '9001', title: 'Hoarded Elsewhere');
    final arrivesToo = fic(
      site: 'ffn',
      id: '9002',
      title: 'Hoarded Elsewhere Too',
    );

    /// Hoards [story] as another device of the same reader does, later
    /// than anything in the hoard: it is the first of it.
    Future<void> hoardElsewhere(Map<String, dynamic> story) async {
      server.now = server.now.add(const Duration(minutes: 1));
      await other.hoard(idOf(story), meta: story);
    }

    setUp(() async {
      other = server.client(token: await store.read(StoreKey.token));
      tellings = 0;
      hoard.addListener(() => tellings++);
    });

    tearDown(() => other.close());

    test('waits: the list is as it was, every fic in its place, and the '
        'hoard says that one has arrived', () async {
      final before = titles(hoard.shown);
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);

      expect(await hoard.refresh(), isTrue);

      expect(titles(hoard.shown), before);
      expect(hoard.arrived, 1);
      expect(tellings, 1);
      // (It is in the hoard: counted on its shelf, and Home has it.)
      expect(hoard.count(null), before.length + 1);
      expect(titles(hoard.entries!), contains('Hoarded Elsewhere'));
    });

    test('is shown when asked for, first, with every other that has '
        'arrived since', () async {
      final before = titles(hoard.shown);
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);
      await hoard.refresh();
      await hoardElsewhere(arrivesToo);
      await hoard.refresh();
      expect(hoard.arrived, 2);
      expect(titles(hoard.shown), before);
      tellings = 0;

      hoard.catchUp();

      expect(titles(hoard.shown), [
        'Hoarded Elsewhere Too',
        'Hoarded Elsewhere',
        ...before,
      ]);
      expect(hoard.arrived, 0);
      expect(hoard.partWayDown, isFalse);
      expect(tellings, 1);
    });

    test('at the top of the list comes in at once, as it always did', () async {
      final before = titles(hoard.shown);
      await hoardElsewhere(arrives);

      await hoard.refresh();

      expect(titles(hoard.shown), ['Hoarded Elsewhere', ...before]);
      expect(hoard.arrived, 0);
    });

    test('no fic changes its place either: one read somewhere else, which '
        'would be the first of the hoard, stays where it is until the list '
        'is asked to catch up', () async {
      final before = titles(hoard.shown);
      expect(before.first, isNot('Old Roads'));
      hoard.partWayDown = true;
      server.now = server.now.add(const Duration(minutes: 1));
      await other.progress(idOf(oldRoads), chapter: 7);

      expect(await hoard.refresh(), isTrue);

      expect(titles(hoard.shown), before);
      expect(hoard.arrived, 0);
      // (What it says is what the server now says.)
      expect(
        hoard.shown.singleWhere((e) => e.work.title == 'Old Roads').lastChapter,
        7,
      );

      hoard.catchUp();

      expect(titles(hoard.shown).first, 'Old Roads');
    });

    test('is counted only where the list would show it: on another shelf '
        'than its own nothing is said to have arrived, and it is there '
        'when its shelf is shown', () async {
      await hoard.show(const HoardView(shelf: Shelf.reading));
      final reading = titles(hoard.shown);
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);

      await hoard.refresh();

      expect(hoard.arrived, 0);
      expect(titles(hoard.shown), reading);

      // (Another shelf is another list: all of it, in its order.)
      await hoard.show(const HoardView(shelf: Shelf.toRead));
      expect(titles(hoard.shown).first, 'Hoarded Elsewhere');
      expect(hoard.arrived, 0);
    });

    test('is shown by a search or another order too: the list is made '
        'anew', () async {
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);
      await hoard.refresh();
      expect(hoard.arrived, 1);

      hoard.search('elsewhere');

      expect(titles(hoard.shown), ['Hoarded Elsewhere']);
      expect(hoard.arrived, 0);
    });

    test('waits too when it comes with the answer to something the reader '
        'did (marking a fic as seen fetches the hoard)', () async {
      final before = titles(hoard.shown);
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);

      expect(await hoard.markSeen(hoard.news.single), isTrue);

      expect(titles(hoard.shown), before);
      expect(hoard.arrived, 1);
      expect(hoard.news, isEmpty);
    });

    test('does not wait once the reader does something to it here: what '
        'they do is shown', () async {
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);
      await hoard.refresh();
      expect(hoard.arrived, 1);
      final waiting = hoard.entries!.singleWhere(
        (e) => e.work.title == 'Hoarded Elsewhere',
      );

      await hoard.move(waiting, Shelf.reading);

      expect(hoard.arrived, 0);
      expect(titles(hoard.shown), contains('Hoarded Elsewhere'));
    });

    test('into a list that shows nothing comes in at once: there is '
        'nothing to keep still', () async {
      hoard
        ..search('no fic is called this')
        ..partWayDown = true;
      expect(hoard.shown, isEmpty);
      final matching = fic(id: '9003', title: 'No Fic Is Called This');
      await hoardElsewhere(matching);

      await hoard.refresh();

      expect(titles(hoard.shown), ['No Fic Is Called This']);
      expect(hoard.arrived, 0);
    });

    test('and one unhoarded somewhere else meanwhile is gone from those '
        'that wait', () async {
      hoard.partWayDown = true;
      await hoardElsewhere(arrives);
      await hoard.refresh();
      expect(hoard.arrived, 1);

      await other.unhoard(idOf(arrives));
      await hoard.refresh();

      expect(hoard.arrived, 0);
      expect(titles(hoard.entries!), isNot(contains('Hoarded Elsewhere')));
    });
  });

  // (Home has three lists, one under the other. A fic that gets a chapter
  // while its reader is part-way down goes from one to another of them.)
  group('what changes on Home while the reader is part-way down it', () {
    late HoardApi other;

    setUp(() async {
      other = server.client(token: await store.read(StoreKey.token));
      expect(titles(hoard.homeNews), ['The Long Way Round']);
      expect(titles(hoard.toContinue), ['Paper Boats']);
      expect(titles(hoard.justFinished), ['Three Rooms']);
    });

    tearDown(() => other.close());

    /// Paper Boats gets a chapter on its site: news of it.
    Future<void> boatsHaveNews() => other.observe([
      {
        ...paperBoats,
        'chaptersPosted': (paperBoats['chaptersPosted'] as int) + 1,
        'updatedAt': '2026-06-14',
      },
    ]);

    test('waits: every list is as it was, and Home says of how many fics '
        'there is news', () async {
      hoard.partWayDownHome = true;
      await boatsHaveNews();

      await hoard.refresh();

      expect(titles(hoard.homeNews), ['The Long Way Round']);
      expect(titles(hoard.toContinue), ['Paper Boats']);
      expect(hoard.homeArrived, 1);
      // (The count on Home's place tells of both.)
      expect(hoard.news, hasLength(2));

      hoard.catchUp();

      expect(titles(hoard.homeNews), contains('Paper Boats'));
      expect(hoard.toContinue, isEmpty);
      expect(hoard.homeArrived, 0);
      expect(hoard.partWayDownHome, isFalse);
    });

    test('one read to its end on another device stays where it is, too, and '
        'one that changes back waits no longer', () async {
      hoard.partWayDownHome = true;
      await other.move(idOf(paperBoats), Shelf.waiting);
      await hoard.refresh();
      expect(titles(hoard.toContinue), ['Paper Boats']);
      expect(hoard.homeArrived, 1);

      await other.move(idOf(paperBoats), Shelf.reading);
      await hoard.refresh();
      expect(titles(hoard.toContinue), ['Paper Boats']);
      expect(hoard.homeArrived, 0);
    });

    test('at the top of Home comes in at once, as it always did', () async {
      await boatsHaveNews();

      await hoard.refresh();

      expect(titles(hoard.homeNews), contains('Paper Boats'));
      expect(hoard.homeArrived, 0);
    });

    test('what the reader does there is shown: a fic marked as seen leaves '
        'the news', () async {
      hoard.partWayDownHome = true;

      await hoard.markSeen(hoard.homeNews.single);

      expect(hoard.homeNews, isEmpty);
      expect(hoard.homeArrived, 0);
    });

    test('"Mark all as seen" marks all that Home shows, and not the news '
        'that waits: nobody has seen it', () async {
      hoard.partWayDownHome = true;
      await boatsHaveNews();
      await hoard.refresh();

      await hoard.markSeen();

      expect(hoard.homeNews, isEmpty);
      expect(hoard.homeArrived, 1);
      hoard.catchUp();
      expect(titles(hoard.homeNews), ['Paper Boats']);
    });
  });

  group('ended (the reader signed out, the shell is gone) while the server '
      'is still answering', () {
    late Hoard ended;
    late int changes;

    setUp(() async {
      ended = hoardOf(
        server.client(token: await store.read(StoreKey.token)),
        onChanged: () => changes++,
      );
      await ended.load();
      changes = 0;
    });

    /// What the server says once [asked] has been asked of it, held back
    /// until the hoard has been ended.
    Future<T> answeredAfterItEnded<T>(Future<T> Function() asked) async {
      final answer = server.holding = Completer<void>();
      final answered = asked();
      await Future<void>.delayed(Duration.zero);
      server.holding = null;
      ended.dispose();
      answer.complete();
      return await answered;
    }

    test('a look for what changed: nothing is taken in, and nobody is '
        'told', () async {
      final other = server.client(token: await store.read(StoreKey.token));
      await other.progress(idOf(longWay), chapter: 5);
      other.close();
      final held = ended.entries;

      expect(await answeredAfterItEnded(ended.refresh), isFalse);

      expect(identical(ended.entries, held), isTrue);
      expect(changes, 0);
    });

    test('something the reader did: it is done on the server, and nobody '
        'is told', () async {
      final entry = ended.toContinue.single;

      expect(await answeredAfterItEnded(() => ended.reach(entry, 3)), isTrue);

      expect(changes, 0);
      final other = server.client(token: await store.read(StoreKey.token));
      final kept = (await other.library()).singleWhere(
        (e) => e.key == entry.key,
      );
      other.close();
      expect(kept.lastChapter, 3);
    });

    test('the first fetch: nobody is told', () async {
      final fresh = hoardOf(
        server.client(token: await store.read(StoreKey.token)),
        onChanged: () => changes++,
      );
      ended = fresh;

      await answeredAfterItEnded(fresh.load);

      expect(changes, 0);
    });
  });

  group('the next part of a series', () {
    /// A hoard of its own kept as `seriesPhone` says.
    Future<Hoard> kept({
      required List<Map<String, dynamic>> finished,
      List<Map<String, dynamic>> kept = const [],
      List<Map<String, dynamic>> seen = const [],
    }) async {
      server = FakeHoard();
      store = await seriesPhone(
        server,
        finished: finished,
        kept: kept,
        seen: seen,
      );
      final hoard = hoardOf(
        server.client(token: await store.read(StoreKey.token)),
      );
      await hoard.load();
      return hoard;
    }

    /// Each as the part finished, which part is next, and where it is.
    List<(String, int, String)> next(Hoard hoard) => [
      for (final one in hoard.nextParts)
        (
          one.after.work.title,
          one.position,
          switch (one) {
            NextPart(:final hoarded?) => 'hoarded ${hoarded.work.title}',
            NextPart(:final found?) => 'found ${found.title}',
            _ => 'not seen',
          },
        ),
    ];

    const one = 'A Lamp in the Window';
    const two = 'The Lamplighter’s Apprentice';

    test('is offered from the hoard, from the catalogue, or as one nobody '
        'has seen', () async {
      expect(next(await kept(finished: [lampOne], kept: [lampTwo])), [
        (one, 2, 'hoarded $two'),
      ]);
      expect(next(await kept(finished: [lampOne], seen: [lampTwo])), [
        (one, 2, 'found $two'),
      ]);
      expect(next(await kept(finished: [lampOne], seen: [lampThree])), [
        (one, 2, 'not seen'),
      ]);
      expect(next(await kept(finished: [], kept: [lampOne, lampTwo])), isEmpty);
      expect(next(await kept(finished: [threeRooms])), isEmpty);
    });

    test('is of that series, not the same part of another', () async {
      final other = {
        ...studyInRain,
        'series': [partOf('Rain', 2, id: '550')],
      };

      expect(next(await kept(finished: [lampOne], kept: [other])), [
        (one, 2, 'not seen'),
      ]);
      expect(next(await kept(finished: [lampOne], seen: [other])), [
        (one, 2, 'not seen'),
      ]);
    });

    test('is the one after the last part read', () async {
      final hoard = await kept(finished: [lampTwo, lampOne], seen: [lampThree]);

      expect(next(hoard), [(two, 3, 'found What the Fog Kept')]);
    });

    test('is not one begun, dropped or set waiting', () async {
      for (final shelf in [Shelf.reading, Shelf.dropped, Shelf.waiting]) {
        final hoard = await kept(finished: [lampOne], kept: [lampTwo]);
        final entry = hoard.entries!.singleWhere((e) => e.work.title == two);

        await hoard.move(entry, shelf);

        expect(next(hoard), isEmpty, reason: '$shelf');
      }
    });

    test('is not one with news: that is listed as new', () async {
      final hoard = await kept(finished: [lampTwo], kept: [lampThree]);
      expect(next(hoard), hasLength(1));

      server.observe({
        ...lampThree,
        'chaptersPosted': 3,
        'updatedAt': '2026-06-14',
      });
      await hoard.refresh();

      expect(hoard.news.single.work.title, 'What the Fog Kept');
      expect(next(hoard), isEmpty);
    });

    test('is not one the reader is not interested in', () async {
      final hoard = await kept(finished: [lampOne], seen: [lampTwo]);
      final api = server.client(token: await store.read(StoreKey.token));
      addTearDown(api.close);

      await api.hide(idOf(lampTwo));
      await hoard.refresh();

      expect(next(hoard), isEmpty);
    });

    test('is offered for a month', () async {
      final hoard = await kept(finished: [lampOne], kept: [lampTwo]);

      server.now = server.now.add(const Duration(days: 29));
      expect(next(hoard), hasLength(1));

      server.now = server.now.add(const Duration(days: 2));
      expect(next(hoard), isEmpty);
    });

    test('is looked for when a part is finished here', () async {
      final hoard = await kept(finished: [], kept: [lampOne], seen: [lampTwo]);
      final found = Completer<void>();
      hoard.addListener(() {
        if (hoard.nextParts.isNotEmpty && !found.isCompleted) found.complete();
      });

      await hoard.move(hoard.entries!.single, Shelf.finished);
      await found.future;

      expect(next(hoard), [(one, 2, 'found $two')]);
    });

    test('is found once the page of its series has been open: the hoard '
        'itself has not changed', () async {
      final hoard = await kept(finished: [lampOne]);
      expect(next(hoard), [(one, 2, 'not seen')]);

      server.observe(lampTwo);

      expect(await hoard.refresh(), isFalse);
      expect(next(hoard), [(one, 2, 'found $two')]);
    });

    test('hoarded from there is on To read, and still offered', () async {
      final hoard = await kept(finished: [lampOne], seen: [lampTwo]);

      expect(await hoard.hoardNext(hoard.nextParts.single.found!), isTrue);

      expect(next(hoard), [(one, 2, 'hoarded $two')]);
      expect(hoard.nextParts.single.hoarded!.status, Shelf.toRead);
    });

    test('in two series is offered once', () async {
      final both = {
        ...lampTwo,
        'series': [partOf('Lamps', 2), partOf('All of it', 9, id: '56')],
      };
      final before = {
        ...lampOne,
        'series': [partOf('Lamps', 1), partOf('All of it', 8, id: '56')],
      };

      expect(next(await kept(finished: [before], seen: [both])), hasLength(1));
      expect(next(await kept(finished: [before], kept: [both])), hasLength(1));
      expect(next(await kept(finished: [before])), hasLength(2));
    });

    test(
      'passed over stays so, at the next start too; another is offered',
      () async {
        final hoard = await kept(
          finished: [lampOne],
          kept: [lampTwo, lampThree],
        );

        await hoard.passSeries();
        expect(next(hoard), isEmpty);

        final again = hoardOf(
          server.client(token: await store.read(StoreKey.token)),
        );
        await again.load();
        expect(next(again), isEmpty);

        final entry = again.entries!.singleWhere((e) => e.work.title == two);
        await again.move(entry, Shelf.finished);
        expect(next(again), [(two, 3, 'hoarded What the Fog Kept')]);
      },
    );

    test('while the reader is part-way down Home, what is done elsewhere '
        'moves nothing there until it is asked for', () async {
      final hoard = await kept(finished: [lampOne], kept: [lampTwo, lampThree]);
      final api = server.client(token: await store.read(StoreKey.token));
      addTearDown(api.close);
      hoard.partWayDownHome = true;

      // The part offered is read on another device; the next is then due.
      await api.move(idOf(lampTwo), Shelf.finished);
      await hoard.refresh();

      expect(next(hoard), [(one, 2, 'hoarded $two')]);
      expect(hoard.homeArrived, 2, reason: 'one finished, one to be offered');

      hoard.catchUp();

      expect(next(hoard), [(two, 3, 'hoarded What the Fog Kept')]);
      expect(hoard.homeArrived, 0);
    });

    test('hoarded elsewhere while the reader is part-way down Home, it stays '
        'as it was there until asked for', () async {
      final hoard = await kept(finished: [lampOne], seen: [lampTwo]);
      final api = server.client(token: await store.read(StoreKey.token));
      addTearDown(api.close);
      hoard.partWayDownHome = true;

      await api.hoard(idOf(lampTwo));
      await hoard.refresh();

      expect(hoard.homeArrived, 1);
      expect(next(hoard), [(one, 2, 'found $two')]);

      hoard.catchUp();

      expect(next(hoard), [(one, 2, 'hoarded $two')]);
    });

    test(
      'a server from before it could say is as one that has not seen it',
      () async {
        server = FakeHoard();
        store = await seriesPhone(server, finished: [lampOne], seen: [lampTwo]);
        final api = server.client(token: await store.read(StoreKey.token));
        final hoard = Hoard(
          fics: api,
          steering: api,
          catalogue: _Older(),
          store: store,
          now: () => server.now,
        );

        await hoard.load();

        expect(hoard.problem, isNull);
        expect(next(hoard), [(one, 2, 'not seen')]);
      },
    );
  });
}

/// A server from before it could be asked for next parts.
class _Older extends Fake implements CatalogueRepository {
  @override
  Future<List<FoundPart>> nextParts() async => throw const ApiError(
    status: 404,
    code: 'not_found',
    message: 'Not found.',
  );
}
