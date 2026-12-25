// How Browse's filters and order sit on every screen: the order beside how
// many were found, just above the list (above the count where both do not
// fit on a line), shown whole whichever is chosen; the reader's fandoms on
// one line; the filters, unfolded with
// things chosen in them, with nothing cut short, drawn over or off the
// edge, on a phone, a narrow phone, a wide window and in large print. In
// the letters a device has (`helpers/fonts.dart`): what fits is a matter
// of how wide words are.

import 'package:fic_hoard/domain/discover/on_the_sites.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/discover/found_card.dart';
import 'package:fic_hoard/presentation/shared/choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUpAll(useDeviceFonts);

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    stockCatalogue(hoard);
  });

  Future<void> browse(WidgetTester tester) =>
      pumpApp(tester, hoard: hoard, store: phone, location: '/discover/browse');

  void useScreen(WidgetTester tester, double width) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 914);
    addTearDown(tester.view.reset);
  }

  /// Unfolds the filters with a little of everything chosen, then looks
  /// down the whole of them.
  Future<void> chooseSome(WidgetTester tester) async {
    await openFilters(tester);
    await typeInto(
      tester,
      'Filter string',
      'fandom:"Avatar: The Last Airbender" rating:teen genre:hurt/comfort '
          'character:"Zuko (Avatar)" tag:"Slow Burn" -tag:angst '
          'category:gen words>10k complete:yes language:english',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  Future<List<String>> wrongDownTheFilters(WidgetTester tester) async {
    final wrong = <String>{};
    for (final part in [
      'Filter string',
      'Rating',
      'Genres',
      'Fandom',
      'Characters',
      'Relationships',
      'Tags to include',
      'Tags to leave out',
      'Categories (Archive of Our Own)',
      'Warnings to leave out (Archive of Our Own)',
      'Words',
      'Complete only',
      'Language',
      'Clear filters',
      'Sort by',
    ]) {
      await reveal(tester, find.text(part));
      wrong.addAll([for (final each in wrongOnScreen(tester)) '$part: $each']);
    }
    return wrong.toList();
  }

  Rect sortBox(WidgetTester tester) => tester.getRect(
    find.ancestor(
      of: find.text('Sort by'),
      matching: find.byWidgetPredicate((w) => w is Choice),
    ),
  );

  testWidgets('on a phone the order sits beside how many were found, just '
      'above the list, with the reader’s fandoms on one line above', (
    tester,
  ) async {
    useDevice('phone');
    await browse(tester);

    await reveal(tester, find.text('Sort by'));
    final sort = sortBox(tester);
    final count = tester.getRect(find.textContaining('unhoarded fic'));
    expect(count.left, lessThan(sort.left), reason: 'beside it, first');
    expect(count.bottom, greaterThan(sort.top), reason: 'on its line');
    expect(count.top, lessThan(sort.bottom), reason: 'on its line');
    expect(
      tester.getRect(find.byType(FoundCard).first).top,
      greaterThanOrEqualTo(sort.bottom),
    );
    final chips = find.byType(ActionChip);
    expect(chips, findsWidgets);
    expect(
      {
        for (final chip in chips.evaluate())
          tester.getRect(find.byWidget(chip.widget)).top,
      },
      hasLength(1),
      reason: 'the fandoms are one line',
    );
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('"Hoard it" is in one place on every card: under what the '
      'card says of the fic, at the edge its words begin at, whether the '
      'title takes one line or three', (tester) async {
    hoard.observe(treatise);
    useDevice('phone');
    await browse(tester);

    const long =
        'An Unreasonably Thorough Treatise on the Care and Feeding of One '
        '(1) Reluctant Dark Lord, with Appendices';
    final places = <String, (double, bool)>{};
    for (final title in [long, 'Elsewhere']) {
      await reveal(tester, onFound(title, 'Hoard it'));
      final button = tester.getRect(
        find.ancestor(
          of: onFound(title, 'Hoard it'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      final card = tester.getRect(foundCardOf(title));
      final details = tester.getRect(
        find.descendant(
          of: foundCardOf(title),
          matching: find.textContaining(RegExp('^Show details')),
        ),
      );
      final name = tester.getRect(find.text(title));
      places[title] = (button.left - card.left, button.top >= details.bottom);
      expect(button.top, greaterThan(name.bottom), reason: title);
      // (Nothing of the card is under it: it is the card's last line.)
      expect(card.bottom - button.bottom, lessThan(40), reason: title);
    }
    expect(
      tester.getSize(find.text('Elsewhere')).height,
      lessThan(40),
      reason: 'a title of one line',
    );
    await reveal(tester, find.text(long));
    expect(
      tester.getSize(find.text(long)).height,
      greaterThan(60),
      reason: 'a title of several lines',
    );
    expect(places[long], places['Elsewhere']);
    expect(places[long]!.$2, isTrue, reason: 'under what the card says');
    expect(wrongOnScreen(tester), isEmpty);
  });

  // (A search of the sites: how many were found is a line that opens what
  // each place said, with an arrow at its end.)
  testWidgets('on a phone that searches the sites, the one line that says '
      'how many fics came sits beside the order too, and what it opens is '
      'under both, over the list', (tester) async {
    useDevice('phone');
    final sites = FakePhone()..lister = FakeLister();
    sites.lister!.put(
      siteListing('ao3', 'lantern'),
      listingOf([fic(id: '911', title: 'Lantern 911')]),
    );
    await pumpApp(
      tester,
      hoard: hoard,
      store: phone,
      location: '/discover/browse',
      reader: sites.reader,
    );
    await typeInto(tester, 'Search your server and the sites', 'lantern');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await reveal(tester, find.text('Sort by'));
    final sort = sortBox(tester);
    final line = tester.getRect(sitesLine());
    expect(line.left, lessThan(sort.left), reason: 'beside it, first');
    expect(line.bottom, greaterThan(sort.top), reason: 'on its line');
    expect(line.top, lessThan(sort.bottom), reason: 'on its line');
    expect(line.height, greaterThanOrEqualTo(48), reason: 'for a finger');
    expect(wrongOnScreen(tester), isEmpty);

    await openSites(tester);

    final said = tester.getRect(find.textContaining('Archive of Our Own'));
    expect(said.top, greaterThanOrEqualTo(sortBox(tester).bottom));
    expect(
      said.bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(FoundCard).first).top),
    );
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('with a long order chosen, or large print, the order goes '
      'above the count, whole', (tester) async {
    useDevice('phone');
    await browse(tester);

    await choose(tester, 'Sort by', 'Most commented (comments, reviews)');

    final sort = sortBox(tester);
    final count = tester.getRect(find.textContaining('unhoarded fic'));
    expect(count.top, greaterThanOrEqualTo(sort.bottom));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('on a phone every order is shown whole when chosen', (
    tester,
  ) async {
    useDevice('phone');
    await browse(tester);

    for (final order in [
      'Longest first',
      'Shortest first',
      'Title, A to Z',
      'Newest update',
    ]) {
      await choose(tester, 'Sort by', order);
      expect(wrongOnScreen(tester), isEmpty, reason: order);
    }
  });

  for (final (name, set) in <(String, void Function(WidgetTester))>[
    ('on a phone', (_) => useDevice('phone')),
    ('on a narrow phone', (tester) => useScreen(tester, 320)),
    ('in a wide window', (_) => useDevice('wide')),
  ]) {
    testWidgets('$name the filters, with things chosen, are whole and in '
        'their places', (tester) async {
      set(tester);
      await browse(tester);
      await chooseSome(tester);

      expect(await wrongDownTheFilters(tester), isEmpty);
    });
  }

  testWidgets('with large print too', (tester) async {
    useDevice('phone');
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await browse(tester);
    await chooseSome(tester);

    expect(await wrongDownTheFilters(tester), isEmpty);
  });
}
