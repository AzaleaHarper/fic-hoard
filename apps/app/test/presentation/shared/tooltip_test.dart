// What comes up over something pointed at (what a square means, a date in
// full) can be read under a magnifier: it stays while the pointer is on
// it, and does not go the moment the pointer leaves what it is about.
// And it comes up for the keyboard too: someone who goes through a screen
// with Tab is told what a button with only a picture on it is for.

import 'package:fic_hoard/presentation/shared/focus_tip.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    testWidgets('pointed at, it stays while the pointer is on its words, '
        'and goes a moment after the pointer has left ($name)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Center(
              child: Tooltip(
                message: 'Creator chose not to use archive warnings',
                child: Text('?'),
              ),
            ),
          ),
        ),
      );
      final words = find.text('Creator chose not to use archive warnings');
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);

      await mouse.moveTo(tester.getCenter(find.text('?')));
      await tester.pumpAndSettle();
      expect(words, findsOneWidget);

      // Onto the words themselves, and still there long after it would
      // have gone had it gone when the pointer left the "?".
      await mouse.moveTo(tester.getCenter(words));
      await tester.pump(const Duration(seconds: 3));
      expect(words, findsOneWidget);

      // Away from both: there a moment more, then gone.
      await mouse.moveTo(Offset.zero);
      await tester.pump(const Duration(milliseconds: 300));
      expect(words, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(words, findsNothing);
    });

    group('with a keyboard ($name)', () {
      Future<void> show(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) => FocusTip(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                IconButton(
                  tooltip: 'Clear the fandom',
                  icon: const Icon(Icons.close),
                  onPressed: () {},
                ),
                IconButton(
                  tooltip: 'Three stars',
                  icon: const Icon(Icons.star),
                  onPressed: () {},
                ),
                TextButton(onPressed: () {}, child: const Text('Next')),
              ],
            ),
          ),
        ),
      );

      Future<void> tab(WidgetTester tester) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }

      final first = find.text('Clear the fandom');
      final second = find.text('Three stars');

      testWidgets('reached with Tab, a button with only a picture on it '
          'says what it is for; the next one says its own, and a button '
          'with words on it nothing more', (tester) async {
        await show(tester);
        expect(first, findsNothing);

        await tab(tester);
        expect(first, findsOneWidget);
        expect(second, findsNothing);

        await tab(tester);
        expect(first, findsNothing);
        expect(second, findsOneWidget);

        await tab(tester);
        expect(first, findsNothing);
        expect(second, findsNothing);
      });

      // In a browser the keyboard was lost to someone who did this: what
      // came back while still going had the whole page moved.
      testWidgets('back on a button just left, its words have gone before '
          'they come up again, and no two are ever up at once', (tester) async {
        await show(tester);
        await tab(tester);
        final seen = <(int, int)>[];
        Future<void> look(int frames) async {
          for (var i = 0; i < frames; i++) {
            await tester.pump(const Duration(milliseconds: 10));
            seen.add((first.evaluate().length, second.evaluate().length));
          }
        }

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await look(4);
        // (On its way out, and not gone yet.)
        expect(seen.last, (1, 0));
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
        await look(30);

        expect(seen, contains((0, 0)));
        expect(seen, isNot(contains((1, 1))));
        expect(seen.last, (1, 0));
        await tester.pumpAndSettle();
        expect(first, findsOneWidget);
      });

      testWidgets('it stays up as long as the keyboard is on the button: '
          'there is no hurry to read it', (tester) async {
        await show(tester);

        await tab(tester);
        await tester.pump(const Duration(seconds: 30));

        expect(first, findsOneWidget);
      });

      testWidgets('Escape takes the words away and leaves the keyboard '
          'where it is', (tester) async {
        await show(tester);
        await tab(tester);
        final on = FocusManager.instance.primaryFocus;

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(first, findsNothing);
        expect(FocusManager.instance.primaryFocus, on);
        // (And the next button still says its own.)
        await tab(tester);
        expect(second, findsOneWidget);
      });

      testWidgets('touched, a button does not put its words up for having '
          'been pressed', (tester) async {
        await show(tester);

        await tester.tap(find.byType(IconButton).first);
        await tester.pumpAndSettle();

        expect(first, findsNothing);
      });

      testWidgets('a finger taking over takes the words away', (tester) async {
        await show(tester);
        await tab(tester);
        expect(first, findsOneWidget);

        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(first, findsNothing);
        expect(second, findsNothing);
      });

      testWidgets('put on a button by the app, and not walked there, the '
          'keyboard gets no words: Escape is free for what it does there', (
        tester,
      ) async {
        await show(tester);
        // (Any key: the keyboard is in use, and a ring shows where it is.)
        await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
        await tester.pumpAndSettle();

        Focus.of(tester.element(find.byIcon(Icons.close))).requestFocus();
        await tester.pumpAndSettle();

        expect(
          FocusManager.instance.highlightMode,
          FocusHighlightMode.traditional,
        );
        expect(first, findsNothing);
      });

      testWidgets('a key pressed after a button was touched does not put '
          'the button’s words up', (tester) async {
        await show(tester);
        await tester.tap(find.byType(IconButton).first);
        await tester.pumpAndSettle();

        await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
        await tester.pumpAndSettle();

        expect(first, findsNothing);
      });

      testWidgets('walked to with an arrow, as with Tab', (tester) async {
        await show(tester);
        await tab(tester);
        expect(first, findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();

        expect(first, findsNothing);
        expect(second, findsOneWidget);
      });

      testWidgets('a button that goes from the screen while its words are '
          'up takes them with it', (tester) async {
        await show(tester);
        await tab(tester);
        expect(first, findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) => FocusTip(child: child!),
            home: const Scaffold(body: Text('Nothing to press')),
          ),
        );
        await tester.pumpAndSettle();

        expect(first, findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  }
}
