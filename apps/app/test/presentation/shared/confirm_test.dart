import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Asking first: what loses something is asked with a red button, what
/// only goes on with the theme's own.
void main() {
  for (final (loses, says) in [(true, 'red'), (false, 'the theme’s own')]) {
    testWidgets('going on where that ${loses ? 'loses' : 'does not lose'} '
        'something is $says', (tester) async {
      final theme = AppTheme.light();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => confirm(
                  context,
                  question: 'Remove it?',
                  yes: 'Remove',
                  loses: loses,
                ),
                child: const Text('Ask'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Ask'));
      await tester.pumpAndSettle();

      final go = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Remove'),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        ),
      );
      final drawn = tester
          .widget<Material>(
            find
                .descendant(
                  of: find.byWidget(go),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color;
      expect(
        drawn,
        loses ? theme.colorScheme.error : theme.colorScheme.primary,
      );
    });
  }
}
