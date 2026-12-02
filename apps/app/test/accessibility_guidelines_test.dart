// Every screen against Flutter's accessibility guidelines, in both colour
// schemes:
//   - androidTapTargetGuideline  (48 x 48 dp at least)
//   - iOSTapTargetGuideline      (44 x 44 pt at least)
//   - textContrastGuideline      (WCAG AA: 4.5:1, or 3:1 for large text)
//   - labeledTapTargetGuideline  (everything to press has a name)
//
// A screen added to the app is added to [_screens].

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';

/// Every screen, by the address that shows it.
const _screens = <String, String>{'the first screen': '/'};

void main() {
  for (final MapEntry(key: name, value: location) in _screens.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('$name meets the guidelines (${brightness.name})', (
        tester,
      ) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final handle = tester.ensureSemantics();

        await pumpApp(tester, location: location);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });
    }
  }
}
