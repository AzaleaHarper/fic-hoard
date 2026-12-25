// A window too low for two bars (a phone on its side, a browser zoomed in a
// lot): the four places are in the bar along the top, and the rest of the
// height is the screen's.

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';

void main() {
  setUpAll(useDeviceFonts);

  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  Future<void> open(WidgetTester tester, Size window, {double print = 1}) {
    useDevice('phone');
    tester.view.physicalSize = window;
    tester.platformDispatcher.textScaleFactorTestValue = print;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    return pumpApp(tester, hoard: hoard, store: phone);
  }

  // (A browser 1280 by 1024 zoomed to 400%, a small phone on its side, and
  // a large one, which is as wide as a wide window.)
  for (final window in const [Size(320, 256), Size(640, 360), Size(914, 412)]) {
    for (final print in [1.0, 2.0]) {
      testWidgets('${window.width.toInt()} by ${window.height.toInt()}, print '
          'times $print: the places are along the top, whole, each by its '
          'name, and lead where they say', (tester) async {
        final handle = tester.ensureSemantics();
        await open(tester, window, print: print);

        expect(find.byType(NavigationBar), findsNothing);
        final bar = tester.getRect(placesBar);
        expect(bar.top, lessThan(20));
        expect(bar.left, greaterThanOrEqualTo(0));
        for (final name in placeNames) {
          final place = tester.getRect(placeCalled(name));
          expect(place.left, greaterThanOrEqualTo(bar.left), reason: name);
          expect(place.right, lessThanOrEqualTo(bar.right), reason: name);
        }
        expectOpenPlace(tester, 'Home');
        if (window.width < 720) {
          // The screen itself has what is left: under a bar of about a
          // finger's height, down to the edge.
          final screen = tester.getRect(find.byType(Scrollable).first);
          expect(screen.bottom, window.height);
          if (print == 1) expect(screen.height, window.height - 52);
        }
        if (print == 1) expect(wrongOnScreen(tester), isEmpty);

        await pressOn(tester, placeCalled('Account'));
        expectOpenPlace(tester, 'Account');
        final words = find.text('Hoard a fic');
        await pressOn(
          tester,
          words.evaluate().isEmpty ? tipped('Hoard a fic') : words,
        );
        expect(find.text('Link to the fic'), findsWidgets);
        handle.dispose();
      });
    }
  }

  testWidgets('a phone held upright keeps the places along the bottom, the '
      'keyboard up or not', (tester) async {
    await open(tester, const Size(412, 914));
    expect(find.byType(NavigationBar), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 500);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
