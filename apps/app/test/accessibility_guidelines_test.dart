// Every screen against Flutter's accessibility guidelines, in both colour
// schemes:
//   - androidTapTargetGuideline  (48 x 48 dp at least)
//   - iOSTapTargetGuideline      (44 x 44 pt at least)
//   - textContrastGuideline      (WCAG AA: 4.5:1, or 3:1 for large text)
//   - labeledTapTargetGuideline  (everything to press has a name)
// and for what a reader would see wrong that those do not look for
// (`helpers/screen_checks.dart`): stray words, words that do not fit their
// button, a picture nothing describes, the bar of places off the screen,
// and in what a screen reader is told: things inside a progress bar or the
// like, something to press inside something else to press, words told
// before something they are drawn under, a button with no way to press it,
// somewhere the keyboard stops that is not told or has no name; a box
// that is no name or password handed to whatever fills in forms; a chip
// that is only pressed, which a browser is told is a tick box; something
// on a card told before the card's title; and the same name on things to
// press on two cards.
//
// A screen added to the app is added to `helpers/screens.dart`.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/pump_app.dart';
import 'helpers/screen_checks.dart';
import 'helpers/screens.dart';

void main() {
  test('every screen says what shows it is that screen', () {
    expect(screenSays.keys.toList(), screens.keys.toList());
  });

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
          expect(
            find.text(screenSays[name]!, findRichText: true),
            findsWidgets,
            reason: 'not the screen named "$name"',
          );

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await _contrast(tester);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(wrongOnScreen(tester), isEmpty);
          handle.dispose();
        });
      }
    }
  }
}

/// The contrast guideline, on words that are wholly on the screen.
///
/// The guideline looks at the colours where a line of words is laid out.
/// For a line that a list has scrolled half past its top edge, that is
/// partly where the bar above the list is drawn: it then judges the bar's
/// colours, not the line's. So where it fails with a line cut by the edge
/// of its list, the list is moved until the line is whole, and it judges
/// again.
Future<void> _contrast(WidgetTester tester) async {
  for (var tries = 0; tries < 6; tries++) {
    final found = await textContrastGuideline.evaluate(tester);
    if (found.passed) return;
    if (!await _wholeLines(tester)) {
      fail(found.reason ?? 'Text contrast should follow WCAG guidelines');
    }
  }
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

/// Moves a list so that the line of words its top edge cuts is whole.
/// False when no list cuts one.
Future<bool> _wholeLines(WidgetTester tester) async {
  for (final list in find.byType(Scrollable).evaluate()) {
    final state = (list as StatefulElement).state as ScrollableState;
    if (state.position.axis != Axis.vertical) continue;
    final window = list.renderObject;
    if (window is! RenderBox || !window.hasSize) continue;
    final top = window.localToGlobal(Offset.zero).dy;
    var hidden = 0.0;
    void look(Element element) {
      final words = element.renderObject;
      if (element.widget is RichText && words is RenderBox && words.hasSize) {
        final at = words.localToGlobal(Offset.zero) & words.size;
        if (at.top < top && at.bottom > top && top - at.top > hidden) {
          hidden = top - at.top;
        }
      }
      element.visitChildren(look);
    }

    list.visitChildren(look);
    if (hidden > 0 && state.position.pixels >= hidden) {
      state.position.jumpTo(state.position.pixels - hidden - 8);
      await tester.pumpAndSettle();
      return true;
    }
  }
  return false;
}
