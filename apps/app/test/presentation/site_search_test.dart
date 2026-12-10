// Browse on a phone that can read the sites' searches: "Search in" ticks,
// remembered; one list, newest update first, each card saying its site;
// a line for each place; a site that lists nothing, or does not answer;
// "Show more". In a browser, none of it.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

Map<String, dynamic> _lantern(String site, String id, String updated) => fic(
  site: site,
  id: id,
  title: 'Lantern $id',
  authors: ['lamplighter'],
  relationships: [],
  tags: [],
  summary: null,
  updatedAt: updated,
);

const _box = 'Search your server and the sites';

final Uri _ao3 = siteListing('ao3', 'lantern');
final Uri _ffn = siteListing('ffn', 'lantern');

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late FakePhone phone;

  setUp(() async {
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    stockCatalogue(hoard);
    phone = FakePhone()..lister = FakeLister();
  });

  Future<void> browse(WidgetTester tester, {bool onPhone = true}) async {
    useDevice('phone');
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/discover/browse',
      reader: onPhone ? phone.reader : null,
    );
  }

  Future<void> search(
    WidgetTester tester,
    String words, {
    String box = _box,
  }) async {
    await typeInto(tester, box, words);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // The sites are asked once the search has stayed as it is.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  // A place's chip, by the short name on it ("AO3", "FFN", "Your server").
  FilterChip tick(WidgetTester tester, String place) =>
      tester.widget<FilterChip>(
        find.ancestor(of: find.text(place), matching: find.byType(FilterChip)),
      );

  bool ticked(WidgetTester tester, String place) =>
      tick(tester, place).selected;

  testWidgets('the sites are searched with the catalogue: one list, newest '
      'update first, each card saying its site', (tester) async {
    hoard.observe(_lantern('ao3', '901', '2026-05-01'));
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]))
      ..put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await browse(tester);

    for (final place in ['Your server', 'AO3', 'FFN']) {
      expect(ticked(tester, place), isTrue, reason: place);
    }
    // The forums wait to be ticked: each place ticked is a page read out of
    // sight at every search.
    for (final place in ['SB', 'SV']) {
      expect(ticked(tester, place), isFalse, reason: place);
    }
    await search(tester, 'lantern');

    expect(phone.lister!.asked, [_ao3, _ffn]);
    expect(await foundTitles(tester), [
      'Lantern 911',
      'Lantern 921',
      'Lantern 901',
    ]);
    for (final line in [
      'Found',
      '3 fics',
      'Your server: 1 fic, all it has',
      'Archive of Our Own: 1 fic, all it has',
      'FanFiction.Net: 1 fic, all it has',
    ]) {
      await expectShown(tester, line);
    }
    // Each card says where it is.
    expect(
      onFound('Lantern 921', 'FanFiction.Net · Words: 41,250 · Chapters: 5'),
      findsOneWidget,
    );
    expect(
      onFound('Lantern 911', 'AO3 · Words: 41,250 · Chapters: 5/12'),
      findsOneWidget,
    );
    // In the order chosen: every place is asked for it.
    expect(find.text('Sort by'), findsOneWidget);
    expect(find.text('Newest update'), findsOneWidget);
  });

  testWidgets('the ticks are remembered, and one place stays ticked', (
    tester,
  ) async {
    phone.lister!.put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')]));
    await browse(tester);

    await press(tester, 'FFN');
    await press(tester, 'Your server');

    expect(await store.read(StoreKey.searchIn), 'ao3');
    // The last one ticked cannot be unticked.
    expect(tick(tester, 'AO3').onSelected, isNull);

    // (Each change of the ticks searches again, with no words yet.)
    phone.lister!.asked.clear();
    await search(tester, 'lantern', box: 'Search the sites');
    expect(phone.lister!.asked, [_ao3]);
    expect(await foundTitles(tester), ['Lantern 911']);

    // The app opened again.
    await browse(tester);
    // (Coming to Browse searches the sites too, once a moment has passed.)
    await tester.pump(const Duration(seconds: 1));
    expect(ticked(tester, 'AO3'), isTrue);
    expect(ticked(tester, 'Your server'), isFalse);
  });

  testWidgets('a site that lists nothing offers its own search; one that '
      'does not answer is asked again when the reader says', (tester) async {
    phone.lister!.put(_ffn, null);
    await browse(tester);
    await search(tester, 'lantern');

    await expectShown(
      tester,
      'Archive of Our Own listed nothing for this, or wants something first.',
    );
    await expectShown(tester, 'FanFiction.Net did not answer.');

    phone.lister!.put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await press(tester, 'Ask FanFiction.Net again');

    await expectShown(tester, 'FanFiction.Net: 1 fic, all it has');
    expect(await foundTitles(tester), contains('Lantern 921'));

    // The site's own search opens in the reader, to see what it says.
    await press(tester, 'Open Archive of Our Own’s search');
    expect(phone.site.history.last, _ao3);
  });

  testWidgets('a site that says it is being asked too often is said to, '
      'with when to try again; it is asked again when the reader says', (
    tester,
  ) async {
    phone.lister!.put(_ffn, const TooOften());
    await browse(tester);
    await search(tester, 'lantern');

    await expectShown(
      tester,
      'FanFiction.Net says it is being asked too often. Try again in a few '
      'minutes.',
    );

    phone.lister!.put(_ffn, listingOf([_lantern('ffn', '921', '2026-05-20')]));
    await press(tester, 'Ask FanFiction.Net again');

    await expectShown(tester, 'FanFiction.Net: 1 fic, all it has');
    expect(await foundTitles(tester), contains('Lantern 921'));
  });

  testWidgets('"Show more" asks for what can come next', (tester) async {
    final next = Uri.parse(
      'https://archiveofourown.org/works/search?page=2&q=lantern',
    );
    hoard.observe(_lantern('ao3', '901', '2026-01-01'));
    phone.lister!
      ..put(_ao3, listingOf([_lantern('ao3', '911', '2026-06-01')], next: next))
      ..put(next, listingOf([_lantern('ao3', '912', '2026-02-01')]))
      ..put(_ffn, listingOf([]));
    await browse(tester);
    await search(tester, 'lantern');

    // The catalogue's older fic waits: the next page of Archive of Our Own
    // may come before it.
    expect(await foundTitles(tester), ['Lantern 911']);
    await expectShown(tester, 'Archive of Our Own: 1 fic so far');

    await press(tester, 'Show more');

    expect(await foundTitles(tester), [
      'Lantern 911',
      'Lantern 912',
      'Lantern 901',
    ]);
    expect(find.text('Show more'), findsNothing);
  });

  testWidgets('in a browser the sites are not searched: there is nothing '
      'to tick', (tester) async {
    await browse(tester, onPhone: false);

    expect(find.text('Search in'), findsNothing);
    await search(tester, 'lantern', box: 'Search the catalogue');
    expect(find.text('Sort by'), findsOneWidget);
    expect(phone.lister!.asked, isEmpty);
  });
}
