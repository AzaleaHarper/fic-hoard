// Browse's search and the app's address: a search is part of the address,
// so that a reload, a bookmark and a link someone shared come back to it.

import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/discover/browse_address.dart';
import 'package:fic_hoard/presentation/discover/discover_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

void main() {
  group('a search as the part of an address after the question mark', () {
    test('is its words, its filters and its order, each where there is one: '
        'nothing asked for is a bare address', () {
      expect(searchInAddress(const BrowseQuery()), isEmpty);
      expect(searchInAddress(const BrowseQuery(q: 'slow burn')), {
        'q': 'slow burn',
      });
      expect(
        searchInAddress(
          const BrowseQuery(
            q: 'slow burn',
            filters: 'rating:teen fandom:"The Owl House"',
            sort: BrowseOrder.liked,
          ),
        ),
        {
          'q': 'slow burn',
          'f': 'rating:teen fandom:"The Owl House"',
          'sort': 'liked',
        },
      );
      // (The order fics come in when none is chosen is not said.)
      expect(searchInAddress(const BrowseQuery(filters: 'complete:yes')), {
        'f': 'complete:yes',
      });
    });

    test('an address is read back as the search it was written from, '
        'whatever is in it: quotes, signs an address uses itself, other '
        'alphabets', () {
      for (final query in [
        const BrowseQuery(q: 'slow burn'),
        const BrowseQuery(
          q: 'rain & more + 50% #1 = "quoted"?',
          filters: 'fandom:"The Owl House" pairing:luz/amity',
          sort: BrowseOrder.title,
        ),
        const BrowseQuery(q: 'Письма из ниоткуда', sort: BrowseOrder.longest),
        const BrowseQuery(filters: 'language:日本語'),
      ]) {
        final address = Uri(
          path: '/discover/browse',
          queryParameters: searchInAddress(query),
        );
        // (As a browser hands it back: one line of text.)
        expect(searchAskedBy(Uri.parse('$address')), query, reason: '$address');
      }
    });

    test('an address that says no search asks for none; one that says '
        'something not known asks for what it does say', () {
      expect(searchAskedBy(Uri.parse('/discover/browse')), isNull);
      expect(searchAskedBy(Uri.parse('/discover/browse?from=x')), isNull);
      expect(searchAskedBy(Uri.parse('/discover/browse?q=&f=&sort=')), isNull);
      // (An order this app does not have: a link from a newer one.)
      expect(
        searchAskedBy(Uri.parse('/discover/browse?q=rain&sort=shiniest')),
        const BrowseQuery(q: 'rain'),
      );
      expect(
        searchAskedBy(Uri.parse('/discover/browse?sort=title')),
        const BrowseQuery(sort: BrowseOrder.title),
      );
    });

    test('spaces around the words of an address are not part of the '
        'search, as they are not when typed', () {
      expect(
        searchAskedBy(Uri.parse('/discover/browse?q=+slow+burn++')),
        const BrowseQuery(q: 'slow burn'),
      );
      expect(searchAskedBy(Uri.parse('/discover/browse?q=++')), isNull);
    });
  });

  group('a search and its address, kept saying the same thing', () {
    const none = BrowseQuery();
    const rain = BrowseQuery(q: 'rain');
    const rainy = BrowseQuery(q: 'rainy');
    const kites = BrowseQuery(q: 'kites', sort: BrowseOrder.title);

    test('they say the same: there is nothing to do', () {
      expect(SearchAndAddress().settle(address: null, search: none), null);
      expect(SearchAndAddress().settle(address: rain, search: rain), null);
      // (An address may say it in other words: the order no search names.)
      expect(SearchAndAddress().settle(address: none, search: none), null);
    });

    test('the search changed (words typed, a filter chosen): it is to be '
        'written into the address, and coming back from there it is no '
        'news', () {
      final both = SearchAndAddress();

      expect(both.settle(address: null, search: rain), (Settle.write, rain));
      expect(both.settle(address: rain, search: rain), null);
      // A search taken away again: a bare address.
      expect(both.settle(address: rain, search: none), (Settle.write, none));
      expect(both.settle(address: null, search: none), null);
    });

    test('Browse come to by its name while it holds a search (from For '
        'you, from another place): the address says nothing, which asks '
        'for nothing, and the search is written into it', () {
      final come = SearchAndAddress();
      expect(come.settle(address: null, search: rain), (Settle.write, rain));

      // Likewise an address that stops saying one, under a screen that is
      // open on it.
      final open = SearchAndAddress()..settle(address: rain, search: rain);
      expect(open.settle(address: null, search: rain), (Settle.write, rain));
    });

    test('an address that says another search than the one shown, and '
        'that this screen did not write (the browser’s Back to an earlier '
        'one, a link pressed): that search is to be shown', () {
      final both = SearchAndAddress()..settle(address: rain, search: rain);

      expect(both.settle(address: kites, search: rain), (Settle.show, kites));
      // Shown: they say the same.
      expect(both.settle(address: kites, search: kites), null);
    });

    test('a screen that has not looked at its address before takes what '
        'it says for the search to show, as one from outside', () {
      final both = SearchAndAddress();

      expect(both.settle(address: kites, search: none), (Settle.show, kites));
    });

    test('an address that comes to say what is shown already asks for '
        'nothing', () {
      final both = SearchAndAddress()..settle(address: rain, search: rain);

      expect(both.settle(address: kites, search: kites), null);
    });

    test('typed on while the address is still on its way: what was written '
        'is not written twice, what is typed next is written after it, and '
        'neither is taken for a search asked for from outside when it '
        'arrives', () {
      final both = SearchAndAddress();
      expect(both.settle(address: null, search: rain), (Settle.write, rain));
      // (Asked again before the address has changed: it is on its way.)
      expect(both.settle(address: null, search: rain), null);

      expect(both.settle(address: null, search: rainy), (Settle.write, rainy));
      // The first arrives while the second is on its way: not shown, which
      // would take away what was typed since; nor is the second sent again.
      expect(both.settle(address: rain, search: rainy), null);
      expect(both.settle(address: rainy, search: rainy), null);
    });

    test('only the later of two written ever arrives: the earlier is waited '
        'for no longer, and an address that says it afterwards is one '
        'from outside', () {
      final both = SearchAndAddress();
      expect(both.settle(address: null, search: rain), (Settle.write, rain));
      expect(both.settle(address: null, search: rainy), (Settle.write, rainy));
      expect(both.settle(address: rainy, search: rainy), null);

      expect(both.settle(address: rain, search: rainy), (Settle.show, rain));
    });

    test('taken away again, and typed again, while the first is on its '
        'way: each is written after the one before, and none is news when '
        'it arrives', () {
      final both = SearchAndAddress();
      expect(both.settle(address: null, search: rain), (Settle.write, rain));
      expect(both.settle(address: null, search: none), (Settle.write, none));
      expect(both.settle(address: null, search: rain), (Settle.write, rain));

      expect(both.settle(address: rain, search: rain), null);
      expect(both.settle(address: null, search: rain), null);
      expect(both.settle(address: rain, search: rain), null);
    });

    test('a search from outside arrives while one of this screen’s is on '
        'its way: it is shown, and what was on its way is waited for no '
        'longer (the address says the search shown: nothing is written)', () {
      final both = SearchAndAddress();
      expect(both.settle(address: null, search: rain), (Settle.write, rain));

      expect(both.settle(address: kites, search: rain), (Settle.show, kites));
      expect(both.settle(address: kites, search: kites), null);
    });
  });

  group('Browse', () {
    late FakeHoard hoard;
    late MemoryStore phone;
    // What the browser is told of the app's address: each address, and
    // whether it is put in place of the last one or after it, as a new
    // step for Back to go back over.
    late List<(String, {bool inPlace})> told;

    setUp(() async {
      hoard = FakeHoard();
      phone = await stockedPhone(hoard);
      stockCatalogue(hoard);
      told = [];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(SystemChannels.navigation, (call) async {
              if (call.method == 'routeInformationUpdated') {
                final said = call.arguments as Map<Object?, Object?>;
                told.add(('${said['uri']}', inPlace: said['replace']! as bool));
              }
              return null;
            });
      addTearDown(
        () =>
            messenger.setMockMethodCallHandler(SystemChannels.navigation, null),
      );
    });

    Future<void> open(WidgetTester tester, String at) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: at);
    }

    String inTheBox(WidgetTester tester) =>
        typingIn(tester, 'Search the catalogue').textEditingValue.text;

    Future<void> search(WidgetTester tester, String words) async {
      await typeInto(tester, 'Search the catalogue', words);
      await tester.pump(searchPause);
      await tester.pumpAndSettle();
    }

    testWidgets('opened at an address that says a search (a reload, a '
        'bookmark, a link someone shared) shows that search: its words in '
        'the box, its filters chosen, its order, and the list of it', (
      tester,
    ) async {
      await open(tester, '/discover/browse?q=rain&f=complete%3Ayes&sort=title');

      expectOpenPlace(tester, 'Discover');
      expect(inTheBox(tester), 'rain');
      await expectShown(tester, 'Filters (1 chosen)');
      await expectShown(tester, 'Title, A to Z');
      expect(await foundTitles(tester), ['A Study in Rain']);
      // The address is as it was asked for, and the server was asked for
      // that search alone: not for every fic first.
      expect(
        addressOf(tester),
        '/discover/browse?q=rain&f=complete%3Ayes&sort=title',
      );
      expect(hoard.searches, ['rain complete:yes']);
    });

    testWidgets('a search typed is in the address once the typing stops, '
        'put in place of the address before it: no step is added for Back, '
        'which leaves Browse as it did', (tester) async {
      await open(tester, '/discover/browse');
      told.clear();

      await search(tester, 'slow burn');

      expect(addressOf(tester), '/discover/browse?q=slow+burn');
      expect(told, [('/discover/browse?q=slow+burn', inPlace: true)]);
      // And the search is the one that was typed: what came of the address
      // changing asked for nothing else.
      expect(inTheBox(tester), 'slow burn');
      expect(await foundTitles(tester), ['A Study in Rain']);
    });

    testWidgets('a filter chosen and an order chosen are in the address '
        'too, and a search taken away again leaves it bare', (tester) async {
      await open(tester, '/discover/browse');
      told.clear();

      await choose(tester, 'Sort by', 'Longest first');
      expect(addressOf(tester), '/discover/browse?sort=longest');

      await openFilters(tester);
      await press(tester, 'Complete only');
      expect(
        addressOf(tester),
        '/discover/browse?f=complete%3Ayes&sort=longest',
      );

      await press(tester, 'Complete only');
      await choose(tester, 'Sort by', 'Newest update');
      expect(addressOf(tester), '/discover/browse');
      expect(told.map((one) => one.inPlace), everyElement(isTrue));
      expect(told.last.$1, '/discover/browse');
    });

    testWidgets('typed on while an address is on its way: the box and the '
        'list are of what was typed last', (tester) async {
      await open(tester, '/discover/browse');

      await search(tester, 'rain');
      await search(tester, 'slow burn');
      await search(tester, 'kites');

      expect(inTheBox(tester), 'kites');
      expect(addressOf(tester), '/discover/browse?q=kites');
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
    });

    testWidgets('gone to For you and back, the search is still there, as '
        'it was before addresses said it, and the address says it '
        'again', (tester) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');

      await reveal(tester, find.text('For you'));
      await press(tester, 'For you');
      expect(addressOf(tester), '/discover');

      await press(tester, 'Browse');

      expect(inTheBox(tester), 'slow burn');
      expect(addressOf(tester), '/discover/browse?q=slow+burn');
      expect(await foundTitles(tester), ['A Study in Rain']);
    });

    testWidgets('"Browse" pressed while Browse is open is where the reader '
        'is already: the search stays, and the browser is told of no new '
        'address (no step is added for Back)', (tester) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');
      told.clear();

      await reveal(tester, find.text('Browse'));
      await press(tester, 'Browse');

      expect(told, isEmpty);
      expect(inTheBox(tester), 'slow burn');
      expect(addressOf(tester), '/discover/browse?q=slow+burn');
      expect(await foundTitles(tester), ['A Study in Rain']);
    });

    testWidgets('gone to another place and back, likewise', (tester) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');

      await pressOn(tester, placeCalled('Hoard'));
      expect(addressOf(tester), '/hoard');
      await pressOn(tester, placeCalled('Discover'));

      expect(inTheBox(tester), 'slow burn');
      expect(addressOf(tester), '/discover/browse?q=slow+burn');
    });

    testWidgets('a link to a search, opened by someone not signed in, is '
        'that search once they are', (tester) async {
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: '/discover/browse?q=slow+burn&sort=title',
      );

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', 'correct horse battery');
      await press(tester, 'Sign in');

      expectOpenPlace(tester, 'Discover');
      expect(inTheBox(tester), 'slow burn');
      await expectShown(tester, 'Title, A to Z');
      expect(await foundTitles(tester), ['A Study in Rain']);
    });

    testWidgets('a search does not outlive signing out: whoever signs in '
        'next comes to Home, and to a Browse that is asked for nothing', (
      tester,
    ) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');
      await pressOn(tester, placeCalled('Account'));
      await press(tester, 'Sign out');

      // The way in says nothing of where the one who left was.
      expect(addressOf(tester), isNot(contains('slow')));
      expect(addressOf(tester), isNot(contains('from')));

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', 'correct horse battery');
      await press(tester, 'Sign in');
      expectOpenPlace(tester, 'Home');
      await pressOn(tester, placeCalled('Discover'));
      await press(tester, 'Browse');

      expect(inTheBox(tester), isEmpty);
      expect(addressOf(tester), '/discover/browse');
      await expectShown(tester, '4 unhoarded fics');
    });

    testWidgets('a sign-in ended somewhere else while a search is open: '
        'the way in says nothing of the search, and whoever signs in next '
        'comes to Home', (tester) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');
      hoard.endSignIns();

      // (The next thing asked of the server is refused.)
      await search(tester, 'kites');

      expect(find.text('Sign in'), findsWidgets);
      expect(addressOf(tester), isNot(contains('kites')));
      expect(addressOf(tester), isNot(contains('slow')));
      expect(addressOf(tester), isNot(contains('from')));
    });

    testWidgets('taken out of the phone’s memory and come back to, Browse '
        'is at the search it was at', (tester) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');
      await choose(tester, 'Sort by', 'Title, A to Z');

      await tester.restartAndRestore();
      await tester.pumpAndSettle();

      expectOpenPlace(tester, 'Discover');
      expect(inTheBox(tester), 'slow burn');
      await expectShown(tester, 'Title, A to Z');
      expect(addressOf(tester), '/discover/browse?q=slow+burn&sort=title');
      expect(await foundTitles(tester), ['A Study in Rain']);
    });

    testWidgets('an address that says a search, come to while Browse is '
        'open on another (a link pressed elsewhere), is the search shown', (
      tester,
    ) async {
      await open(tester, '/discover/browse');
      await search(tester, 'slow burn');

      goTo(tester, '/discover/browse?q=kites');
      await tester.pumpAndSettle();

      expect(inTheBox(tester), 'kites');
      expect(await foundTitles(tester), ['Kites Over Ba Sing Se']);
      expect(addressOf(tester), '/discover/browse?q=kites');
    });
  });
}
