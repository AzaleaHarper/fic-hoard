import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/api_failure.dart';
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
}
