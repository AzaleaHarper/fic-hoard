// A keyboard's keys move the screen being looked at, as they move a page
// in a browser, and are left to whatever else they are for.

import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/shared/key_scroll.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/pump_reader.dart';
import '../helpers/screens.dart';

void main() {
  setUpAll(loadReaderFonts);

  Future<void> key(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
  }

  group('a screen of its own', () {
    late ScrollController list;
    late int pressed;

    setUp(() {
      list = ScrollController();
      pressed = 0;
      addTearDown(list.dispose);
    });

    /// A long screen: a button, a field, and lines enough to scroll.
    Future<void> show(WidgetTester tester, {bool arrows = false}) async {
      useDevice('phone');
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => KeyScroll(child: child!),
          home: Scaffold(
            body: ScrollsWithKeys(
              controller: list,
              arrows: arrows,
              child: ListView(
                controller: list,
                children: [
                  FilledButton(
                    onPressed: () => pressed++,
                    child: const Text('Hoard it'),
                  ),
                  const TextField(),
                  for (var line = 0; line < 200; line++)
                    SizedBox(height: 40, child: Text('Line $line')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('Page Down and Space go on a screenful, Page Up and '
        'Shift+Space back, End to the end and Home to the top', (tester) async {
      await show(tester);
      final screenful = list.position.viewportDimension * 0.8;

      await key(tester, LogicalKeyboardKey.pageDown);
      expect(list.offset, screenful);
      await key(tester, LogicalKeyboardKey.space);
      expect(list.offset, screenful * 2);
      await key(tester, LogicalKeyboardKey.space, shift: true);
      expect(list.offset, screenful);
      await key(tester, LogicalKeyboardKey.pageUp);
      expect(list.offset, 0);
      await key(tester, LogicalKeyboardKey.end);
      expect(list.offset, list.position.maxScrollExtent);
      expect(find.text('Line 199'), findsOneWidget);
      await key(tester, LogicalKeyboardKey.home);
      expect(list.offset, 0);
    });

    testWidgets('Space presses the button the keyboard is on, and the '
        'screen stays', (tester) async {
      await show(tester);
      await key(tester, LogicalKeyboardKey.tab);
      expect(FocusManager.instance.primaryFocus, isNot(isA<FocusScopeNode>()));

      await key(tester, LogicalKeyboardKey.space);

      expect(pressed, 1);
      expect(list.offset, 0);
    });

    testWidgets('while something is typed, Space, Home and End are the '
        'field’s, and the screen stays', (tester) async {
      await show(tester);
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();

      await key(tester, LogicalKeyboardKey.space);
      expect(list.offset, 0);
      await key(tester, LogicalKeyboardKey.end);
      expect(list.offset, 0);
    });

    testWidgets('the arrows move a screen that says they do, a line at a '
        'time, while the keyboard is on nothing to press', (tester) async {
      await show(tester, arrows: true);

      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(list.offset, 50);
      await key(tester, LogicalKeyboardKey.arrowUp);
      expect(list.offset, 0);

      // On a button, they go on to the next thing to press.
      await key(tester, LogicalKeyboardKey.tab);
      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(list.offset, 0);
    });

    testWidgets('under something that asks a question, the screen stays', (
      tester,
    ) async {
      await show(tester);
      showDialog<void>(
        context: tester.element(find.byType(ListView)),
        builder: (_) => const AlertDialog(content: Text('Are you sure?')),
      );
      await tester.pumpAndSettle();

      await key(tester, LogicalKeyboardKey.pageDown);
      await key(tester, LogicalKeyboardKey.end);

      expect(list.offset, 0);
    });
  });

  group('in the app', () {
    ScrollPosition down(WidgetTester tester, Finder within) => tester
        .stateList<ScrollableState>(
          find.descendant(of: within, matching: find.byType(Scrollable)),
        )
        .map((list) => list.position)
        .firstWhere(
          (position) =>
              position.axis == Axis.vertical && position.maxScrollExtent > 0,
        );

    testWidgets('a place with a long list is moved by the keys', (
      tester,
    ) async {
      useDevice('wide');
      await screens['the place at /discover, a long list, at its end']!(tester);
      final list = down(tester, find.byType(MaterialApp));
      expect(list.pixels, list.maxScrollExtent);

      await key(tester, LogicalKeyboardKey.home);
      expect(list.pixels, 0);
      await key(tester, LogicalKeyboardKey.pageDown);
      expect(list.pixels, greaterThan(0));
      await key(tester, LogicalKeyboardKey.end);
      expect(list.pixels, list.maxScrollExtent);
    });

    testWidgets('the privacy page, read by someone not signed in, is '
        'moved by the keys', (tester) async {
      useDevice('phone');
      await pumpApp(tester, store: phoneWithServer(), location: '/privacy');
      await tester.pumpAndSettle();
      expect(find.text('Go back to sign in'), findsOneWidget);
      final page = down(tester, find.byType(MaterialApp));

      await key(tester, LogicalKeyboardKey.pageDown);
      expect(page.pixels, greaterThan(0));
      await key(tester, LogicalKeyboardKey.end);
      expect(page.pixels, page.maxScrollExtent);
      await key(tester, LogicalKeyboardKey.home);
      expect(page.pixels, 0);
    });

    testWidgets('a chapter is moved by the keys, the arrows too, and the '
        'place under it is not', (tester) async {
      useDevice('phone');
      final hoard = FakeHoard();
      final store = await stockedPhone(hoard);
      stockCatalogue(hoard);
      final phone = FakePhone();
      final at = ao3Chapter(longWay, 4);
      phone.site.put(
        at,
        storyPage(longWayNow, here: 4),
        chapter: chapterOf(longWayNow, 4, paragraphs: 60),
      );
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
      );
      final under = down(tester, find.byType(MaterialApp));
      unawaited(GoRouter.of(tester.element(placesBar)).push(readAddress(at)));
      for (var second = 0; second < 3; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();
      expect(find.byType(ChapterView), findsOneWidget);
      final chapter = down(tester, find.byType(ChapterView));

      await key(tester, LogicalKeyboardKey.arrowDown);
      expect(chapter.pixels, 50);
      await key(tester, LogicalKeyboardKey.pageDown);
      expect(chapter.pixels, greaterThan(50));
      await key(tester, LogicalKeyboardKey.space);
      await key(tester, LogicalKeyboardKey.end);
      expect(chapter.pixels, chapter.maxScrollExtent);
      await key(tester, LogicalKeyboardKey.home);
      expect(chapter.pixels, 0);

      expect(under.pixels, 0);
    });
  });
}
