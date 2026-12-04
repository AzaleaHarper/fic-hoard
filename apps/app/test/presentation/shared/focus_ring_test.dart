import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/contrast.dart';
import 'package:fic_hoard/presentation/shared/focus_ring.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The ring round what the keyboard is on shows against whatever that is
/// drawn on: 3:1 or more, as the guidelines ask of it.
void main() {
  setUp(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional,
  );
  tearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );

  Future<void> show(WidgetTester tester, ThemeData theme, Widget on) =>
      tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) => FocusRing(child: child!),
          home: Scaffold(body: Center(child: on)),
        ),
      );

  FocusRingState ring(WidgetTester tester) =>
      tester.state<FocusRingState>(find.byType(FocusRing));

  Future<void> onButton(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ring(tester).at, isNotNull, reason: 'a ring is drawn');
  }

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    testWidgets('$name: on the page, on the app’s dark bar and on a '
        'message along the bottom', (tester) async {
      final colors = theme.extension<HoardColors>()!;
      Widget button() => TextButton(onPressed: () {}, child: const Text('Go'));
      for (final ground in [
        null,
        colors.brand,
        const Color(0xFF7A1A14), // a message that something went wrong
      ]) {
        await show(
          tester,
          theme,
          ground == null ? button() : Material(color: ground, child: button()),
        );
        await onButton(tester);
        final drawnOn = ring(tester).ground!;
        expect(
          contrast(ring(tester).colour, drawnOn),
          greaterThanOrEqualTo(3),
          reason: 'on $drawnOn',
        );
      }
    });
  }

  testWidgets('on a message that says something went wrong, with its '
      'button', (tester) async {
    await show(
      tester,
      AppTheme.light(),
      Builder(
        builder: (context) => TextButton(
          onPressed: () => say(
            ScaffoldMessenger.of(context),
            'That did not work.',
            bad: true,
            hide: 'Hide this message',
          ),
          child: const Text('Try'),
        ),
      ),
    );
    await tester.tap(find.text('Try'));
    await tester.pumpAndSettle();
    final hide = find.text('Hide this message');
    Focus.of(tester.element(hide)).requestFocus();
    await tester.pumpAndSettle();

    expect(ring(tester).at, isNotNull);
    expect(
      contrast(ring(tester).colour, ring(tester).ground!),
      greaterThanOrEqualTo(3),
    );
  });
}
