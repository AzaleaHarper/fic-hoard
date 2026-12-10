// What the app's theme sets for every chip changes their colours only: the
// size and weight of a chip's words stay the framework's own. (A chip style
// set in a theme takes the place of the framework's whole: set with a colour
// alone, a chosen chip's words lost their weight, and looked faint.)

import 'package:fic_hoard/presentation/shared/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    final name = theme.brightness.name;
    testWidgets("a chip's words keep the framework's size and weight, "
        "chosen or not, in the app's $name scheme", (tester) async {
      TextStyle words() =>
          tester.renderObject<RenderParagraph>(find.text('Teen')).text.style!;

      for (final chosen in [true, false]) {
        Future<TextStyle> drawn(ThemeData under) async {
          final chip = FilterChip(
            label: const Text('Teen'),
            selected: chosen,
            onSelected: (_) {},
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: under,
              home: Scaffold(body: Center(child: chip)),
            ),
          );
          await tester.pumpAndSettle();
          return words();
        }

        final framework = await drawn(
          theme.copyWith(chipTheme: const ChipThemeData()),
        );
        final app = await drawn(theme);
        for (final (part, of) in <(String, Object? Function(TextStyle))>[
          ('typeface', (style) => style.fontFamily),
          ('size', (style) => style.fontSize),
          ('weight', (style) => style.fontWeight),
          ('spacing', (style) => style.letterSpacing),
          ('line height', (style) => style.height),
        ]) {
          expect(
            of(app),
            of(framework),
            reason: '$part of the words, chosen: $chosen',
          );
        }
        final colors = theme.extension<HoardColors>()!;
        expect(
          app.color,
          chosen ? colors.onChosen : theme.colorScheme.onSurface,
          reason: 'chosen: $chosen',
        );
      }
    });
  }
}
