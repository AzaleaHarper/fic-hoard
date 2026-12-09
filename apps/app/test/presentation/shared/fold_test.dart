import 'package:fic_hoard/presentation/shared/fold.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A part of a screen that opens and closes under a line of its own.
void main() {
  // (A page is a list and a fold is one thing in it, as in the app.)
  Future<void> show(
    WidgetTester tester, {
    required bool open,
    ValueChanged<bool>? onChanged,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            Fold(
              title: const Text('What steers your suggestions'),
              open: open,
              onChanged: onChanged ?? (_) {},
              children: [
                const Text('It only affects what you are shown.'),
                const TextField(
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
}
