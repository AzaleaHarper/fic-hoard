// How Browse's filters and order sit on every screen: the order under the
// filters, shown whole whichever is chosen; the filters, unfolded with
// things chosen in them, with nothing cut short, drawn over or off the
// edge, on a phone, a narrow phone, a wide window and in large print. In
// the letters a device has (`helpers/fonts.dart`): what fits is a matter
// of how wide words are.

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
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
