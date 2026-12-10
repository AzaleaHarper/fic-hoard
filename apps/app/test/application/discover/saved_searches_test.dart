// Searches the reader saved in Browse, to come back to: kept with their
// account (on the server: one reader's own, see the contract test), told
// when they are what Browse asks for, used again where they were searched,
// and forgotten.

import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/discover/saved_search_repository.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';

const DiscoverView _browse = DiscoverView.browse;

const BrowseQuery _lanterns = BrowseQuery(
  q: 'lantern',
  filters: 'rating:teen complete:yes',
  sort: BrowseOrder.liked,
);

void main() {
  late FakeHoard server;
  late HoardApi api;
  late MemoryStore store;
  late Hoard hoard;
  late FakeLister sites;
  late Discover discover;

  Discover make({bool lister = true, SavedSearchRepository? saved}) => Discover(
    catalogue: api,
    steering: api,
    savedSearches: saved ?? api,
    fics: api,
    hoard: hoard,
    lister: lister ? sites : null,
    store: store,
    siteWait: Duration.zero,
  );

  setUp(() async {
    server = FakeHoard();
    store = await stockedPhone(server);
    stockCatalogue(server);
    api = server.client(token: await store.read(StoreKey.token));
    hoard = Hoard(
      fics: api,
      steering: api,
      store: store,
      now: () => server.now,
      onChanged: () => discover.shelvesChanged(),
    );
    sites = FakeLister();
    discover = make();
    await hoard.load();
    await discover.visit(_browse);
  });

  List<String> names(Iterable<SavedSearch> searches) => [
    for (final search in searches) search.name,
  ];

  // What the server keeps for the reader, as another device of theirs
  // would be told.
  Future<List<String>> keptNames() async => names(
    (await server
            .client(token: await store.read(StoreKey.token))
            .savedSearches())
        .all,
  );

  test('a search saved is kept with the account under the name it was '
      'given, and is the one Browse shows; the app opened again has it, and '
      'so does another device', () async {
    await discover.ask(_lanterns);

    final saved = await discover.save('  Lanterns  ');

    expect(saved.name, 'Lanterns');
    expect(saved.query, _lanterns);
    expect(saved.places, discover.searchIn);
    expect(discover.saved, [saved]);
    expect(discover.savedNow, saved);
    expect(await keptNames(), ['Lanterns']);

    final again = make();
    await again.visit(_browse);
    expect([for (final search in again.saved) search.name], ['Lanterns']);
    expect(again.saved.single.query, _lanterns);
    expect(again.savedNow, isNull, reason: 'it opens on no search');
  });

  test('saved with no name, it is named by what it asks for', () async {
    await discover.ask(_lanterns);
    final saved = await discover.save('   ');
    expect(saved.name, 'lantern rating:teen complete:yes');
  });

  test('used again, Browse asks for it where it was searched: the places '
      'ticked then are ticked again, and remembered', () async {
    await discover.searchOnly({'ao3', 'ffn'});
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    await discover.searchOnly({'server'});
    await discover.ask(const BrowseQuery(q: 'something else'));
    expect(discover.savedNow, isNull);
    sites.asked.clear();

    await discover.use(saved);

    expect(discover.query, _lanterns);
    expect(discover.searchIn, {'ao3', 'ffn'});
    expect((await store.read(StoreKey.searchIn))?.split(',').toSet(), {
      'ao3',
      'ffn',
    });
    expect(discover.list(_browse).runs.keys, unorderedEquals(['ao3', 'ffn']));
    expect(sites.asked, isNotEmpty, reason: 'searched anew, there');
    expect(discover.savedNow, saved);
  });

  test('used again where Browse searches already, only its words, filters '
      'and order are asked for', () async {
    await discover.searchOnly({'ao3'});
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    await discover.ask(const BrowseQuery(q: 'moth'));

    await discover.use(saved);

    expect(discover.query, _lanterns);
    expect(discover.searchIn, {'ao3'});
    expect(discover.savedNow, saved);
  });

  test('used again when it is what Browse shows already, nothing is asked '
      'again', () async {
    await discover.searchOnly({'ao3'});
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    sites.asked.clear();

    await discover.use(saved);

    expect(sites.asked, isEmpty);
    expect(discover.query, _lanterns);
    expect(discover.searchIn, {'ao3'});
  });

  test('used where the device searches no sites, one saved with its sites '
      'asks for its words where Browse searches already', () async {
    await discover.searchOnly({'ao3', 'ffn'});
    await discover.ask(_lanterns);
    await discover.save('Lanterns');
    await discover.searchOnly({'server'});

    final browser = make(lister: false);
    await browser.visit(_browse);
    await browser.ask(const BrowseQuery(q: 'moth'));
    expect(browser.searchIn, {'server'});

    await browser.use(browser.saved.single);

    expect(browser.query, _lanterns);
    expect(browser.searchIn, {'server'});
    expect(await store.read(StoreKey.searchIn), 'server');
  });

  test('the one saved under a name is found whatever its capitals', () async {
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    expect(discover.savedNamed('LANTERNS'), saved);
    expect(discover.savedNamed('Moths'), isNull);
  });

  test('it is no longer what Browse shows once anything of it changes: the '
      'words, a filter, the order, or where it searches', () async {
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    for (final other in [
      _lanterns.copyWith(q: 'lanterns'),
      _lanterns.copyWith(filters: 'rating:teen'),
      _lanterns.copyWith(sort: BrowseOrder.updated),
    ]) {
      await discover.ask(other);
      expect(discover.savedNow, isNull, reason: '$other');
    }
    // The same filters, written in another order: the same search.
    await discover.ask(
      _lanterns.copyWith(filters: 'complete:yes rating:teen', q: 'LANTERN '),
    );
    expect(discover.savedNow, saved);

    await discover.searchOnly({'ao3'});
    expect(discover.savedNow, isNull);
  });

  test('where the device searches no sites, where a search was searched '
      'does not matter: one saved on a phone is found in a browser', () async {
    await discover.searchOnly({'ao3', 'ffn'});
    await discover.ask(_lanterns);
    await discover.save('Lanterns');

    final browser = make(lister: false);
    await browser.visit(_browse);
    await browser.ask(_lanterns);
    expect(browser.searchesSites, isFalse);
    expect(browser.savedNow?.name, 'Lanterns');

    // And saved there, it says nowhere of its own.
    await browser.ask(const BrowseQuery(q: 'moth'));
    final there = await browser.save('Moths');
    expect(there.places, isEmpty);
  });

  test('forgotten, it is gone from the account too', () async {
    await discover.ask(_lanterns);
    final lanterns = await discover.save('Lanterns');
    await discover.ask(const BrowseQuery(q: 'moth'));
    await discover.save('Moths');

    await discover.forget(lanterns);

    expect([for (final search in discover.saved) search.name], ['Moths']);
    expect(await keptNames(), ['Moths']);
  });

  test('the last one forgotten leaves nothing kept', () async {
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    await discover.forget(saved);
    expect(discover.saved, isEmpty);
    expect(await keptNames(), isEmpty);
  });

  test('saved under a name kept already, it takes that one’s place, in the '
      'account too', () async {
    await discover.ask(_lanterns);
    await discover.save('Lanterns');
    await discover.ask(const BrowseQuery(q: 'moth'));
    await discover.save('Moths');
    await discover.ask(const BrowseQuery(q: 'lanterns, at last'));

    await discover.save('lanterns');

    expect(await keptNames(), ['lanterns', 'Moths']);
    expect(discover.saved.first.query.q, 'lanterns, at last');
  });

  test('one saved on another device is here once the reader comes back to '
      'the app; one forgotten there is gone', () async {
    await discover.ask(_lanterns);
    await discover.save('Lanterns');
    final phone = server.client(token: await store.read(StoreKey.token));
    await phone.keepSearch(
      const SavedSearch(
        name: 'Moths',
        query: BrowseQuery(q: 'moth'),
      ),
    );
    await phone.forgetSearch('lanterns');
    expect(names(discover.saved), ['Lanterns'], reason: 'until then');

    await discover.refreshSaved();

    expect(names(discover.saved), ['Moths']);
  });

  test('those listening are told when the saved searches change, here or '
      'on another device', () async {
    var told = 0;
    discover.addListener(() => told++);
    final phone = server.client(token: await store.read(StoreKey.token));
    await phone.keepSearch(
      const SavedSearch(
        name: 'Moths',
        query: BrowseQuery(q: 'moth'),
      ),
    );

    await discover.refreshSaved();

    expect(names(discover.saved), ['Moths']);
    expect(told, greaterThan(0));
  });

  test('until Browse is first come to, its saved searches are not asked '
      'for', () async {
    final phone = server.client(token: await store.read(StoreKey.token));
    await phone.keepSearch(
      const SavedSearch(
        name: 'Moths',
        query: BrowseQuery(q: 'moth'),
      ),
    );
    final fresh = make();

    await fresh.refreshSaved();
    expect(fresh.saved, isEmpty);

    await fresh.visit(_browse);
    expect(names(fresh.saved), ['Moths']);
  });

  test('saving where the server cannot be reached, or refuses, changes '
      'nothing, and says why', () async {
    await discover.ask(_lanterns);
    final lanterns = await discover.save('Lanterns');
    await discover.ask(const BrowseQuery(q: 'moth'));
    server.unreachable = true;

    await expectLater(discover.save('Moths'), throwsA(isA<Unreachable>()));
    await expectLater(discover.forget(lanterns), throwsA(isA<Unreachable>()));
    expect(names(discover.saved), ['Lanterns']);

    server.unreachable = false;
    await expectLater(
      discover.save('x' * 101),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 400)),
    );
    expect(names(discover.saved), ['Lanterns']);
    expect(await keptNames(), ['Lanterns']);
  });

  test('an answer that comes after a newer one is not taken in: one asked '
      'for before a save does not take the save away', () async {
    // A fetch of them is asked for, and its answer is slow to come.
    final slow = Completer<void>();
    server.holding = slow;
    final fetched = discover.refreshSaved();
    await null;
    server.holding = null;
    await discover.ask(_lanterns);
    await discover.save('Lanterns');

    slow.complete();
    await fetched;

    expect(names(discover.saved), ['Lanterns']);
    expect(discover.savedNow?.name, 'Lanterns');
  });

  test('where the server keeps none (one from before they were kept), '
      'Browse opens all the same, and saving says why it cannot', () async {
    final older = make(saved: const _OlderServer());
    await older.visit(_browse);
    expect(older.saved, isEmpty);
    expect(older.list(_browse).loaded, isTrue);

    await older.ask(_lanterns);
    await expectLater(older.save('Lanterns'), throwsA(isA<ApiError>()));
    expect(older.saved, isEmpty);
    expect(older.savedNow, isNull);
  });
}

/// A server from before saved searches were kept with an account: it has
/// no such address, and says so as the server does.
final class _OlderServer implements SavedSearchRepository {
  const new();

  static const _none = ApiError(
    status: 404,
    code: 'not_found',
    message: 'Not found',
  );

  @override
  Future<SavedSearches> savedSearches() => Future.error(_none);

  @override
  Future<SavedSearches> keepSearch(SavedSearch search) => Future.error(_none);

  @override
  Future<SavedSearches> forgetSearch(String name) => Future.error(_none);
}
