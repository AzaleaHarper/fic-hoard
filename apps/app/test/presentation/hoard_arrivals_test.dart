// A fic that comes into the hoard from somewhere else (hoarded on another
// device, or by the browser script) while its reader is part-way down the
// list: everything on the screen jumped down one card, and on a wide
// screen every card changed column. Now the list does not move, and a
// line over it says that a fic has arrived and shows it when asked.

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:flutter/services.dart';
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
    phone = await wellStockedPhone(hoard);
  });

  /// A fic called [title] is hoarded somewhere else, and the reader looks
  /// away from the app and back.
  Future<void> arrives(WidgetTester tester, String title) async {
    await hoardElsewhere(hoard, phone, title);
    await lookAwayAndBack(tester, hoard);
  }

  /// Where on the screen each card that is built is, by its fic's title.
  Map<String, Rect> cardsOnScreen(WidgetTester tester) => {
    for (final card in find.byType(FicCard).evaluate())
      (card.widget as FicCard).entry.work.title: tester.getRect(
        find.byWidget(card.widget),
      ),
  };

  final line = find.text('1 new fic:');
  final show = find.widgetWithText(TextButton, 'Show');

  for (final device in devices.keys) {
    testWidgets('part-way down the hoard, a fic that arrives does not move '
        'the list: every card is where it was, and a line over the list says '
        '"1 new fic:", with "Show" ($device)', (tester) async {
      final handle = tester.ensureSemantics();
      useDevice(device);
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
      await reveal(tester, cardOf('Three Rooms'));
      expect(scrolledTo(tester), greaterThan(0));
      final before = cardsOnScreen(tester);
      expect(before.length, greaterThan(2));

      await arrives(tester, 'Hoarded Elsewhere');

      expect(cardsOnScreen(tester), before);
      expect(find.text('Hoarded Elsewhere'), findsNothing);
      expect(line, findsOneWidget);
      // The line is over the list, not in it: under the bar along the top,
      // as wide as the list, and no card under it.
      final list = tester.getRect(find.byType(Scrollable).first);
      expect(tester.getRect(line).bottom, lessThanOrEqualTo(list.top));
      // Said to a screen reader as it comes, and what is pressed says what
      // it shows: down a screen there is more than one "Show".
      expect(
        tester.getSemantics(line),
        isSemantics(label: '1 new fic:', isLiveRegion: true),
      );
      expect(
        tester.getSemantics(show),
        isSemantics(
          label: 'Show the new fic',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
        ),
      );
      expect(wrongOnScreen(tester), isEmpty);
      handle.dispose();
    });

    testWidgets('"Show" brings in what has arrived, first of the hoard, and '
        'goes to the top of the list where it is; the line is gone '
        '($device)', (tester) async {
      useDevice(device);
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
      await reveal(tester, cardOf('Three Rooms'));
      await arrives(tester, 'Hoarded Elsewhere');
      await arrives(tester, 'Hoarded Elsewhere, Later');
      expect(find.text('2 new fics:'), findsOneWidget);
      expect(
        tester.getSemantics(show),
        isSemantics(label: 'Show the 2 new fics'),
      );

      await pressOn(tester, show);

      expect(scrolledTo(tester), 0);
      expect(cardTitles(tester).take(2), [
        'Hoarded Elsewhere, Later',
        'Hoarded Elsewhere',
      ]);
      expect(find.textContaining('new fic'), findsNothing);
      expect(wrongOnScreen(tester), isEmpty);
    });
  }

  testWidgets('at the top of the hoard a fic that arrives comes in at once, '
      'first of the list, and no line says so', (tester) async {
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    expect(scrolledTo(tester), 0);

    await arrives(tester, 'Hoarded Elsewhere');

    expect(cardTitles(tester).first, 'Hoarded Elsewhere');
    expect(find.textContaining('new fic'), findsNothing);
  });

  testWidgets('scrolled back to the top by hand, the line is still there '
      'until it is pressed: the list catches up when it is asked to', (
    tester,
  ) async {
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await reveal(tester, cardOf('Three Rooms'));
    await arrives(tester, 'Hoarded Elsewhere');

    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();

    expect(line, findsOneWidget);
    expect(find.text('Hoarded Elsewhere'), findsNothing);
    // (The list starts under the line: its heading is not behind it.)
    expect(
      tester.getRect(find.text('Your hoard')).top,
      greaterThanOrEqualTo(tester.getRect(line).bottom),
    );
  });

  testWidgets('going to another place and back to the hoard shows what has '
      'arrived: a place gone to is at its top, with all of it', (tester) async {
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await reveal(tester, cardOf('Three Rooms'));
    await arrives(tester, 'Hoarded Elsewhere');
    expect(line, findsOneWidget);

    await press(tester, 'Account');
    await press(tester, 'Hoard');

    expect(scrolledTo(tester), 0);
    expect(find.textContaining('new fic'), findsNothing);
    expect(cardTitles(tester).first, 'Hoarded Elsewhere');
  });

  testWidgets('pressing the place that is open, Hoard, goes to its top with '
      'what has arrived', (tester) async {
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await reveal(tester, cardOf('Three Rooms'));
    await arrives(tester, 'Hoarded Elsewhere');

    await press(tester, 'Hoard');

    expect(scrolledTo(tester), 0);
    expect(find.textContaining('new fic'), findsNothing);
    expect(cardTitles(tester).first, 'Hoarded Elsewhere');
  });

  testWidgets('a fic the reader hoards themselves, with "Hoard a fic", does '
      'not wait: they asked for it', (tester) async {
    useDevice('phone');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await reveal(tester, cardOf('Three Rooms'));

    await press(tester, 'Hoard a fic');
    await typeInto(
      tester,
      'Link to the fic',
      'https://archiveofourown.org/works/424242',
    );
    await press(tester, 'Hoard it');

    expect(find.text('Hoarded: To read.'), findsOneWidget);
    expect(find.textContaining('new fic'), findsNothing);
    // It is the first of the hoard (known by its link alone, it has no
    // title yet).
    tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(cardTitles(tester).first, '');
  });

  testWidgets('the keyboard reaches "Show" before the list, and Enter '
      'presses it', (tester) async {
    useDevice('wide');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await reveal(tester, cardOf('Three Rooms'));
    await arrives(tester, 'Hoarded Elsewhere');

    Focus.of(
      tester.element(find.descendant(of: show, matching: find.text('Show'))),
    ).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(scrolledTo(tester), 0);
    expect(cardTitles(tester).first, 'Hoarded Elsewhere');
    // The button is gone, and the keyboard is not left on nothing: it is
    // on something of the screen (the nearest thing to where it was).
    expect(FocusManager.instance.primaryFocus, isNot(isA<FocusScopeNode>()));
  });
}
