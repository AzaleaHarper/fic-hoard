// The phone's own bars (clock and battery above, the way home below): the
// app's dark purple is behind them with light marks on it, as the app has
// always had them; a chapter being read has its paper there instead.

import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/shared/system_bars.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_reader.dart';

const _brand = Color(0xFF2A1F45);

void main() {
  setUpAll(loadReaderFonts);

  /// A phone whose bars take 24 from the top of the screen and 16 from
  /// the bottom.
  void withBars(WidgetTester tester) {
    useDevice('phone');
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.resetPadding);
  }

  Color behind(WidgetTester tester) => tester
      .widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(SystemBars),
              matching: find.byType(ColoredBox),
            )
            .first,
      )
      .color;

  SystemUiOverlayStyle style(WidgetTester tester) => tester
      .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find
            .descendant(
              of: find.byType(SystemBars),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .first,
      )
      .value;

  for (final brightness in Brightness.values) {
    testWidgets('behind the bars is the app’s own colour, with light marks '
        'on it, on a ${brightness.name} phone, and the app is between '
        'them', (tester) async {
      withBars(tester);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final hoard = FakeHoard();

      await pumpApp(tester, hoard: hoard, store: await stockedPhone(hoard));

      expect(behind(tester), _brand);
      expect(style(tester).statusBarColor, _brand);
      expect(style(tester).systemNavigationBarColor, _brand);
      expect(style(tester).statusBarIconBrightness, Brightness.light);
      expect(style(tester).systemNavigationBarIconBrightness, Brightness.light);
      final whole = tester.getRect(find.byType(SystemBars));
      final app = tester.getRect(find.byType(Navigator).first);
      expect(app.top, whole.top + 24);
      expect(app.bottom, whole.bottom - 16);
      // Nothing inside leaves room for the bars a second time.
      expect(tester.getRect(placesBar).bottom, app.bottom);
    });
  }

  testWidgets('the screens before anyone is signed in have them the same', (
    tester,
  ) async {
    withBars(tester);

    await pumpApp(tester, started: false);
    expect(behind(tester), _brand);

    await pumpApp(tester);
    expect(behind(tester), _brand);
  });

  testWidgets('a chapter being read has its paper behind the bars, with '
      'marks that show on it; the site’s own page and the app after it '
      'have the app’s colour again', (tester) async {
    withBars(tester);
    final hoard = FakeHoard();
    final store = await stockedPhone(hoard);
    final phone = FakePhone();
    final at = ao3Chapter(longWay, 4);
    phone.site.put(
      at,
      storyPage(longWay, here: 4),
      chapter: chapterOf(longWay, 4),
    );

    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: readAddress(at),
      reader: phone.reader,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    const paper = Color(0xFFFBF7EF);
    expect(behind(tester), paper);
    expect(style(tester).statusBarIconBrightness, Brightness.dark);
    expect(tester.getRect(find.byType(ChapterView)).top, 24);

    await tester.tapAt(tester.getRect(find.byType(ChapterView)).center);
    await tester.pumpAndSettle();
    await press(tester, 'View site page');
    await tester.pumpAndSettle();
    expect(behind(tester), _brand);
    expect(style(tester).statusBarIconBrightness, Brightness.light);

    await pressOn(tester, find.byTooltip('Open menu'));
    await press(tester, 'Close reader');
    await tester.pumpAndSettle();
    expect(behind(tester), _brand);
  });

  testWidgets('while a chapter is all there is on the screen, the bars are '
      'put away; the menu, the site’s page and leaving have them back', (
    tester,
  ) async {
    withBars(tester);
    final asked = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method.startsWith('SystemChrome.setEnabledSystemUI')) {
          asked.add('${call.method} ${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    const away =
        'SystemChrome.setEnabledSystemUIMode SystemUiMode.immersiveSticky';
    bool shown(String call) =>
        call.startsWith('SystemChrome.setEnabledSystemUIOverlays') ||
        call.contains('SystemUiMode.manual');
    final hoard = FakeHoard();
    final store = await stockedPhone(hoard);
    final phone = FakePhone();
    final at = ao3Chapter(longWay, 4);
    phone.site.put(
      at,
      storyPage(longWay, here: 4),
      chapter: chapterOf(longWay, 4, paragraphs: 40),
    );

    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/hoard',
      reader: phone.reader,
    );
    expect(asked, isEmpty);
    unawaited(GoRouter.of(tester.element(placesBar)).push(readAddress(at)));
    for (var second = 0; second < 3; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    // (The hoard's line comes first; read on, it goes.)
    await tester.drag(find.byType(ChapterView), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(asked.last, away);

    await tester.tapAt(tester.getRect(find.byType(ChapterView)).center);
    await tester.pumpAndSettle();
    expect(shown(asked.last), isTrue, reason: asked.last);

    await tester.tapAt(tester.getRect(find.byType(ChapterView)).center);
    await tester.pumpAndSettle();
    expect(asked.last, away);

    await tester.tapAt(tester.getRect(find.byType(ChapterView)).center);
    await tester.pumpAndSettle();
    await press(tester, 'Close reader');
    await tester.pumpAndSettle();
    expect(shown(asked.last), isTrue, reason: asked.last);
    expectOpenPlace(tester, 'Hoard');
  });
}
