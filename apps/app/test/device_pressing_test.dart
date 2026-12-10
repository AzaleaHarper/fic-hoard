// How the tests of the app on a device press things
// (integration_test/on_device.dart), tried here on a screen made for it:
// those tests run only on a device, and a keyboard comes up there in its
// own time.
//
// Run with:  flutter test test/device_pressing_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/on_device.dart';

/// A fic's card in a list, with something to press at its foot, which the
/// screen just holds. [apart]: what is pressed is a thing of the list by
/// itself, which a list keeps no longer once it is far enough out of
/// sight.
Widget _list(VoidCallback pressed, {bool covered = false, bool apart = false}) {
  final card = [
    const SizedBox(height: 500, child: Text('A fic')),
    TextButton(onPressed: pressed, child: const Text('More')),
    const SizedBox(height: 40),
  ];
  return MaterialApp(
    home: Scaffold(
      body: Stack(
        children: [
          ListView(children: apart ? card : [Column(children: card)]),
          if (covered)
            const Positioned.fill(child: ColoredBox(color: Colors.black)),
        ],
      ),
    ),
  );
}

/// A keyboard: it takes this much of the screen's foot.
void _keyboard(WidgetTester tester, double height) {
  tester.view.viewInsets = FakeViewPadding(
    bottom: height * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.resetViewInsets);
}

void main() {
  testWidgets('a press reaches what a keyboard has come up over since it was '
      'last drawn: it is scrolled to, as a reader would', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(_list(() => pressed++));
    // The phone has said the keyboard is up; the screen is not drawn again
    // yet. (What was typed just before brought it up, in its own time.)
    _keyboard(tester, 300);

    await press(tester, find.text('More'), within: const Duration(seconds: 2));

    expect(pressed, 1);
  });

  testWidgets('and what a keyboard was over already', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(_list(() => pressed++));
    _keyboard(tester, 300);
    await tester.pump();

    await press(tester, find.text('More'), within: const Duration(seconds: 2));

    expect(pressed, 1);
  });

  testWidgets('what no press can reach is said, with what a press reaches '
      'there and what a keyboard takes of the screen', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(_list(() => pressed++, covered: true));
    _keyboard(tester, 120);

    await expectLater(
      press(
        tester,
        find.text('More'),
        within: const Duration(milliseconds: 300),
      ),
      throwsA(
        isA<TestFailure>().having(
          (failure) => failure.message,
          'what it says',
          allOf(
            contains('On the screen, but under something else after 0 s'),
            contains('"More"'),
            contains('A press at '),
            contains('RenderColoredBox'),
            contains(
              'Of a screen Size(800.0, 600.0), a keyboard or the like takes '
              '120.0 at the bottom.',
            ),
            contains('The screen says: A fic | More'),
            contains('The app threw: nothing'),
          ),
        ),
      ),
    );
    expect(pressed, 0);
  });

  testWidgets('what the list no longer keeps, far enough under a keyboard, '
      'is said to be on the screen no more', (tester) async {
    await tester.pumpWidget(_list(() {}, apart: true));
    _keyboard(tester, 580);

    await expectLater(
      press(
        tester,
        find.text('More'),
        within: const Duration(milliseconds: 300),
      ),
      throwsA(
        isA<TestFailure>().having(
          (failure) => failure.message,
          'what it says',
          allOf(
            contains('On the screen at first, and no more after 0 s'),
            contains('"More"'),
            contains('a keyboard or the like takes 580.0 at the bottom.'),
            contains('The screen says: A fic'),
            isNot(contains('could not be told')),
          ),
        ),
      ),
    );
  });
}
