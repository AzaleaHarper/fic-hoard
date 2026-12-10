// The way round every screen with Tab, in a wide window, where cards lie
// two side by side (`helpers/tab_round.dart`): Tab comes round, and it
// goes through the things of one card before those of the next. First,
// that the walk finds what it is there to find.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';
import 'helpers/screens.dart';
import 'helpers/tab_round.dart';

const _rainLeft =
    'Tab leaves a card and comes back to it: from "Open Rain" to '
    '"Open Whitby" (not of that card), and later to "More about Rain" (of '
    'that card again)';

const _whitbyLeft =
    'Tab leaves a card and comes back to it: from "Open Whitby" to '
    '"More about Rain" (not of that card), and later to "More about Whitby" '
    '(of that card again)';

void main() {
  Widget card(String name, {bool together = false}) {
    final inside = Card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(onPressed: () {}, child: Text('Open $name')),
          TextButton(onPressed: () {}, child: Text('More about $name')),
        ],
      ),
    );
    return Expanded(
      child: together ? FocusTraversalGroup(child: inside) : inside,
    );
  }

  Future<void> show(WidgetTester tester, Widget screen) async {
    useDevice('wide');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: screen)),
      ),
    );
  }

  testWidgets('a card that Tab leaves and comes back to is found: two '
      'cards side by side, gone through line by line; not when each is '
      'gone through whole, nor one above the other', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [card('Rain'), card('Whitby')],
      ),
    );
    expect(await wrongRoundWithTab(tester), const [_rainLeft, _whitbyLeft]);

    // Started inside a card, the walk finds the same and no more: the
    // card it started in is not one it came back to.
    await tester.tap(find.text('Open Whitby'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(await wrongRoundWithTab(tester), hasLength(2));

    await show(
      tester,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          card('Rain', together: true),
          card('Whitby', together: true),
        ],
      ),
    );
    expect(await wrongRoundWithTab(tester), isEmpty);

    await show(tester, Column(children: [card('Rain'), card('Whitby')]));
    expect(await wrongRoundWithTab(tester), isEmpty);
    // (Nor here, started inside the second card.)
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(await wrongRoundWithTab(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('Tab that does not come round is found; a screen with nothing '
      'to stop on has nothing said of it', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      Column(
        children: [
          for (final name in ['One', 'Two', 'Three', 'Four'])
            TextButton(onPressed: () {}, child: Text(name)),
        ],
      ),
    );

    expect(await wrongRoundWithTab(tester, atMost: 3), [
      'Tab does not come round to where it started: 3 stops in 3 presses',
    ]);
    expect(await wrongRoundWithTab(tester), isEmpty);

    await show(tester, const Text('Nothing to press here.'));
    expect(await wrongRoundWithTab(tester, atMost: 3), isEmpty);
    handle.dispose();
  });

  testWidgets('Tab that does not move on is found: the stop before it was '
      'in a list, which no longer builds it', (tester) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      // A button, and under it one long thing with a link at its far end.
      // Tab goes from the one to the other, the list is moved to show it,
      // and the button, far off now, is no longer built.
      ListView(
        children: [
          TextButton(onPressed: () {}, child: const Text('Go back')),
          Column(
            children: [
              const SizedBox(height: 4000),
              TextButton(onPressed: () {}, child: const Text('Write to us')),
            ],
          ),
        ],
      ),
    );

    expect(await wrongRoundWithTab(tester), [
      'Tab does not move on from "Write to us"',
    ]);
    handle.dispose();
  });

  for (final MapEntry(key: name, value: show) in screens.entries) {
    testWidgets('$name: Tab goes round it, and through a card’s things '
        'together (wide)', (tester) async {
      useDevice('wide');
      final handle = tester.ensureSemantics();

      await show(tester);
      expect(
        find.text(screenSays[name]!, findRichText: true),
        findsWidgets,
        reason: 'not the screen named "$name"',
      );

      expect(await wrongRoundWithTab(tester), isEmpty);
      handle.dispose();
    });
  }
}
