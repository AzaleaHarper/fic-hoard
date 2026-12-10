import 'package:fic_hoard/presentation/shared/chip_button.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/screen_checks.dart';
import '../../helpers/told.dart';

void main() {
  /// A button, and under it a fandom to press, drawn as a chip. What was
  /// pressed is what comes back.
  Future<List<String>> show(WidgetTester tester) async {
    final pressed = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: () {}, child: const Text('Before')),
                ChipButton(
                  label: 'Harry Potter',
                  says: 'Browse Harry Potter',
                  onPressed: () => pressed.add('Harry Potter'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return pressed;
  }

  SemanticsNode chip(WidgetTester tester) =>
      tester.getSemantics(find.bySemanticsLabel('Browse Harry Potter'));

  testWidgets('to a screen reader it is a button by the name it is given, '
      'which it can press: not something chosen or not, which is what the '
      'chip it is drawn as says of itself', (tester) async {
    final handle = tester.ensureSemantics();
    final pressed = await show(tester);

    expect(
      chip(tester),
      isSemantics(
        label: 'Browse Harry Potter',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        isFocusable: true,
        isFocused: false,
        hasSelectedState: false,
        hasCheckedState: false,
      ),
    );
    expect(told(tester), ['Before', 'Browse Harry Potter']);

    await pressAsTold(tester, chip(tester));

    expect(pressed, ['Harry Potter']);
    expect(wrongOnScreen(tester), isEmpty);
    handle.dispose();
  });

  testWidgets('with no fuller name it is called by the words on it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ChipButton(label: 'Harry Potter', onPressed: () {}),
          ),
        ),
      ),
    );

    expect(told(tester), ['Harry Potter']);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Harry Potter')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('Tab comes to it and a screen reader is told that the keyboard '
      'is on it; Enter presses it; a screen reader can put the keyboard on '
      'it itself', (tester) async {
    final handle = tester.ensureSemantics();
    final pressed = await show(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(chip(tester), isSemantics(isFocusable: true, isFocused: false));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(chip(tester), isSemantics(isFocusable: true, isFocused: true));
    expect(wrongOnScreen(tester), isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(pressed, ['Harry Potter']);

    // On to "Before" again (there are the two), and back by what a
    // screen reader is given to do it with.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(chip(tester), isSemantics(isFocused: false));
    expect(
      chip(tester).getSemanticsData().hasAction(SemanticsAction.focus),
      isTrue,
      reason: 'a screen reader is given no way to put the keyboard on it',
    );
    chip(tester).owner!.performAction(chip(tester).id, SemanticsAction.focus);
    await tester.pumpAndSettle();

    expect(chip(tester), isSemantics(isFocused: true));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(pressed, ['Harry Potter', 'Harry Potter']);
    handle.dispose();
  });
}
