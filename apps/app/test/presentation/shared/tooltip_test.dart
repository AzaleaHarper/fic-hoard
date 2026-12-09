// What comes up over something pointed at (what a square means, a date in
// full) can be read under a magnifier: it stays while the pointer is on
// it, and does not go the moment the pointer leaves what it is about.

import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/gestures.dart';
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
  }
}
