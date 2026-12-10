// Discover's lists: what is fetched and when, what a late or failed answer
// does, and what becomes of a fic the reader hoards, steers or hides.

import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fics.dart';

const DiscoverView _you = DiscoverView.forYou;
const DiscoverView _browse = DiscoverView.browse;

void main() {
  late FakeHoard server;
  late HoardApi api;
  late Hoard hoard;
  late Discover discover;
  var signedOut = 0;

  setUp(() async {
    server = FakeHoard();
    final store = await stockedPhone(server);
    stockCatalogue(server);
    api = server.client(token: await store.read(StoreKey.token));
    signedOut = 0;
    // Wired as the app wires them: what changes the shelves tells Discover.
    hoard = Hoard(
      fics: api,
      steering: api,
      store: store,
      now: () => server.now,
      onChanged: () => discover.shelvesChanged(),
    );
    discover = Discover(
      catalogue: api,
      steering: api,
      savedSearches: api,
      fics: api,
      hoard: hoard,
      onSignedOut: () => signedOut++,
    );
    await hoard.load();
  });

  List<String> titles(DiscoverView view) => [
    for (final item in discover.list(view).items) item.work.title,
  ];

  Suggestion called(DiscoverView view, String title) =>
      discover.list(view).items.firstWhere((item) => item.work.title == title);

  /// Forty-five more fics of a fandom the reader has finished one of: all
  /// suggested, all in the catalogue, the newest update last made.
  void stockMany() {
    for (var n = 1; n <= 45; n++) {
      server.observe(
        fic(
          id: '${5000 + n}',
          title: 'Barricade ${'$n'.padLeft(2, '0')}',
          authors: ['writer$n'],
          fandoms: ['Les Misérables - Victor Hugo'],
          relationships: [],
          tags: [],
          summary: null,
          updatedAt:
              '2025-${'${1 + n ~/ 30}'.padLeft(2, '0')}-'
              '${'${1 + n % 28}'.padLeft(2, '0')}',
        ),
      );
    }
  }

  group('coming to a list', () {
    test('nothing is known before the first visit', () {
      expect(discover.list(_you).loaded, isFalse);
      expect(discover.list(_you).wantsMore, isFalse);
      expect(titles(_you), isEmpty);
    });

    test('For you fetches what is suggested, and why', () async {
      await discover.visit(_you);

      final list = discover.list(_you);
      expect(titles(_you), ['Barricade Days', 'Kites Over Ba Sing Se']);
      expect(list.total, 2);
      expect(list.catalogue, 8);
      expect(list.loaded, isTrue);
      expect(list.done, isTrue);
      expect([
        for (final why in called(_you, 'Barricade Days').reasons) why.because,
      ], everyElement('Three Rooms'));
    });

    test('Browse fetches the fics the reader does not have, and the '
        'fandoms to narrow them to', () async {
      await discover.visit(_browse);

      expect(titles(_browse), [
        'Barricade Days',
        'A Study in Rain',
        'Kites Over Ba Sing Se',
        'Elsewhere',
      ]);
      expect(discover.list(_browse).total, 4);
      expect([
        for (final fandom in discover.fandoms) fandom.key,
      ], contains('les miserables'));
      // A search is not a suggestion: nothing says why.
      expect(called(_browse, 'Elsewhere').reasons, isEmpty);
    });

    test('a second visit shows what was there, and asks for nothing', () async {
      await discover.visit(_you);
      server.observe(
        fic(
          id: '90',
          title: 'Seen Since',
          fandoms: ['Les Misérables - Victor Hugo'],
        ),
      );

      await discover.visit(_you);

      expect(titles(_you), isNot(contains('Seen Since')));
    });

    test(
      'a visit after the shelves changed fetches both lists again',
      () async {
        await discover.visit(_you);
        await discover.visit(_browse);

        await hoard.unhoard(
          hoard.entries!.firstWhere(
            (entry) => entry.work.title == 'Paper Boats',
          ),
        );
        expect(discover.list(_you).stale, isTrue);
        expect(discover.list(_browse).stale, isTrue);
        // Stale is "at the next visit": what is shown has not moved.
        expect(titles(_you), contains('Kites Over Ba Sing Se'));

        await discover.visit(_you);
        await discover.visit(_browse);

        // What suggested it has gone; and it is back among the unhoarded.
        expect(titles(_you), ['Barricade Days']);
        expect(titles(_browse), contains('Paper Boats'));
        expect(discover.list(_you).stale, isFalse);
      },
    );

    test('shelves that change while a list is on its way are not missed: '
        'it is asked for again', () async {
      final held = server.holding = Completer();
      final visit = discover.visit(_you);
      await pumpEventQueue();
      // The answer on its way was worked out before this.
      server.holding = null;
      await hoard.unhoard(
        hoard.entries!.firstWhere((entry) => entry.work.title == 'Paper Boats'),
      );

      held.complete();
      await visit;

      expect(titles(_you), ['Barricade Days']);
      expect(discover.list(_you).stale, isFalse);
    });

    test('a list never fetched is not stale: there is nothing to redo', () {
      discover.shelvesChanged();

      expect(discover.list(_you).stale, isFalse);
    });
  });

  group('a long list', () {
    setUp(stockMany);

    test('comes a page at a time, until the server has no more', () async {
      await discover.visit(_you);
      final list = discover.list(_you);
      expect(list.items, hasLength(20));
      expect(list.total, 47);
      expect(list.done, isFalse);
      expect(list.wantsMore, isTrue);

      await discover.more(_you);
      expect(list.items, hasLength(40));
      expect(list.done, isFalse);

      await discover.more(_you);
      expect(list.items, hasLength(47));
      expect(list.done, isTrue);
      expect(titles(_you).toSet(), hasLength(47));

      // Asked again at the end, it asks nothing.
      server.unreachable = true;
      await discover.more(_you);
      expect(list.failed, isNull);
    });

    test(
      'a fic that moved down between two pages is not shown twice',
      () async {
        await discover.visit(_browse);
        final twentieth = titles(_browse).last;
        // Something newer arrives at the top: everything moves down by one,
        // and the next page starts with the fic the first page ended on.
        server.observe(
          fic(id: '91', title: 'Just Posted', updatedAt: '2026-06-14'),
        );

        await discover.more(_browse);

        expect(titles(_browse).where((title) => title == twentieth), [
          twentieth,
        ]);
        expect(titles(_browse), hasLength(39));
      },
    );

    test('a fic hoarded from the list is not followed by a gap', () async {
      await discover.visit(_you);
      final first = discover.list(_you).items.first;

      await discover.hoard(_you, first);
      await discover.more(_you);
      await discover.more(_you);

      // The server's list is one shorter and starts one earlier: every fic
      // still comes, once.
      expect(titles(_you).toSet(), hasLength(47));
      expect(discover.list(_you).done, isTrue);
    });

    test('a fic hidden from the list is not followed by a gap', () async {
      await discover.visit(_you);
      final first = discover.list(_you).items.first;

      await discover.hide(_you, first);
      await discover.more(_you);
      await discover.more(_you);

      expect(titles(_you).toSet(), hasLength(46));
      expect(titles(_you), isNot(contains(first.work.title)));
      expect(discover.list(_you).total, 46);
    });

    test('no second page is asked for while the first is on its way', () async {
      server.holding = Completer();
      final visit = discover.visit(_you);
      await pumpEventQueue();
      expect(discover.list(_you).loading, isTrue);
      expect(discover.list(_you).wantsMore, isFalse);

      server.holding!.complete();
      server.holding = null;
      await visit;

      expect(discover.list(_you).loading, isFalse);
      expect(discover.list(_you).items, hasLength(20));
    });
  });

  group('when the server does not answer', () {
    test('a list never fetched says why, and is not "empty"', () async {
      server.unreachable = true;

      await discover.visit(_you);

      final list = discover.list(_you);
      expect(list.failed, isA<Unreachable>());
      expect(list.loaded, isFalse);
      expect(list.loading, isFalse);
      expect(list.wantsMore, isFalse);
    });

    test('asking again fetches it', () async {
      server.unreachable = true;
      await discover.visit(_you);
      server.unreachable = false;

      await discover.retry(_you);

      expect(discover.list(_you).failed, isNull);
      expect(titles(_you), hasLength(2));
    });

    test('a page that fails leaves what was fetched, and asking again '
        'fetches that page', () async {
      for (var n = 1; n <= 30; n++) {
        server.observe(
          fic(
            id: '${6000 + n}',
            title: 'More $n',
            fandoms: ['Les Misérables - Victor Hugo'],
          ),
        );
      }
      await discover.visit(_you);
      server.unreachable = true;

      await discover.more(_you);

      final list = discover.list(_you);
      expect(list.failed, isA<Unreachable>());
      expect(list.items, hasLength(20));
      // It waits to be asked: nothing tries again by itself.
      expect(list.wantsMore, isFalse);

      server.unreachable = false;
      await discover.retry(_you);

      expect(list.failed, isNull);
      expect(list.items, hasLength(32));
      expect(titles(_you).toSet(), hasLength(32));
    });

    test('a sign-in that is no longer good is reported', () async {
      server.endSignIns();

      await discover.visit(_you);

      expect(signedOut, 1);
      expect(discover.list(_you).failed, isA<ApiError>());
    });

    test('hoarding fails loudly, and the fic stays as it was', () async {
      await discover.visit(_you);
      server.unreachable = true;

      await expectLater(
        discover.hoard(_you, called(_you, 'Barricade Days')),
        throwsA(isA<Unreachable>()),
      );

      expect(called(_you, 'Barricade Days').work.shelf, isNull);
      // And it can be tried again: nothing is left "busy".
      server.unreachable = false;
      expect(
        await discover.hoard(_you, called(_you, 'Barricade Days')),
        isNotNull,
      );
    });
  });

  group('asking Browse for something else', () {
    test('refills the list with what matches', () async {
      await discover.visit(_browse);

      await discover.ask(const BrowseQuery(q: 'slow burn'));

      expect(titles(_browse), ['A Study in Rain']);
      expect(discover.list(_browse).total, 1);
      // The Long Way Round and Old Roads match too, and are hoarded.
      expect(discover.list(_browse).inLibrary, 2);
    });

    test('spaces around what was typed are not part of it', () async {
      await discover.ask(const BrowseQuery(q: '  slow burn '));

      expect(discover.query.q, 'slow burn');
    });

    test('asking for what is asked already asks nothing', () async {
      await discover.ask(const BrowseQuery(q: 'slow burn'));
      server.unreachable = true;

      await discover.ask(const BrowseQuery(q: 'slow burn '));

      expect(discover.list(_browse).failed, isNull);
    });

    test('an answer overtaken by a later question is dropped', () async {
      await discover.visit(_browse);
      // The first question is held back on its way…
      final held = server.holding = Completer();
      final first = discover.ask(const BrowseQuery(q: 'slow burn'));
      await pumpEventQueue();
      // …and the second is answered before it.
      server.holding = null;
      await discover.ask(const BrowseQuery(q: 'kites'));
      expect(titles(_browse), ['Kites Over Ba Sing Se']);

      held.complete();
      await first;

      expect(discover.query.q, 'kites');
      expect(titles(_browse), ['Kites Over Ba Sing Se']);
      expect(discover.list(_browse).total, 1);
      expect(discover.list(_browse).loading, isFalse);
    });

    test('narrows by fandom, by completeness, and puts in order', () async {
      await discover.ask(
        const BrowseQuery(filters: 'fandom:"avatar last airbender"'),
      );
      expect(titles(_browse), ['Kites Over Ba Sing Se']);

      await discover.ask(const BrowseQuery(filters: 'complete:yes'));
      expect(titles(_browse), ['A Study in Rain', 'Kites Over Ba Sing Se']);

      await discover.ask(const BrowseQuery(sort: BrowseOrder.title));
      expect(titles(_browse), [
        'A Study in Rain',
        'Barricade Days',
        'Elsewhere',
        'Kites Over Ba Sing Se',
      ]);
    });
  });

  group('hoarding a fic from a list', () {
    test('puts it in the hoard, and on the card, where it was', () async {
      await discover.visit(_you);

      final entry = await discover.hoard(_you, called(_you, 'Barricade Days'));

      expect(entry!.status, Shelf.toRead);
      expect(titles(_you), ['Barricade Days', 'Kites Over Ba Sing Se']);
      expect(called(_you, 'Barricade Days').work.shelf, Shelf.toRead);
      expect([
        for (final held in hoard.entries!) held.work.title,
      ], contains('Barricade Days'));
      expect((await api.entry(idOf(barricadeDays))).status, Shelf.toRead);
    });

    test('the list it was hoarded from stays; the other is fetched again '
        'at its next visit', () async {
      await discover.visit(_you);
      await discover.visit(_browse);

      await discover.hoard(_you, called(_you, 'Barricade Days'));

      expect(discover.list(_you).stale, isFalse);
      expect(discover.list(_browse).stale, isTrue);
      // The same fic on the other list says so too, until then.
      expect(called(_browse, 'Barricade Days').work.shelf, Shelf.toRead);

      await discover.visit(_browse);
      expect(titles(_browse), isNot(contains('Barricade Days')));
    });

    test('in Browse, one fewer is unhoarded and one more is had', () async {
      await discover.visit(_browse);
      await discover.ask(const BrowseQuery(q: 'slow burn'));

      await discover.hoard(_browse, called(_browse, 'A Study in Rain'));

      expect(discover.list(_browse).total, 0);
      expect(discover.list(_browse).inLibrary, 3);
    });

    test('a second press while the first is on its way does nothing', () async {
      await discover.visit(_you);
      final item = called(_you, 'Barricade Days');
      final held = server.holding = Completer();

      final first = discover.hoard(_you, item);
      final second = await discover.hoard(_you, item);
      held.complete();
      server.holding = null;

      expect(second, isNull);
      expect(await first, isNotNull);
    });
  });

  group('steering', () {
    setUp(() => discover.visit(_you));

    test('"more like this" is kept, shown on the card, and offered to be '
        'acted on', () async {
      final said = await discover.steer(
        _you,
        called(_you, 'Barricade Days'),
        Steer.more,
      );

      expect(said, (signal: Steer.more));
      expect(called(_you, 'Barricade Days').work.signal, Steer.more);
      expect(discover.list(_you).steered, isTrue);
      expect(
        [for (final each in discover.signals) each.title],
        ['Barricade Days'],
      );
      // The list is not refilled under the reader's finger.
      expect(titles(_you), ['Barricade Days', 'Kites Over Ba Sing Se']);

      await discover.reload(_you);
      expect(discover.list(_you).steered, isFalse);
    });

    test('saying the same again takes it back', () async {
      await discover.steer(_you, called(_you, 'Barricade Days'), Steer.less);

      final said = await discover.steer(
        _you,
        called(_you, 'Barricade Days'),
        Steer.less,
      );

      expect(said, (signal: null));
      expect(called(_you, 'Barricade Days').work.signal, isNull);
      expect(discover.signals, isEmpty);
    });

    test('saying the other replaces it', () async {
      await discover.steer(_you, called(_you, 'Barricade Days'), Steer.less);

      await discover.steer(_you, called(_you, 'Barricade Days'), Steer.more);

      expect(called(_you, 'Barricade Days').work.signal, Steer.more);
      expect(discover.signals.single.signal, Steer.more);
    });

    test('"not interested" takes the fic away for good', () async {
      final hidden = await discover.hide(_you, called(_you, 'Barricade Days'));

      expect(hidden, isTrue);
      expect(titles(_you), ['Kites Over Ba Sing Se']);
      expect(discover.list(_you).total, 1);
      expect(discover.signals.single.hidden, isTrue);

      await discover.reload(_you);
      expect(titles(_you), ['Kites Over Ba Sing Se']);
    });

    test('taking back "not interested" brings the fic back', () async {
      await discover.hide(_you, called(_you, 'Barricade Days'));

      await discover.clear(discover.signals.single);

      expect(discover.signals, isEmpty);
      expect(titles(_you), ['Barricade Days', 'Kites Over Ba Sing Se']);
    });

    test('what was said of a hoarded fic is taken back in the hoard '
        'too', () async {
      final longWayRound = hoard.entries!.firstWhere(
        (entry) => entry.work.title == 'The Long Way Round',
      );
      await hoard.steer(longWayRound, Steer.more);
      await discover.loadSteering();
      expect(discover.signals.single.title, 'The Long Way Round');

      await discover.clear(discover.signals.single);

      expect(
        hoard.entries!
            .firstWhere((entry) => entry.work.title == 'The Long Way Round')
            .signal,
        isNull,
      );
      expect((await api.entry(idOf(longWay))).signal, isNull);
    });

    test('tags never to be suggested are kept as typed, without blanks, '
        'and what has one is no longer suggested', () async {
      await discover.exclude(' Angst, , Wine ,');

      expect(discover.exclusions, ['Angst', 'Wine']);
      expect(await api.exclusions(), ['Angst', 'Wine']);
      expect(titles(_you), ['Kites Over Ba Sing Se']);

      await discover.exclude('');
      expect(discover.exclusions, isEmpty);
      expect(titles(_you), ['Barricade Days', 'Kites Over Ba Sing Se']);
    });

    test('a failure to keep the tags is thrown, and nothing changes', () async {
      server.unreachable = true;

      await expectLater(discover.exclude('Angst'), throwsA(isA<Unreachable>()));

      expect(discover.exclusions, isEmpty);
    });
  });

  test('nothing is said to a screen that has gone', () async {
    final visit = discover.visit(_you);
    discover.dispose();

    await visit;
    // Reaching here without "used after being disposed" is the check.
    expect(discover.list(_you).loaded, isFalse);
  });
}
