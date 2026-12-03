// Where Browse puts the fandom, the order and "Complete only": side by side
// where all of them can be shown whole, so that the list starts high on the
// screen; one under another where they cannot. In the letters a device has
// (`helpers/fonts.dart`): what fits is a matter of how wide words are.

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';
import '../helpers/screen_checks.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUpAll(useDeviceFonts);

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    stockCatalogue(hoard);
  });

  Future<void> browse(WidgetTester tester) =>
      pumpApp(tester, hoard: hoard, store: phone, location: '/discover/browse');

  /// (the fandom and the order are side by side, "Complete only" is in
  /// their row too)
  (bool, bool) laidOut(WidgetTester tester) {
    final fandom = tester.getRect(find.text('Fandom'));
    final order = tester.getRect(find.text('Sort by'));
    final complete = tester.getRect(find.text('Complete only'));
    return (
      fandom.top == order.top,
      complete.top < tester.getRect(find.text('Any fandom')).bottom + 8,
    );
  }

  void useScreen(WidgetTester tester, double width) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 914);
    addTearDown(tester.view.reset);
  }

  testWidgets('on a phone the fandom and the order share a row, and every '
      'order is shown whole when chosen', (tester) async {
    useDevice('phone');
    await browse(tester);

    expect(laidOut(tester), (true, false));
    for (final order in [
      'Longest first',
      'Shortest first',
      'Title, A to Z',
      'Newest update',
    ]) {
      await choose(tester, 'Sort by', order);
      expect(wrongOnScreen(tester), isEmpty, reason: order);
    }
  });

  testWidgets('in a wide window all three share a row', (tester) async {
    useDevice('wide');
    await browse(tester);

    expect(laidOut(tester), (true, true));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('on a narrow phone they are one under another', (tester) async {
    useScreen(tester, 320);
    await browse(tester);

    expect(laidOut(tester), (false, false));
    expect(wrongOnScreen(tester), isEmpty);
  });

  testWidgets('with large print they are one under another on a phone that '
      'had room for them side by side', (tester) async {
    useDevice('phone');
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await browse(tester);

    expect(laidOut(tester), (false, false));
    expect(wrongOnScreen(tester), isEmpty);
  });
}
