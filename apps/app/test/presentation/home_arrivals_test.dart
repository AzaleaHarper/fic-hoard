// News of a fic that comes while its reader is part-way down Home: Home
// keeps still, as the hoard does, and a line over it shows the news when
// asked.

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  Map<String, Rect> cardsOnScreen(WidgetTester tester) => {
    for (final card in find.byType(FicCard).evaluate())
      (card.widget as FicCard).entry.work.title: tester.getRect(
        find.byWidget(card.widget),
      ),
  };

  final line = find.text('News of 1 fic:');

  testWidgets('no card moves, a line says there is news of one fic, and '
      '"Show" brings it in at the top', (tester) async {
    final handle = tester.ensureSemantics();
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, cardOf('Three Rooms'));
    expect(scrolledTo(tester), greaterThan(0));
    final before = cardsOnScreen(tester);

    hoard.observe({
      ...paperBoats,
      'chaptersPosted': (paperBoats['chaptersPosted'] as int) + 1,
      'updatedAt': '2026-06-14',
    });
    await lookAwayAndBack(tester, hoard);

    expect(cardsOnScreen(tester), before);
    expect(line, findsOneWidget);
    final show = find.widgetWithText(TextButton, 'Show');
    expect(
      tester.getSemantics(show),
      isSemantics(label: 'Show the news of 1 fic', isButton: true),
    );
    expect(wrongOnScreen(tester), isEmpty);

    await pressOn(tester, show);

    expect(line, findsNothing);
    expect(scrolledTo(tester), 0);
    await reveal(tester, onCard('Paper Boats', 'Mark as seen'));
    handle.dispose();
  });

  testWidgets('gone to another place and back, Home has it all', (
    tester,
  ) async {
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone);
    await reveal(tester, cardOf('Three Rooms'));
    hoard.observe({
      ...paperBoats,
      'chaptersPosted': (paperBoats['chaptersPosted'] as int) + 1,
      'updatedAt': '2026-06-14',
    });
    await lookAwayAndBack(tester, hoard);
    expect(line, findsOneWidget);

    await pressOn(tester, placeCalled('Account'));
    await pressOn(tester, placeCalled('Home'));

    expect(line, findsNothing);
  });
}
