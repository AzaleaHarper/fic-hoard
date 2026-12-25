import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/clear_of_notice.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// A notice along the bottom ("Moved to Finished.") does not lie over what
/// the keyboard is on.
void main() {
  setUp(() => useDevice('phone'));
  tearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );

  /// A place of twenty buttons, each of which says something.
  Future<void> show(WidgetTester tester, {bool keyboard = true}) async {
    FocusManager.instance.highlightStrategy = keyboard
        ? FocusHighlightStrategy.alwaysTraditional
        : FocusHighlightStrategy.alwaysTouch;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => ClearOfNotice(child: child!),
        home: Scaffold(
          body: Builder(
            builder: (context) => PlaceBody(
              children: [
                for (var at = 1; at <= 20; at++)
                  SizedBox(
                    key: ValueKey(at),
                    height: 80,
                    child: TextButton(
                      onPressed: () =>
                          say(ScaffoldMessenger.of(context), 'Moved.'),
                      child: Text('Move $at'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder button(int at) => find.widgetWithText(TextButton, 'Move $at');
  Rect notice(WidgetTester tester) => tester.getRect(
    find
        .ancestor(of: find.text('Moved.'), matching: find.byType(Material))
        .first,
  );
  ScrollPosition list(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable).first).position;

  Future<void> pressWithKey(WidgetTester tester, int at) async {
    Focus.of(tester.element(find.text('Move $at'))).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    // (It comes up, then what is under it is moved: short of the four
    // seconds after which it goes.)
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(find.text('Moved.'), findsOneWidget);
  }

  testWidgets('a button near the bottom, pressed with a key, is scrolled up '
      'from under it', (tester) async {
    await show(tester);
    final before = tester.getRect(button(11));
    expect(before.bottom, greaterThan(914 - 80));

    await pressWithKey(tester, 11);

    expect(before.overlaps(notice(tester)), isTrue, reason: 'it would be');
    expect(
      tester.getRect(button(11)).bottom,
      lessThanOrEqualTo(notice(tester).top),
    );
  });

  testWidgets('the last of the list, too: the list has room under it while '
      'the notice shows, and no longer', (tester) async {
    await show(tester);
    list(tester).jumpTo(list(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    final long = list(tester).maxScrollExtent;

    await pressWithKey(tester, 20);

    expect(
      tester.getRect(button(20)).bottom,
      lessThanOrEqualTo(notice(tester).top),
    );
    expect(list(tester).maxScrollExtent, greaterThan(long));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Moved.'), findsNothing);
    expect(list(tester).maxScrollExtent, long);
  });

  testWidgets('walked on to while it shows, the next one down is brought '
      'clear of it as well', (tester) async {
    await show(tester);
    await pressWithKey(tester, 9);

    for (var at = 10; at <= 12; at++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.getRect(button(at)).bottom,
        lessThanOrEqualTo(notice(tester).top),
        reason: 'Move $at',
      );
    }
  });

  testWidgets('one that it does not cover stays where it is', (tester) async {
    await show(tester);
    final before = tester.getRect(button(3));
    await pressWithKey(tester, 3);
    expect(tester.getRect(button(3)), before);
  });

  testWidgets('under a finger nothing moves', (tester) async {
    await show(tester, keyboard: false);
    final before = tester.getRect(button(11));
    final long = list(tester).maxScrollExtent;

    await tester.tap(button(11));
    for (var frame = 0; frame < 60; frame++) {
      await tester.pump(const Duration(milliseconds: 25));
    }

    expect(find.text('Moved.'), findsOneWidget);
    expect(tester.getRect(button(11)), before);
    expect(list(tester).maxScrollExtent, long);
  });
}
