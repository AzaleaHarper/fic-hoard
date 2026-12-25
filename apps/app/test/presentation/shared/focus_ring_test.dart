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
          ground == null
              ? button()
              : Material(
                  color: ground,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: button(),
                  ),
                ),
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

  // (Round a green button the ring was white on the light page: it was set
  // against the button's own green, on which it does not lie.)
  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    testWidgets('$name: round a button filled with a colour, and round a chip '
        'that is chosen, it shows on the page they are on', (tester) async {
      for (final thing in [
        FilledButton(onPressed: () {}, child: const Text('Hoard it')),
        FilledButton.tonal(onPressed: () {}, child: const Text('Undo')),
        FilterChip(
          label: const Text('Reading'),
          selected: true,
          onSelected: (_) {},
        ),
      ]) {
        await show(tester, theme, thing);
        await onButton(tester);
        expect(ring(tester).ground, theme.scaffoldBackgroundColor);
        expect(
          contrast(ring(tester).colour, theme.scaffoldBackgroundColor),
          greaterThanOrEqualTo(3),
          reason: '$thing',
        );
      }
    });
  }

  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    testWidgets('$name: a box to type into shows one sign of the keyboard, '
        'its own edge in the theme’s colour, and no ring inside it', (
      tester,
    ) async {
      await show(
        tester,
        theme,
        const SizedBox(
          width: 240,
          child: TextField(decoration: InputDecoration(labelText: 'Name')),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();

      expect(
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<EditableText>(),
        isNotNull,
        reason: 'the keyboard is in the box',
      );
      expect(ring(tester).at, isNull, reason: 'no ring inside the edge');
      expect(
        find.byType(InputDecorator),
        _paintsAnEdgeIn(theme.colorScheme.primary),
        reason: 'the box’s own edge, in the theme’s colour',
      );
    });
  }

  testWidgets('a box that says what was typed is wrong keeps the ring: its '
      'edge is in the colour of a problem, with the keyboard in it or not', (
    tester,
  ) async {
    final theme = AppTheme.light();
    await show(
      tester,
      theme,
      const SizedBox(
        width: 240,
        child: TextField(
          decoration: InputDecoration(
            labelText: 'New password',
            errorText: 'Too short.',
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();

    expect(ring(tester).at, isNotNull);
    expect(
      find.byType(InputDecorator),
      isNot(_paintsAnEdgeIn(theme.colorScheme.primary)),
    );
    expect(
      find.byType(InputDecorator),
      _paintsAnEdgeIn(theme.colorScheme.error),
    );
  });

  testWidgets('a box that only shows something, with no edge of its own, '
      'keeps the ring: it has no other sign', (tester) async {
    await show(
      tester,
      AppTheme.light(),
      const SizedBox(
        width: 240,
        child: TextField(
          readOnly: true,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide.none),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();

    expect(ring(tester).at, isNotNull);
    expect(
      find.byType(InputDecorator),
      isNot(_paintsAnEdgeIn(AppTheme.light().colorScheme.primary)),
    );
  });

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

/// Matches what draws a line, as an edge is drawn, in [colour]: a stroke
/// of some width in it.
PaintPattern _paintsAnEdgeIn(Color colour) =>
    paints..something((method, arguments) {
      final paint = arguments.whereType<Paint>().firstOrNull;
      return paint != null &&
          paint.style == PaintingStyle.stroke &&
          paint.strokeWidth > 0 &&
          paint.color.toARGB32() == colour.toARGB32();
    });
