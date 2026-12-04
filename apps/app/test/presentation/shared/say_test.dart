import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// What is said along the bottom of the screen.
void main() {
  Future<void> sayIt(WidgetTester tester, {required bool bad}) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  say(ScaffoldMessenger.of(context), 'Words.', bad: bad),
              child: const Text('Say'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Say'));
    await tester.pumpAndSettle();
    expect(find.text('Words.'), findsOneWidget);
  }

  testWidgets('something that went wrong stays until it is put away', (
    tester,
  ) async {
    await sayIt(tester, bad: true);

    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(find.text('Words.'), findsOneWidget);

    await tester.tap(find.text('Hide this message'));
    await tester.pumpAndSettle();
    expect(find.text('Words.'), findsNothing);
  });

  testWidgets('something that went right goes by itself', (tester) async {
    await sayIt(tester, bad: false);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('Words.'), findsNothing);
  });
}
