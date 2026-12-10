// Saving Browse's search to come back to: the button, the dialog, the
// searches saved and the one shown among them, going back to one (its
// words in the box, its filters, its order, the address), forgetting one
// after a question, and none of it outliving a sign-out.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/discover/discover_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    stockCatalogue(hoard);
  });

  Future<void> open(WidgetTester tester) async {
    useDevice('phone');
    await pumpApp(
      tester,
      hoard: hoard,
      store: phone,
      location: '/discover/browse',
    );
  }

  String inTheBox(WidgetTester tester) =>
      typingIn(tester, 'Search the catalogue').textEditingValue.text;

  Future<void> search(WidgetTester tester, String words) async {
    await typeInto(tester, 'Search the catalogue', words);
    await tester.pump(searchPause);
    await tester.pumpAndSettle();
  }

  // Saves the search shown under [name] (none: the name offered).
  Future<void> save(WidgetTester tester, [String? name]) async {
    await press(tester, 'Save this search');
    if (name != null) {
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        name,
      );
    }
    await pressOn(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Save'),
      ),
    );
  }

  // (Scrolled to first: the screen builds only what is near what is shown.)
  Future<bool> chosen(WidgetTester tester, String name) async {
    await reveal(tester, find.text(name));
    return tester
        .widget<ChoiceChip>(
          find.ancestor(of: find.text(name), matching: find.byType(ChoiceChip)),
        )
        .selected;
  }

  testWidgets('nothing searched and nothing saved: nothing is said of saved '
      'searches', (tester) async {
    await open(tester);
    expect(find.text('Save this search'), findsNothing);
    expect(find.text('Saved searches'), findsNothing);
  });

  testWidgets('a search saved is shown among the saved searches, chosen, '
      'under the name given; the dialog offers what it asks for as its '
      'name, and says where it is kept', (tester) async {
    await open(tester);
    await search(tester, 'slow burn');

    await press(tester, 'Save this search');
    expect(find.text('Kept on this device until you sign out.'), findsOne);
    final offered = tester.widget<TextField>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
    );
    expect(offered.controller!.text, 'slow burn');
    await press(tester, 'Cancel');
    expect(find.text('Saved searches'), findsNothing);

    await save(tester, 'Slow burns');

    expect(find.text('Saved as “Slow burns”.'), findsOne);
    expect(find.text('Saved searches'), findsOne);
    expect(await chosen(tester, 'Slow burns'), isTrue);
    expect(find.text('Save this search'), findsNothing);
    expect(find.text('Forget this saved search'), findsOne);
    expect(await phone.read(StoreKey.savedSearches), contains('Slow burns'));
  });

  testWidgets('one pressed is searched again: its words in the box, its '
      'filters, its order, and the address', (tester) async {
    await open(tester);
    await openFilters(tester);
    await press(tester, 'Complete only');
    await choose(tester, 'Sort by', 'Title, A to Z');
    await search(tester, 'rain');
    await save(tester, 'Rain, finished');

    await search(tester, 'kites');
    await choose(tester, 'Sort by', 'Newest update');
    await press(tester, 'Complete only');
    expect(await chosen(tester, 'Rain, finished'), isFalse);
    expect(find.text('Save this search'), findsOne);

    await press(tester, 'Rain, finished');

    expect(inTheBox(tester), 'rain');
    await expectShown(tester, 'Filters (1 chosen)');
    await expectShown(tester, 'Title, A to Z');
    expect(await chosen(tester, 'Rain, finished'), isTrue);
    expect(
      addressOf(tester),
      '/discover/browse?q=rain&f=complete%3Ayes&sort=title',
    );
    expect(await foundTitles(tester), ['A Study in Rain']);
  });

  testWidgets('saved under a name kept already, the dialog says so, and the '
      'new one takes the old one’s place', (tester) async {
    await open(tester);
    await search(tester, 'rain');
    await save(tester, 'Mine');
    await search(tester, 'kites');

    await press(tester, 'Save this search');
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'mine',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Takes the place of the saved search of that name.'),
      findsOne,
    );
    await pressOn(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Save'),
      ),
    );

    expect(find.text('Mine'), findsNothing);
    expect(await chosen(tester, 'mine'), isTrue);
  });

  testWidgets('forgotten only after a question, which can be said no to; '
      'what it searched for stays shown', (tester) async {
    await open(tester);
    await search(tester, 'rain');
    await save(tester, 'Rain');

    await press(tester, 'Forget this saved search');
    expect(
      find.text(
        'Forget the saved search “Rain”? What it searches for stays as it '
        'is.',
      ),
      findsOne,
    );
    await press(tester, 'Cancel');
    expect(await chosen(tester, 'Rain'), isTrue);

    await press(tester, 'Forget this saved search');
    await pressOn(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Forget'),
      ),
    );

    expect(find.text('“Rain” is forgotten.'), findsOne);
    expect(find.text('Saved searches'), findsNothing);
    expect(find.text('Save this search'), findsOne);
    expect(inTheBox(tester), 'rain');
    expect(await phone.read(StoreKey.savedSearches), isNull);
  });

  testWidgets('the searches saved do not outlive signing out: whoever signs '
      'in next on this device finds none', (tester) async {
    await open(tester);
    await search(tester, 'rain');
    await save(tester, 'Rain');
    await pressOn(tester, placeCalled('Account'));
    await press(tester, 'Sign out');

    expect(await phone.read(StoreKey.savedSearches), isNull);
    await typeInto(tester, 'Username', 'reader');
    await typeInto(tester, 'Password', 'correct horse battery');
    await press(tester, 'Sign in');
    await pressOn(tester, placeCalled('Discover'));
    await press(tester, 'Browse');

    expect(find.text('Saved searches'), findsNothing);
    expect(find.text('Rain'), findsNothing);
  });
}
