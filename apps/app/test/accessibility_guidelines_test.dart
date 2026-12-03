// Every screen against Flutter's accessibility guidelines, in both colour
// schemes:
//   - androidTapTargetGuideline  (48 x 48 dp at least)
//   - iOSTapTargetGuideline      (44 x 44 pt at least)
//   - textContrastGuideline      (WCAG AA: 4.5:1, or 3:1 for large text)
//   - labeledTapTargetGuideline  (everything to press has a name)
// and for what a reader would see wrong that those do not look for
// (`helpers/screen_checks.dart`): stray words, words that do not fit their
// button, a picture nothing describes, the bar of places off the screen.
//
// A screen added to the app is added to `helpers/screens.dart`.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';
import 'helpers/screen_checks.dart';
import 'helpers/screens.dart';

void main() {
  for (final MapEntry(key: name, value: show) in screens.entries) {
    for (final device in devices.keys) {
      for (final brightness in Brightness.values) {
        testWidgets('$name meets the guidelines ($device, '
            '${brightness.name})', (tester) async {
          useDevice(device);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final handle = tester.ensureSemantics();

          await show(tester);

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(wrongOnScreen(tester), isEmpty);
          handle.dispose();
        });
      }
    }
  }
}
