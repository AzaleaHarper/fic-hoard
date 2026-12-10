// Searches the reader saved in Browse, to come back to: kept on the device
// (one reader's own: see session_test), told when they are what Browse
// asks for, used again where they were searched, and forgotten.

import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/discover.dart';
import 'package:fic_hoard/application/hoard/hoard.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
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

  Discover make({bool lister = true}) => Discover(
    catalogue: api,
    steering: api,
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

  Future<List<String>> keptNames() async {
    final kept = await store.read(StoreKey.savedSearches);
    return [
      for (final search in SavedSearches.fromJson(
        kept == null ? null : jsonDecode(kept),
      ).all)
        search.name,
    ];
  }

  test('a search saved is kept on the device under the name it was given, '
      'and is the one Browse shows; the app opened again has it', () async {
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
    await discover.searchOnly({'ao3'});
    await discover.ask(_lanterns);
    final saved = await discover.save('Lanterns');
    await discover.searchOnly({'server', 'ffn'});
    await discover.ask(const BrowseQuery(q: 'something else'));
    expect(discover.savedNow, isNull);
    sites.asked.clear();

    await discover.use(saved);

    expect(discover.query, _lanterns);
    expect(discover.searchIn, {'ao3'});
    expect(await store.read(StoreKey.searchIn), 'ao3');
    expect(discover.list(_browse).runs.keys, ['ao3']);
    expect(sites.asked, isNotEmpty, reason: 'searched anew, there');
    expect(discover.savedNow, saved);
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

  test('forgotten, it is gone from the device too', () async {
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
    expect(await store.read(StoreKey.savedSearches), isNull);
  });

  test('saved under a name kept already, it takes that one’s place, on the '
      'device too', () async {
    await discover.ask(_lanterns);
    await discover.save('Lanterns');
    await discover.ask(const BrowseQuery(q: 'moth'));
    await discover.save('Moths');
    await discover.ask(const BrowseQuery(q: 'lanterns, at last'));

    await discover.save('lanterns');

    expect(await keptNames(), ['lanterns', 'Moths']);
    expect(discover.saved.first.query.q, 'lanterns, at last');
  });

  test('what is kept that this app did not write is no saved searches, '
      'and Browse opens all the same', () async {
    await store.write(StoreKey.savedSearches, '{not json');
    final again = make();
    await again.visit(_browse);
    expect(again.saved, isEmpty);
    expect(again.list(_browse).loaded, isTrue);
  });
}
