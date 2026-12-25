import 'package:fic_hoard/presentation/shared/fold.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/told.dart';

/// A part of a screen that opens and closes under a line of its own.
void main() {
  // (A page is a list and a fold is one thing in it, as in the app: what
  // is only said in a list's row is told as the name of that row.)
  Future<void> show(
    WidgetTester tester, {
    required bool open,
    ValueChanged<bool>? onChanged,
    String? said,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: ListView(
          children: [
            Fold(
              title: 'What steers your suggestions',
              said: said,
              open: open,
              onChanged: onChanged ?? (_) {},
              children: [
                const Text('It only affects what you are shown.'),
                const TextField(
                  autofillHints: null,
                  decoration: InputDecoration(labelText: 'Never suggest'),
                ),
                OutlinedButton(onPressed: () {}, child: const Text('Save')),
                const Text('A Study in Rain'),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('what is in a fold is told to a screen reader piece by piece, '
      'after the line that opens it; a lone box in it is a box by its own '
      'name, and not the whole fold with every word in it as its name', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await show(tester, open: true);

    expect(told(tester), [
      // (How a fold says it is open is the framework's, and the phone's.)
      'Expanded',
      'What steers your suggestions',
      'It only affects what you are shown.',
      'Never suggest (box)',
      'Save',
      'A Study in Rain',
    ]);
    expect(wrongOnScreen(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('it starts as it is told to, opens and closes by its line, '
      'and says which way it went', (tester) async {
    final went = <bool>[];
    await show(tester, open: false, onChanged: went.add);
    expect(find.text('A Study in Rain'), findsNothing);

    await tester.tap(find.text('What steers your suggestions'));
    await tester.pumpAndSettle();
    expect(find.text('A Study in Rain'), findsOneWidget);

    await tester.tap(find.text('What steers your suggestions'));
    await tester.pumpAndSettle();
    expect(find.text('A Study in Rain'), findsNothing);
    expect(went, [true, false]);
  });

  testWidgets('its line is written by the fold, quiet, the same for every '
      'fold: no screen sets its own', (tester) async {
    await show(tester, open: false);

    final line = tester.widget<Text>(find.text('What steers your suggestions'));
    final context = tester.element(find.byType(Fold));
    expect(line.style?.color, HoardColors.of(context).muted);
    expect(
      line.style?.fontWeight,
      Theme.of(context).textTheme.bodyMedium?.fontWeight,
    );
    expect(
      line.style?.fontSize,
      Theme.of(context).textTheme.bodyMedium?.fontSize,
    );
  });

  testWidgets('a line that is one of many down a list is told to a screen '
      'reader with what it belongs to', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, open: false, said: 'Show details of A Study in Rain');

    expect(told(tester), ['Collapsed', 'Show details of A Study in Rain']);
    handle.dispose();
  });
}
