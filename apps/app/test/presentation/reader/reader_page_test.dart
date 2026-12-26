// The reader on a phone: a fic read on its own site inside the app, the
// chapter alone on the screen, with what the hoard has of it and all there
// is to do in a menu that comes down over it. (The site is a stand-in; the
// chapter is drawn by the app's own view.)

import 'dart:async';
import 'dart:ui' show CheckedState;

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/reader_page.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/pump_reader.dart';
import '../../helpers/reader_screens.dart';
import '../../helpers/told.dart';

final Uri _search = Uri.parse(
  'https://archiveofourown.org/works/search?q=rain',
);
final Uri _second = Uri.parse(
  'https://archiveofourown.org/works/search?page=2&q=rain',
);

void main() {
  testWidgets('to a screen reader what comes down over the page is told '
      'first, in the order it is drawn: the line that says where the '
      'reader is, the button beside it, what the menu offers from the top '
      'down; and then the chapter under it', (tester) async {
    final handle = tester.ensureSemantics();
    const menu = [
      'Adjust text',
      'View site page',
      'Open in browser',
      'Unhoard',
      'Close reader',
    ];

    await showReader(tester, reading: true, touched: true);
    expect(told(tester).take(8), [
      'Hoarded: Reading · chapter 3 of 7',
      'Close menu',
      ...menu,
      'Chapter 4',
    ]);

    // A chapter read to its end: said, with the way to take it back.
    await showReader(tester, paragraphs: 2, seconds: 6, touched: true);
    expect(told(tester).take(9), [
      'Chapter 4 of 7 marked read.',
      'Undo',
      'Close menu',
      ...menu,
      'The Long Way Round',
    ]);
    handle.dispose();
  });

  testWidgets('to a screen reader a chapter that is slow to come is said '
      'to be loading, and then to be waited for still: each as it comes, '
      'and neither as the name of the whole page', (tester) async {
    final handle = tester.ensureSemantics();
    await showReader(tester, slow: true, seconds: 9);

    expect(told(tester), [
      'Still waiting for the site’s page.',
      'Open menu',
      'Loading…',
    ]);
    for (final said in ['Still waiting for the site’s page.', 'Loading…']) {
      final node = tester.getSemantics(
        find.byWidgetPredicate(
          (widget) => widget is RichText && widget.text.toPlainText() == said,
        ),
      );
      expect(node.getSemanticsData().label, said);
      expect(node.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
      expect(node.hasChildren, isFalse);
    }
    handle.dispose();
  });

  late FakeHoard hoard;
  late MemoryStore store;
  late FakePhone phone;

  setUpAll(loadReaderFonts);

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    // (A phone that has read in the reader view before: the hint of how
    // the menu comes was said then. Its own tests start without.)
    await store.write(StoreKey.menuHint, 'shown');
    stockCatalogue(hoard);
    phone = FakePhone();
  });

  /// Time passes, the page being looked at once a second as it does.
  Future<void> seconds(WidgetTester tester, int count) =>
      passSeconds(tester, hoard, count);

  /// Puts chapter [here] of [fic] on the site.
  Uri chapter(Map<String, dynamic> fic, int here, {int paragraphs = 2}) {
    final at = ao3Chapter(fic, here);
    phone.site.put(
      at,
      storyPage(fic, here: here),
      chapter: chapterOf(fic, here, paragraphs: paragraphs),
    );
    return at;
  }

  /// Opens the reader on [page] and waits for the hoard's answer.
  Future<void> read(WidgetTester tester, Uri page, {AppStore? kept}) async {
    await pumpApp(
      tester,
      hoard: hoard,
      store: kept ?? store,
      location: readAddress(page),
      reader: phone.reader,
    );
    await seconds(tester, 1);
  }

  Future<Entry> held_(Map<String, dynamic> fic) =>
      held(hoard, store, idOf(fic));

  /// Touches the chapter where nothing on it is to be pressed.
  /// Moves the chapter a little under a finger, as someone reading does.
  Future<void> readOn(WidgetTester tester) async {
    await tester.drag(find.byType(ChapterView), const Offset(0, -60));
    await tester.pumpAndSettle();
  }

  /// Opens the menu, as the view on the screen has it opened (a chapter
  /// by a touch, a site's page by the button over it), and presses [item]
  /// in it.
  Future<void> fromMenu(WidgetTester tester, String item) async {
    if (find.byTooltip('Open menu').evaluate().isNotEmpty) {
      await pressOn(tester, find.byTooltip('Open menu'));
    } else {
      await touchPage(tester);
    }
    await press(tester, item);
  }

  /// Presses [label] in the row along the top of a site's page.
  Future<void> onTop(WidgetTester tester, String label) => pressOn(
    tester,
    find.descendant(
      of: find.byKey(const ValueKey('site row')),
      matching: find.text(label),
    ),
  );

  /// What the row along the top of a site's page holds, in order.
  List<String> onTopIs(WidgetTester tester) => [
    for (final words in tester.widgetList<Text>(
      find.descendant(
        of: find.byKey(const ValueKey('site row')),
        matching: find.byType(Text),
      ),
    ))
      words.data ?? '',
  ];

  /// What the menu holds, in order.
  List<String> items(WidgetTester tester) => [
    for (final item in tester.widgetList<TextButton>(
      find.descendant(
        of: find.byKey(const ValueKey('menu')),
        matching: find.bySubtype<TextButton>(),
      ),
    ))
      tester
          .widget<Text>(
            find.descendant(
              of: find.byWidget(item),
              matching: find.byType(Text),
            ),
          )
          .data!,
  ];

  ScrollPosition scroll(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(ChapterView),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  group('a chapter', () {
    testWidgets('of a fic in the hoard is drawn by the app, and is all '
        'there is on the screen', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));

      expect(find.text('The Long Way Round'), findsOneWidget);
      expect(find.text('Chapter 4'), findsOneWidget);
      expect(
        find.textContaining('The rain had not let up, in chapter 4.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('menu')), findsNothing);
      expect(find.bySubtype<ButtonStyleButton>(), findsNothing);
      expect(find.bySubtype<IconButton>(), findsNothing);
      expect(
        tester.getRect(find.byType(ChapterView)),
        tester.getRect(find.byType(MaterialApp)),
      );
      // The site's page is under the chapter, not something to press.
      expect(
        find.textContaining('The site’s page at').hitTestable(),
        findsNothing,
      );
    });

    testWidgets('stays all there is on the screen as it is read: through '
        'being marked read at its end, and into the next one', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      chapter(longWayNow, 5, paragraphs: 60);

      await readOn(tester);
      await seconds(tester, 5);
      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      expect((await held_(longWayNow)).lastChapter, 4);
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await press(tester, 'Go to next chapter');
      await seconds(tester, 2);
      expect(find.text('Chapter 5'), findsOneWidget);
      expect(find.byKey(const ValueKey('menu')), findsNothing);
    });

    testWidgets('of a fic not in the hoard opens with a line over it that '
        'says so, which goes when the reader reads on, and comes back with '
        'every chapter', (tester) async {
      await read(tester, chapter(studyInRain, 3, paragraphs: 60));
      chapter(studyInRain, 4, paragraphs: 60);
      final whole = tester.getRect(find.byType(MaterialApp));
      const line = 'Unhoarded: this fic is not in your hoard.';

      expect(find.text(line), findsOneWidget);
      expect(find.text('Hoard it'), findsOneWidget);
      expect(find.byTooltip('Open menu'), findsOneWidget);
      expect(find.text('Close reader'), findsNothing);
      // Over the chapter, not above it: nothing moves when it goes.
      expect(tester.getRect(find.byType(ChapterView)), whole);

      await readOn(tester);
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      await press(tester, 'Go to next chapter');
      await seconds(tester, 2);
      expect(find.text('Chapter 4'), findsOneWidget);
      expect(find.text(line), findsOneWidget);
      expect(find.text('Hoard it'), findsOneWidget);

      // Once in a chapter: read on, it does not come again.
      await readOn(tester);
      await seconds(tester, 2);
      expect(find.byKey(const ValueKey('menu')), findsNothing);
    });

    testWidgets('read for the first time on this device, says once that '
        'touching the page brings the menu; touched, the menu comes, and '
        'it is not said again', (tester) async {
      const hint =
          "Touch the page for the menu: text, the site's page, closing the "
          'reader and more.';
      final fresh = await stockedPhone(hoard);
      await read(tester, chapter(longWayNow, 4, paragraphs: 60), kept: fresh);

      expect(find.text(hint), findsOneWidget);
      expect(await fresh.read(StoreKey.menuHint), 'shown');

      await touchPage(tester);
      expect(find.text(hint), findsNothing);
      expect(find.text('Close reader'), findsOneWidget);
      await touchPage(tester);
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await read(tester, chapter(longWayNow, 4, paragraphs: 60), kept: fresh);
      expect(find.text(hint), findsNothing);
      expect(find.byKey(const ValueKey('menu')), findsNothing);
    });

    testWidgets('to someone using a keyboard, the hint says the key', (
      tester,
    ) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      addTearDown(
        () => FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.automatic,
      );
      final fresh = await stockedPhone(hoard);
      await read(tester, chapter(longWayNow, 4, paragraphs: 60), kept: fresh);

      expect(
        find.text(
          "Press M for the menu: text, the site's page, closing the reader "
          'and more.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the hint goes when the reader reads on', (tester) async {
      final fresh = await stockedPhone(hoard);
      await read(tester, chapter(longWayNow, 4, paragraphs: 60), kept: fresh);
      expect(find.byKey(const ValueKey('menu')), findsOneWidget);

      await readOn(tester);

      expect(find.byKey(const ValueKey('menu')), findsNothing);
    });

    testWidgets('touched, has the menu come down over it, and touched '
        'again, go: the chapter stays where it is under it', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      await readOn(tester);
      final at = scroll(tester).pixels;
      final whole = tester.getRect(find.byType(ChapterView));

      await touchPage(tester);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      expect(items(tester), [
        'Adjust text',
        'View site page',
        'Open in browser',
        'Unhoard',
        'Close reader',
      ]);
      expect(find.byTooltip('Close menu'), findsOneWidget);
      expect(scroll(tester).pixels, at);
      expect(tester.getRect(find.byType(ChapterView)), whole);
      expect(tester.getRect(find.byKey(const ValueKey('menu'))).top, 0);

      await touchPage(tester);

      expect(find.byKey(const ValueKey('menu')), findsNothing);
      expect(scroll(tester).pixels, at);
    });

    testWidgets('has its menu put away by the line’s own button, by reading '
        'on, and by the phone’s back before that does anything else', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));

      await touchPage(tester);
      expect(find.text('Close reader'), findsOneWidget);
      await pressOn(tester, find.byTooltip('Close menu'));
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await touchPage(tester);
      await readOn(tester);
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await touchPage(tester);
      expect(find.text('Close reader'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('menu')), findsNothing);
      expect(find.byType(ChapterView), findsOneWidget);
    });

    testWidgets('with words of it chosen, a touch lets go of them and '
        'brings no menu', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      await readOn(tester);

      await tester.longPressAt(tester.getRect(find.byType(ChapterView)).center);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('menu')), findsNothing);
      expect(wordsChosen(tester), isTrue);

      await tester.tapAt(
        tester.getRect(find.byType(ChapterView)).center + const Offset(0, 200),
      );
      await tester.pumpAndSettle();
      expect(wordsChosen(tester), isFalse);
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await touchPage(tester);
      expect(find.byKey(const ValueKey('menu')), findsOneWidget);
    });

    testWidgets('comes with a key for someone with a keyboard, who has no '
        'page to touch: M brings it with the keyboard in it, Escape puts it '
        'away, and it comes again', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('menu')), findsOneWidget);
      final on = FocusManager.instance.primaryFocus!.context!;
      expect(
        find
            .descendant(
              of: find.byKey(const ValueKey('menu')),
              matching: find.byElementPredicate((element) => element == on),
            )
            .evaluate(),
        isNotEmpty,
        reason: 'the keyboard is in the menu',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('menu')), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyM);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('menu')), findsNothing);
    });

    testWidgets('keeps its line for someone finding their way by screen '
        'reader, who has no page to touch for it', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));

      await readOn(tester);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      // Above the chapter, not over it.
      expect(
        tester.getRect(find.byType(ChapterView)).top,
        greaterThanOrEqualTo(
          tester.getRect(find.text('Hoarded: Reading · chapter 3 of 7')).bottom,
        ),
      );
      await fromMenu(tester, 'View site page');
      expect(find.byType(ChapterView), findsNothing);
    });

    testWidgets('is marked read once its end has been on screen, with '
        'nothing said until the reader asks, and that can be undone', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));

      await seconds(tester, 6);
      expect((await held_(longWayNow)).lastChapter, 3);

      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      expect(find.text('Go to next chapter'), findsOneWidget);
      await seconds(tester, 1);

      expect((await held_(longWayNow)).lastChapter, 4);
      expect(find.text('Chapter 4 of 7 marked read.'), findsNothing);
      await touchPage(tester);
      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);

      await press(tester, 'Undo');

      expect(find.text('Undone: back at chapter 3 of 7.'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
      expect((await held_(longWayNow)).lastChapter, 3);
    });

    testWidgets('the end of the chapter gives the total the line over the '
        'page gives, how many are out, where its writer plans more: one '
        'total on the screen', (tester) async {
      final at = ao3Chapter(longWayNow, 4);
      final made = chapterOf(longWayNow, 4);
      phone.site.put(
        at,
        storyPage(longWayNow, here: 4),
        chapter: Chapter(
          site: made.site,
          title: made.title,
          authors: made.authors,
          here: made.here,
          // (Seven are out; its writer plans twelve.)
          of: 12,
          parts: made.parts,
          previous: made.previous,
          next: made.next,
        ),
      );
      await read(tester, at);
      await touchPage(tester);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      expect(find.text('End of chapter 4 of 7'), findsOneWidget);
      expect(find.textContaining('of 12'), findsNothing);
    });

    testWidgets('where the hoard keeps a lower number than the page gives '
        '(it took the page for an older copy), every line gives the '
        'page’s: one total on the screen', (tester) async {
      // (The hoard holds it with seven out, as of 12 June. This page gives
      // nine and an older date: the hoard keeps its seven.)
      hoard.oldCopiesMeant = true;
      final newer = {...longWay, 'chaptersPosted': 9};
      final at = ao3Chapter(newer, 4);
      phone.site.put(
        at,
        storyPage(newer, here: 4),
        chapter: chapterOf(newer, 4),
      );
      await read(tester, at);
      await touchPage(tester);

      expect(find.text('Hoarded: Reading · chapter 3 of 9'), findsOneWidget);
      expect(find.text('End of chapter 4 of 9'), findsOneWidget);
      expect(find.textContaining('of 7'), findsNothing);
    });

    testWidgets('a page older than what the hoard holds (a copy its site '
        'kept from before two chapters were posted) says five are out: '
        'every line gives the hoard’s seven', (tester) async {
      hoard.oldCopiesMeant = true;

      await read(tester, chapter(longWay, 4));
      await touchPage(tester);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      expect(find.text('End of chapter 4 of 7'), findsOneWidget);
      expect(find.textContaining('of 5'), findsNothing);
    });

    testWidgets('short enough to be all on screen is read after four '
        'seconds, not at once', (tester) async {
      await read(tester, chapter(longWayNow, 4));
      await touchPage(tester);

      await seconds(tester, 2);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);

      await seconds(tester, 3);
      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);
    });

    testWidgets('of a fic not in the hoard starts below the line that says '
        'so: the fic’s title is not under it; and when the line goes as '
        'the reader reads on, nothing but their finger moves the page', (
      tester,
    ) async {
      await read(tester, chapter(studyInRain, 3, paragraphs: 60));

      final line = find.text('Unhoarded: this fic is not in your hoard.');
      expect(line, findsOneWidget);
      final title = find.descendant(
        of: find.byType(ChapterView),
        matching: find.text(studyInRain['title'] as String),
      );
      final over = tester.getRect(find.byKey(const ValueKey('menu')));
      expect(over.height, greaterThan(40), reason: 'the line is over the page');
      expect(
        tester.getRect(title).top,
        greaterThanOrEqualTo(over.bottom),
        reason: 'the title starts below the line',
      );

      final before = tester.getRect(title).top;
      await readOn(tester);
      expect(line, findsNothing);
      // (The finger went 60; the first 20 of them only say that it is a
      // drag and no touch.)
      expect(tester.getRect(title).top, closeTo(before - 40, 1));
    });

    testWidgets('of a fic in the hoard, over which nothing comes by itself, '
        'starts at the top of the screen as it did', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));

      expect(find.byKey(const ValueKey('menu')), findsNothing);
      final title = find.descendant(
        of: find.byType(ChapterView),
        matching: find.text(longWayNow['title'] as String),
      );
      expect(tester.getRect(title).top, lessThan(60));
    });

    testWidgets('that ends a whole fic offers its kudos button, on the site’s '
        'own page; any other chapter does not', (tester) async {
      await read(tester, chapter(threeRooms, 2));
      expect(find.text('Go to next chapter'), findsOneWidget);
      expect(find.text('Leave kudos on its site'), findsNothing);

      final last = chapter(threeRooms, 3);
      phone.site.put(
        last.replace(fragment: 'feedback'),
        storyPage(threeRooms, here: 3),
        chapter: chapterOf(threeRooms, 3),
      );
      await read(tester, last);
      expect(find.text('Go to next chapter'), findsNothing);

      await press(tester, 'Leave kudos on its site');
      await seconds(tester, 2);

      expect(find.byType(ChapterView), findsNothing);
      expect(phone.site.showing, last.replace(fragment: 'feedback'));
      expect(phone.outside, isEmpty);
      expect(find.text('Use reader view'), findsOneWidget);
    });

    testWidgets('gone to for its kudos button from Home shows the site’s '
        'page there, in the app', (tester) async {
      final button = kudosAddress(idOf(threeRooms))!;
      phone.site.put(
        button,
        storyPage(threeRooms, here: 1),
        chapter: chapterOf(threeRooms, 1),
      );
      await pumpApp(tester, hoard: hoard, store: store, reader: phone.reader);
      await pressOn(tester, onCard('Three Rooms', 'Leave kudos on its site'));
      await seconds(tester, 2);

      expect(phone.site.asked, [button]);
      expect(find.byType(ChapterView), findsNothing);
      expect(find.byType(FakeWindow), findsOneWidget);
    });

    testWidgets('of a fic not in the hoard offers to hoard it', (tester) async {
      await read(tester, chapter(studyInRain, 3, paragraphs: 60));

      expect(
        find.text('Unhoarded: this fic is not in your hoard.'),
        findsOneWidget,
      );

      await press(tester, 'Hoard it');

      expect(find.text('Hoarded: Reading · chapter 2 of 20'), findsOneWidget);
      expect(find.text('Hoard it'), findsNothing);
      expect((await held_(studyInRain)).status, Shelf.reading);
    });

    testWidgets('of a fic in the hoard can be unhoarded from the menu, once '
        'the reader is sure', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));

      await fromMenu(tester, 'Unhoard');
      expect(
        find.text(
          'Unhoard this fic? It leaves your hoard, and its reading log goes '
          'with it.',
        ),
        findsOneWidget,
      );
      await press(tester, 'Cancel');
      expect((await held_(longWayNow)).lastChapter, 3);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);

      await press(tester, 'Unhoard');
      await pressOn(tester, find.widgetWithText(FilledButton, 'Unhoard'));

      expect(
        find.text('Unhoarded: this fic is not in your hoard.'),
        findsOneWidget,
      );
      expect(find.text('Hoard it'), findsOneWidget);
      // Nothing to unhoard now.
      expect(items(tester), isNot(contains('Unhoard')));
      final api = hoard.client(token: await store.read(StoreKey.token));
      expect(await api.lookup([idOf(longWayNow)]), isEmpty);
      expect(find.byType(ChapterView), findsOneWidget);
    });

    testWidgets('opens where the reader stopped in it, and offers its '
        'start', (tester) async {
      final api = hoard.client(token: await store.read(StoreKey.token));
      await api.keepPlace(idOf(longWayNow), chapter: 4, fraction: 0.425);

      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      await seconds(tester, 1);

      expect(
        find.text('Back where you stopped: 43% through chapter 4.'),
        findsOneWidget,
      );
      final position = scroll(tester);
      expect(
        position.pixels / position.maxScrollExtent,
        moreOrLessEquals(0.425, epsilon: 0.002),
      );

      await press(tester, 'Start chapter again');

      expect(scroll(tester).pixels, 0);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
    });

    testWidgets('has the reader’s place in it kept as they read, and '
        'when they put the app away', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      await seconds(tester, 1);
      final position = scroll(tester);

      position.jumpTo(position.maxScrollExtent * 0.3);
      await seconds(tester, 4);
      expect(
        (await held_(longWayNow)).place?.fraction,
        moreOrLessEquals(0.3, epsilon: 0.002),
      );

      position.jumpTo(position.maxScrollExtent * 0.6);
      await tester.pump();
      // Something of the phone's over the app, which is still in sight:
      // where the reader is is told at once, and they are still reading.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(
        (await held_(longWayNow)).place?.fraction,
        moreOrLessEquals(0.6, epsilon: 0.002),
      );
      position.jumpTo(position.maxScrollExtent * 0.7);
      await seconds(tester, 4);
      expect(
        (await held_(longWayNow)).place?.fraction,
        moreOrLessEquals(0.7, epsilon: 0.002),
      );

      position.jumpTo(position.maxScrollExtent * 0.8);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(
        (await held_(longWayNow)).place?.fraction,
        moreOrLessEquals(0.8, epsilon: 0.002),
      );

      // Put away, nothing is being read: time passing marks nothing.
      position.jumpTo(position.maxScrollExtent);
      await seconds(tester, 10);
      expect((await held_(longWayNow)).lastChapter, 3);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await seconds(tester, 2);
      expect((await held_(longWayNow)).lastChapter, 4);
    });

    testWidgets('goes on to the next chapter from its foot', (tester) async {
      chapter(longWayNow, 5);
      await read(tester, chapter(longWayNow, 4));

      await press(tester, 'Go to next chapter');
      await seconds(tester, 1);

      expect(find.text('Chapter 5'), findsOneWidget);
      expect(phone.site.showing, ao3Chapter(longWayNow, 5));
    });

    testWidgets('goes on to the next chapter on the same page of a story '
        'forum, where only the "#" changes and nothing loads', (tester) async {
      final thread = fic(
        site: 'sb',
        id: '4242',
        title: 'The Lantern Keeper',
        chapters: 14,
        planned: null,
      );
      Uri on(int n) => Uri.parse(
        'https://forums.spacebattles.com/threads/4242/reader/page-2'
        '#chapter-$n',
      );
      for (final n in [11, 12]) {
        phone.site.put(
          on(n),
          storyPage(thread, here: n),
          chapter: chapterOf(thread, n, at: on),
        );
      }
      await read(tester, on(11));
      expect(find.text('Chapter 11'), findsOneWidget);

      await press(tester, 'Go to next chapter');
      await seconds(tester, 2);

      expect(phone.site.showing, on(12));
      expect(find.text('Chapter 12'), findsOneWidget);
      expect(find.text('Chapter 11'), findsNothing);
    });

    testWidgets('says “Loading…” until there is a chapter to draw', (
      tester,
    ) async {
      final at = chapter(longWayNow, 4);
      phone.site.blank = true;
      await read(tester, at);

      expect(find.text('Loading…'), findsOneWidget);
      // The menu is there already, all of it: how the text is to look
      // can be set while the chapter loads.
      await tester.tapAt(tester.getCenter(find.text('Loading…')));
      await tester.pumpAndSettle();
      expect(find.text('Close reader'), findsOneWidget);
      await press(tester, 'Adjust text');
      expect(find.byType(TextPanel), findsOneWidget);
      expect(find.text('Loading…'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(TextPanel), findsNothing);

      phone.site.blank = false;
      await seconds(tester, 1);

      expect(find.text('Loading…'), findsNothing);
      expect(find.text('Chapter 4'), findsOneWidget);
    });

    testWidgets('slow to come says so after eight seconds, with the way to '
        'the menu beside it, until it comes', (tester) async {
      final at = chapter(longWayNow, 4);
      phone.site
        ..blank = true
        ..slow = true;
      await read(tester, at);

      await seconds(tester, 6);
      expect(find.text('Loading…'), findsOneWidget);
      expect(find.text('Still waiting for the site’s page.'), findsNothing);
      expect(find.byTooltip('Open menu'), findsNothing);

      await seconds(tester, 2);
      expect(find.text('Loading…'), findsOneWidget);
      expect(find.text('Still waiting for the site’s page.'), findsOneWidget);
      await pressOn(tester, find.byTooltip('Open menu'));
      expect(items(tester), contains('Close reader'));
      await pressOn(tester, find.byTooltip('Close menu'));

      phone.site
        ..blank = false
        ..finish();
      await seconds(tester, 1);

      expect(find.text('Still waiting for the site’s page.'), findsNothing);
      expect(find.text('Loading…'), findsNothing);
      expect(find.text('Chapter 4'), findsOneWidget);
    });
  });

  group('how the text looks', () {
    testWidgets('is changed under the chapter, seen at once, and kept', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      final before = styleOf(tester, 'Nobody minded.').fontSize;

      await fromMenu(tester, 'Adjust text');
      expect(find.text('How the text looks'), findsOneWidget);
      expect(find.byType(ChapterView), findsOneWidget);
      // The menu gives way to the settings, to see the text change.
      expect(find.byKey(const ValueKey('menu')), findsNothing);
      // (Under most of a screen of the chapter: the settings that do not
      // fit in its two fifths are scrolled to.)
      expect(
        tester.getSize(find.byType(TextPanel)).height,
        lessThan(tester.getSize(find.byType(ChapterView)).height),
      );

      await reveal(tester, find.bySemanticsLabel('Make text larger'));
      await tester.tap(find.bySemanticsLabel('Make text larger'));
      await tester.pumpAndSettle();

      expect(styleOf(tester, 'Nobody minded.').fontSize, before! + 1);
      expect((await ReaderSettings.load(store)).look.size, 19);

      await press(tester, 'Close');
      expect(find.byType(TextPanel), findsNothing);
      // And then the chapter is alone again.
      expect(find.byKey(const ValueKey('menu')), findsNothing);
      expect(
        tester.getRect(find.byType(ChapterView)),
        tester.getRect(find.byType(MaterialApp)),
      );
    });

    testWidgets('is put away by a touch of the chapter', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      await fromMenu(tester, 'Adjust text');

      await touchPage(tester);

      expect(find.byType(TextPanel), findsNothing);
      expect(find.byKey(const ValueKey('menu')), findsNothing);
    });

    testWidgets('is as it was left, the next time a fic is opened', (
      tester,
    ) async {
      final kept = await ReaderSettings.load(store);
      kept.look = kept.look.but(size: 24);
      await kept.kept;

      await read(tester, chapter(longWayNow, 4));

      expect(styleOf(tester, 'Nobody minded.').fontSize, 24);
    });

    testWidgets('is put away by the phone’s back, before anything else', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4));
      await fromMenu(tester, 'Adjust text');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(TextPanel), findsNothing);
      expect(find.byType(ChapterView), findsOneWidget);
    });
  });

  group('the site’s own page', () {
    testWidgets('is shown instead of the chapter when the reader asks, '
        'and that is how the next fic opens', (tester) async {
      final at = chapter(longWayNow, 4);
      await read(tester, at);

      await fromMenu(tester, 'View site page');

      expect(find.byType(ChapterView), findsNothing);
      final page = find.text('The site’s page at $at');
      expect(page.hitTestable(), findsOneWidget);
      expect((await ReaderSettings.load(store)).prefersReaderView, isFalse);
      // The line stays, above the page and not over it: a touch of the
      // page is the site's.
      final line = find.text('Hoarded: Reading · chapter 3 of 7');
      expect(line, findsOneWidget);
      expect(find.text('Close reader'), findsNothing);
      expect(
        tester.getRect(find.byType(FakeWindow)).top,
        greaterThanOrEqualTo(tester.getRect(line).bottom),
      );

      await pressOn(tester, find.byTooltip('Open menu'));
      // (What is along the top is not said again in it.)
      expect(items(tester), ['Unhoard', 'Close reader']);
      // Touching the page puts the menu away, and nothing else.
      await tester.tapAt(
        tester.getRect(find.byType(FakeWindow)).bottomCenter -
            const Offset(0, 40),
      );
      await tester.pumpAndSettle();
      expect(find.text('Close reader'), findsNothing);
      expect(line, findsOneWidget);

      // One press away, along the top, as in the app before this one.
      final row = find.byKey(const ValueKey('site row'));
      expect(
        tester.getRect(row).bottom,
        lessThanOrEqualTo(tester.getRect(line).top),
      );
      for (final label in ['Go back', 'Use reader view', 'Open in browser']) {
        expect(
          find.descendant(of: row, matching: find.text(label)).hitTestable(),
          findsOneWidget,
          reason: label,
        );
      }

      await onTop(tester, 'Use reader view');

      expect(find.byType(ChapterView), findsOneWidget);
      expect((await ReaderSettings.load(store)).prefersReaderView, isTrue);
      expect(find.text('Close reader'), findsNothing);
      expect(row, findsNothing);
    });

    testWidgets('has "Go back" along its top: back in the site’s pages, and '
        'from the first, out of the reader', (tester) async {
      final at = chapter(longWayNow, 4);
      await read(tester, at);
      await fromMenu(tester, 'View site page');

      await onTop(tester, 'Go back');
      await seconds(tester, 1);

      expect(find.byType(ReaderPage), findsNothing);
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('is opened in the phone’s browser when asked', (tester) async {
      await read(tester, chapter(longWayNow, 4));
      await fromMenu(tester, 'View site page');

      await onTop(tester, 'Open in browser');

      expect(phone.inBrowser, [ao3Chapter(longWayNow, 4)]);
      expect(phone.outside, isEmpty);
    });

    testWidgets('is opened in the phone’s browser from the chapter too', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4));

      await fromMenu(tester, 'Open in browser');

      expect(phone.inBrowser, [ao3Chapter(longWayNow, 4)]);
    });

    testWidgets('says so when the phone has no browser', (tester) async {
      phone.noBrowser = true;
      await read(tester, chapter(longWayNow, 4));
      await fromMenu(tester, 'View site page');

      await onTop(tester, 'Open in browser');

      expect(
        find.text('No app on this device can open that link.'),
        findsOneWidget,
      );
    });

    testWidgets('is what shows when the site wants something first, with '
        'a line saying why', (tester) async {
      final at = ao3Chapter(longWayNow, 4);
      phone.site.put(at, const OtherPage(ofFic: true));

      await read(tester, at);
      await seconds(tester, 1);

      expect(find.text('The site’s page at $at').hitTestable(), findsOneWidget);
      expect(
        find.text(
          'The site is asking for something before it shows the chapter. '
          'Answer it here; the reader view comes back by itself.',
        ),
        findsOneWidget,
      );
      expect(onTopIs(tester), ['Go back', 'Open in browser']);
      await pressOn(tester, find.byTooltip('Open menu'));
      expect(items(tester), ['Close reader']);
    });

    testWidgets('has what it wants said or asked put to the reader', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4));
      await fromMenu(tester, 'View site page');

      final asked = phone.site.dialogs!.ask('Delete this comment?');
      await tester.pumpAndSettle();
      expect(find.text('Delete this comment?'), findsOneWidget);
      await press(tester, 'Yes, go ahead');
      expect(await asked, isTrue);

      final again = phone.site.dialogs!.ask('Delete this comment?');
      await tester.pumpAndSettle();
      await press(tester, 'Cancel');
      expect(await again, isFalse);

      final said = phone.site.dialogs!.say('Your comment was saved.');
      await tester.pumpAndSettle();
      expect(find.text('Your comment was saved.'), findsOneWidget);
      await press(tester, 'OK');
      await said;
      expect(find.text('Your comment was saved.'), findsNothing);
    });

    testWidgets('a link that nothing on the phone opens is said, not left '
        'as a touch that did nothing', (tester) async {
      phone.opensNothing = true;
      final at = chapter(longWayNow, 4);
      await read(tester, at);
      await fromMenu(tester, 'View site page');

      await tester.tap(find.text('The site’s page at $at'));
      phone.site.leaveFor(Uri.parse('https://example.org/the-writers-blog'));
      await tester.pumpAndSettle();

      expect(
        find.text('No app on this device can open that link.'),
        findsOneWidget,
      );
      expect(phone.outside, isEmpty);
    });

    testWidgets('cannot send the reader to a browser by itself: a touch '
        'does', (tester) async {
      final at = chapter(longWayNow, 4);
      await read(tester, at);
      await fromMenu(tester, 'View site page');
      final elsewhere = Uri.parse('https://example.org/the-writers-blog');

      phone.site.leaveFor(elsewhere);
      expect(phone.outside, isEmpty);

      await tester.tap(find.text('The site’s page at $at'));
      phone.site.leaveFor(elsewhere);

      expect(phone.outside, [elsewhere]);
    });
  });

  group('a list of fics', () {
    final listed = [
      longWayNow,
      studyInRain,
      oldRoads,
      elsewhere,
      barricadeDays,
    ];

    void list({Uri? next}) => phone.site.put(
      _search,
      ListingPage(
        site: 'ao3',
        fics: [for (final fic in listed) Listed(idOf(fic), fic)],
        next: next,
      ),
    );

    testWidgets('is shown as its site has it, with how much of it is '
        'hoarded said underneath', (tester) async {
      list();

      await read(tester, _search);
      await seconds(tester, 1);

      expect(
        find.text('The site’s page at $_search').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.text('2 of the 5 fics on this page are hoarded.'),
        findsOneWidget,
      );
      expect(find.text('Hoard the other 3'), findsOneWidget);
      expect(phone.site.marks!.keys, {'1234567', '31'});
      expect(onTopIs(tester), ['Go back', 'Open in browser']);
      await pressOn(tester, find.byTooltip('Open menu'));
      expect(items(tester), ['Close reader']);
    });

    testWidgets('slow to come is its site’s own page from the start, with '
        'the ways out along its top: never “Loading…”', (tester) async {
      list();
      phone.site.slow = true;

      await read(tester, _search);

      expect(find.text('Loading…'), findsNothing);
      expect(onTopIs(tester), ['Go back', 'Open in browser']);
      expect(
        find.text('The site’s page at $_search').hitTestable(),
        findsOneWidget,
      );

      await seconds(tester, 15);
      expect(find.text('Loading…'), findsNothing);
      expect(find.text('Still waiting for the site’s page.'), findsNothing);
      expect(onTopIs(tester), ['Go back', 'Open in browser']);
    });

    testWidgets('is hoarded whole, on the shelf the reader chooses', (
      tester,
    ) async {
      list();
      await read(tester, _search);
      await seconds(tester, 1);

      await press(tester, 'Hoard the other 3');
      expect(find.text('Put these 3 fics on which shelf?'), findsOneWidget);
      // (A search is a list with no end worth reaching: only this page.)
      expect(find.text('Every page after this one too'), findsNothing);
      await press(tester, 'Put on Waiting until it is finished');

      expect(
        find.text('5 of the 5 fics on this page are hoarded.'),
        findsOneWidget,
      );
      expect(find.text('Hoard the other 3'), findsNothing);
      expect((await held_(studyInRain)).status, Shelf.waiting);
      expect((await held_(longWayNow)).status, Shelf.reading);
      expect(phone.site.marks, hasLength(5));
    });

    testWidgets('is left as it is when the reader chooses no shelf', (
      tester,
    ) async {
      list();
      await read(tester, _search);
      await seconds(tester, 1);

      await press(tester, 'Hoard the other 3');
      await press(tester, 'Cancel');

      expect(
        find.text('2 of the 5 fics on this page are hoarded.'),
        findsOneWidget,
      );
    });

    testWidgets('with none of it hoarded offers all of it, and one fic '
        'is “it”', (tester) async {
      phone.site.put(
        _search,
        ListingPage(
          site: 'ao3',
          fics: [Listed(idOf(studyInRain), studyInRain)],
        ),
      );
      await read(tester, _search);
      await seconds(tester, 1);

      expect(
        find.text('0 of the 1 fic on this page are hoarded.'),
        findsOneWidget,
      );
      await press(tester, 'Hoard it');
      expect(find.text('Put this fic on which shelf?'), findsOneWidget);
      await press(tester, 'Put on To read');

      expect(
        find.text('1 of the 1 fic on this page is hoarded.'),
        findsOneWidget,
      );
      expect((await held_(studyInRain)).status, Shelf.toRead);
    });

    testWidgets('all hoarded goes on to its next page', (tester) async {
      phone.site.put(
        _search,
        ListingPage(
          site: 'ao3',
          fics: [Listed(idOf(longWayNow), longWayNow)],
          next: _second,
        ),
      );
      await read(tester, _search);
      await seconds(tester, 1);

      await press(tester, 'Go to next page');

      expect(phone.site.showing, _second);
    });

    testWidgets('“+ Hoard” pressed in the page hoards that fic', (
      tester,
    ) async {
      list();
      await read(tester, _search);
      await seconds(tester, 1);

      await tester.tap(find.text('The site’s page at $_search'));
      phone.site.want([studyInRain['siteWorkId'] as String]);
      await seconds(tester, 1);

      expect(
        find.text('3 of the 5 fics on this page are hoarded.'),
        findsOneWidget,
      );
      expect((await held_(studyInRain)).status, Shelf.toRead);
    });
  });

  group('a list its reader keeps on the site', () {
    const everyPage = 'Every page after this one too';
    const turning = 'Hoarding every page: 2 new fics from 1 page so far.';

    setUp(() {
      // (What waits between its pages goes by the clock the test moves.)
      phone.pacer = SitePacer(now: () => hoard.now);
      putHistory(phone.site);
    });

    Future<void> open(WidgetTester tester) async {
      await read(tester, historyList);
      await seconds(tester, 1);
      expect(
        find.text('1 of the 3 fics on this page is hoarded.'),
        findsOneWidget,
      );
    }

    /// Asks for the page to be hoarded, and every page after it.
    Future<void> hoardEveryPage(WidgetTester tester) async {
      await press(tester, 'Hoard the other 2');
      await press(tester, everyPage);
      await press(tester, 'Put on To read');
    }

    Future<Shelf?> shelfOf(int page, int place) async {
      final found = await hoard
          .client(token: await store.read(StoreKey.token))
          .lookup([idOf(historyFic(page, place))]);
      return found.firstOrNull?.status;
    }

    testWidgets('is asked, with the shelf, whether every page after this '
        'one too: a box to tick, not ticked, told with its state', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);

      await press(tester, 'Hoard the other 2');

      expect(find.text('Put these 2 fics on which shelf?'), findsOneWidget);
      final box = find.widgetWithText(CheckboxListTile, everyPage);
      expect(tester.widget<CheckboxListTile>(box).value, isFalse);
      // Over the shelves, as it has to be chosen before one of them is.
      expect(
        tester.getBottomLeft(box).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.text('Put on To read')).dy),
      );
      var said = tester.getSemantics(box).getSemanticsData();
      expect(said.label, everyPage);
      expect(said.flagsCollection.isChecked, CheckedState.isFalse);

      await press(tester, everyPage);

      expect(tester.widget<CheckboxListTile>(box).value, isTrue);
      said = tester.getSemantics(box).getSemanticsData();
      expect(said.flagsCollection.isChecked, CheckedState.isTrue);
      handle.dispose();
    });

    testWidgets('not ticked, only this page is hoarded', (tester) async {
      await open(tester);

      await press(tester, 'Hoard the other 2');
      await press(tester, 'Put on To read');
      await seconds(tester, 12);

      expect(
        find.text('3 of the 3 fics on this page are hoarded.'),
        findsOneWidget,
      );
      expect(phone.site.showing, historyList);
      expect(await shelfOf(1, 1), Shelf.toRead);
      expect(await shelfOf(2, 1), isNull);
    });

    testWidgets('ticked, every page after it is gone to by itself and '
        'hoarded on that shelf, with the way to stop it on the bar all '
        'the while; the last page says all are', (tester) async {
      await open(tester);

      await hoardEveryPage(tester);

      expect(find.text(turning), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Stop')),
        isA<FilledButton>().having((b) => b.onPressed, 'pressed', isNotNull),
      );
      expect(phone.site.showing, historyList);
      await seconds(tester, 4);
      expect(phone.site.showing, historyList);

      await seconds(tester, 3);
      expect(phone.site.showing, historyPage(2));
      expect(
        find.text('Hoarding every page: 4 new fics from 2 pages so far.'),
        findsOneWidget,
      );
      expect(find.text('Stop'), findsOneWidget);
      expect(await shelfOf(2, 2), Shelf.toRead);

      await seconds(tester, 7);
      expect(phone.site.showing, historyPage(3));
      expect(
        find.text('Every page is hoarded: 6 new fics from 3 pages.'),
        findsOneWidget,
      );
      expect(find.text('Stop'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
      expect(await shelfOf(3, 2), Shelf.toRead);
      expect((await held_(longWayNow)).status, Shelf.reading);
    });

    testWidgets('“Stop” stops it: the page stays, the bar says how far it '
        'came and offers what a list page offers', (tester) async {
      await open(tester);
      await hoardEveryPage(tester);

      await press(tester, 'Stop');

      expect(
        find.text(
          'Stopped after 1 page: 2 new fics. 3 of the 3 fics on this page '
          'are hoarded.',
        ),
        findsOneWidget,
      );
      expect(find.text('Stop'), findsNothing);
      expect(find.text('Go to next page'), findsOneWidget);
      await seconds(tester, 12);
      expect(phone.site.showing, historyList);
      expect(await shelfOf(2, 1), isNull);
    });

    testWidgets('“Stop” can be pressed while the server is being asked', (
      tester,
    ) async {
      await open(tester);
      hoard.holding = Completer();
      await press(tester, 'Hoard the other 2');
      await press(tester, everyPage);
      await tester.tap(find.text('Put on To read'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Hoarding every page…'), findsOneWidget);
      final stop = find.widgetWithText(FilledButton, 'Stop');
      expect(tester.widget<FilledButton>(stop).onPressed, isNotNull);
      await tester.tap(stop);
      hoard.holding!.complete();
      hoard.holding = null;
      await tester.pumpAndSettle();

      expect(find.text('Stop'), findsNothing);
      expect(find.textContaining('Stopped.'), findsOneWidget);
      await seconds(tester, 12);
      expect(phone.site.showing, historyList);
    });

    testWidgets('where its next page does not come, the bar says so', (
      tester,
    ) async {
      phone.site.pages.remove(historyPage(2));
      await open(tester);
      await hoardEveryPage(tester);

      await seconds(tester, 7);

      expect(
        find.text(
          'Stopped after 1 page: 2 new fics. The next page of the list '
          'did not come: open it again to go on from it.',
        ),
        findsOneWidget,
      );
      expect(find.byType(FilledButton), findsNothing);
    });

    testWidgets('where the site says it is asked too often, the bar says '
        'that', (tester) async {
      phone.site.put(historyPage(2), const TooOften());
      await open(tester);
      await hoardEveryPage(tester);

      await seconds(tester, 7);

      expect(
        find.text(
          'Stopped after 1 page: 2 new fics. The site says it is being '
          'asked too often: go on from the next page in a few minutes.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('leaving the reader while it is at it leaves nothing '
        'waiting', (tester) async {
      await open(tester);
      await hoardEveryPage(tester);

      await pressOn(tester, find.byTooltip('Open menu'));
      await press(tester, 'Close reader');
      await seconds(tester, 12);

      expect(await shelfOf(2, 1), isNull);
    });

    testWidgets('with a keyboard the box is reached before the shelves, '
        'and Space ticks it', (tester) async {
      await open(tester);
      await press(tester, 'Hoard the other 2');
      final box = find.widgetWithText(CheckboxListTile, everyPage);
      bool onBox() => Focus.of(
        tester.element(find.descendant(of: box, matching: find.byType(Text))),
      ).hasPrimaryFocus;

      for (var tabs = 0; tabs < 6 && !onBox(); tabs++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(onBox(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(box).value, isTrue);

      // The next stop is the first shelf.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text(turning), findsOneWidget);
      expect(await shelfOf(1, 1), Shelf.toRead);
    });
  });

  group('when nothing can be kept', () {
    testWidgets('because nobody is signed in, the chapter is still read, '
        'and the line says so and its button, named for what the line asks, '
        'leads to where one signs in', (tester) async {
      await read(tester, chapter(longWayNow, 4), kept: phoneWithServer());

      expect(find.text('Chapter 4'), findsOneWidget);
      expect(
        find.text('Sign in to Fic Hoard to keep your place here.'),
        findsOneWidget,
      );
      expect(find.text('Go back to Fic Hoard'), findsNothing);

      await press(tester, 'Sign in');

      // The app's own screen for it: a name and a password to give.
      expect(find.byType(ChapterView), findsNothing);
      expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets('because the server does not answer, the line says so, '
        'and asks again when told to', (tester) async {
      hoard.unreachable = true;
      await read(tester, chapter(longWayNow, 4));

      expect(
        find.text(
          'Fic Hoard could not be reached: your server did not answer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Chapter 4'), findsOneWidget);

      hoard.unreachable = false;
      await press(tester, 'Try again');
      await seconds(tester, 1);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
    });

    testWidgets("because the server says no, the line is the server's own "
        'sentence; because something in front of it answers in its place, '
        'what that answered', (tester) async {
      hoard.failing = const ApiError(
        status: 503,
        code: 'busy',
        message: 'The hoard is being moved. Try again in a minute.',
      );
      await read(tester, chapter(longWayNow, 4));

      expect(
        find.text(
          'Fic Hoard could not be reached: The hoard is being moved. Try '
          'again in a minute.',
        ),
        findsOneWidget,
      );

      hoard.failing = const Unreachable('a proxy', status: 502);
      await press(tester, 'Try again');
      await seconds(tester, 1);

      expect(
        find.text('Fic Hoard could not be reached: The server answered 502.'),
        findsOneWidget,
      );

      hoard.failing = null;
      await press(tester, 'Try again');
      await seconds(tester, 1);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
    });

    testWidgets('because the server stops answering while a chapter is '
        'read, the line comes back by itself to say so, once', (tester) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      await readOn(tester);
      expect(find.byKey(const ValueKey('menu')), findsNothing);
      const wrong =
          'Fic Hoard could not be reached: your server did not answer.';

      await seconds(tester, 5);
      hoard.unreachable = true;
      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      await seconds(tester, 1);

      expect(find.text(wrong), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Close reader'), findsNothing);

      // Read on regardless: it does not come back for the same thing.
      await tester.drag(find.byType(ChapterView), const Offset(0, 200));
      await tester.pumpAndSettle();
      expect(find.text(wrong), findsNothing);
      await seconds(tester, 3);
      expect(find.text(wrong), findsNothing);
    });
  });

  group('getting in and out', () {
    testWidgets('a fic opened from the hoard on a phone is read in the '
        'app, and closing the reader is back where it was opened', (
      tester,
    ) async {
      final list = Uri.parse(
        'https://archiveofourown.org/works/1234567/navigate#chapter-4',
      );
      phone.site.put(list, OtherPage(forward: chapter(longWayNow, 4)));
      await pumpApp(tester, hoard: hoard, store: store, reader: phone.reader);

      await pressOn(
        tester,
        onCard('The Long Way Round', 'Continue at chapter 4'),
      );
      await seconds(tester, 2);

      expect(opened, isEmpty);
      expect(phone.site.history, [ao3Chapter(longWayNow, 4)]);
      expect(find.text('Chapter 4'), findsOneWidget);
      // Nothing of the app's own places shows around the reader.
      expect(placesBar, findsNothing);
      await touchPage(tester);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      await touchPage(tester);

      await fromMenu(tester, 'Close reader');

      expect(find.byType(ChapterView), findsNothing);
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('the phone ending what showed the page (it wanted the '
        'memory) closes the reader, and the app is still there', (
      tester,
    ) async {
      await read(tester, chapter(longWayNow, 4, paragraphs: 60));
      expect(find.byType(ChapterView), findsOneWidget);

      phone.site.die();
      await tester.pumpAndSettle();

      expect(find.byType(ChapterView), findsNothing);
      expectOpenPlace(tester, 'Home');
      expect(tester.takeException(), isNull);

      // (Said twice, it is still one leaving.)
      phone.site.die();
      await tester.pumpAndSettle();
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('what was read shows on the hoard when the reader is '
        'closed', (tester) async {
      phone.site.put(
        Uri.parse(
          'https://archiveofourown.org/works/1234567/navigate#chapter-4',
        ),
        OtherPage(forward: chapter(longWayNow, 4)),
      );
      await pumpApp(tester, hoard: hoard, store: store, reader: phone.reader);
      await pressOn(
        tester,
        onCard('The Long Way Round', 'Continue at chapter 4'),
      );
      await seconds(tester, 8);
      await touchPage(tester);
      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);
      await touchPage(tester);

      await fromMenu(tester, 'Close reader');

      expect(
        onCard('The Long Way Round', 'Continue at chapter 5'),
        findsOneWidget,
      );
    });

    testWidgets('a link that is not a fic site’s still opens outside the '
        'app', (tester) async {
      final other = FakeHoard(contact: 'https://hoard.example/about');
      await pumpApp(
        tester,
        hoard: other,
        store: signedInPhone(other),
        location: '/account/privacy',
        reader: phone.reader,
      );

      await press(tester, 'Open the contact address');

      expect(opened, ['https://hoard.example/about']);
      expect(phone.windows, 0);
    });

    testWidgets('the phone’s back goes back a page of the site, and out '
        'of the reader when there is none', (tester) async {
      chapter(longWayNow, 5);
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
      );
      final router = GoRouter.of(tester.element(placesBar));
      unawaited(router.push(readAddress(chapter(longWayNow, 4))));
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      await press(tester, 'Go to next chapter');
      await seconds(tester, 1);
      expect(find.text('Chapter 5'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await seconds(tester, 1);
      expect(find.text('Chapter 4'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ChapterView), findsNothing);
      expectOpenPlace(tester, 'Hoard');
    });

    testWidgets('the phone putting the app out of its memory loses '
        'nothing: coming back is to the page that was on the screen, where '
        'the reader was in it, and the app is still under it', (tester) async {
      chapter(longWayNow, 5, paragraphs: 60);
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
      );
      final router = GoRouter.of(tester.element(placesBar));
      unawaited(
        router.push(readAddress(chapter(longWayNow, 4, paragraphs: 60))),
      );
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      await press(tester, 'Go to next chapter');
      await seconds(tester, 2);
      final position = scroll(tester);
      position.jumpTo((position.maxScrollExtent * 0.4).roundToDouble());
      await seconds(tester, 1);
      final was = scroll(tester).pixels;
      expect(was, greaterThan(0));

      await tester.restartAndRestore();
      await seconds(tester, 2);

      expect(find.text('Chapter 5'), findsOneWidget);
      expect(phone.site.showing, ao3Chapter(longWayNow, 5));
      expect(scroll(tester).pixels, was);
      expect(find.byKey(const ValueKey('menu')), findsNothing);

      await fromMenu(tester, 'Close reader');
      expectOpenPlace(tester, 'Hoard');
    });

    // (As a phone does it: the app is started anew, and is handed where
    // the reader was before it has found out who is signed in.)
    testWidgets('started anew by the phone, the app is back in the chapter '
        'once it knows who is signed in, with the app still under it', (
      tester,
    ) async {
      chapter(longWayNow, 5, paragraphs: 60);
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
      );
      final router = GoRouter.of(tester.element(placesBar));
      unawaited(
        router.push(readAddress(chapter(longWayNow, 4, paragraphs: 60))),
      );
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      expect(find.text('Chapter 4'), findsOneWidget);
      final kept = await tester.getRestorationData();

      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        reader: phone.reader,
        started: false,
      );
      await tester.restoreFrom(kept);
      await tester.pump();
      expect(find.text('Chapter 4'), findsNothing);
      await session.start();
      await seconds(tester, 2);

      expect(find.text('Chapter 4'), findsOneWidget);
      await fromMenu(tester, 'Close reader');
      expectOpenPlace(tester, 'Hoard');
    });

    testWidgets('started anew by the phone while the server does not '
        'answer, the reader is still back in the chapter; under it the app '
        'says the server does not answer, and its places are there when it '
        'does', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
      );
      final router = GoRouter.of(tester.element(placesBar));
      unawaited(
        router.push(readAddress(chapter(longWayNow, 4, paragraphs: 60))),
      );
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      expect(find.text('Chapter 4'), findsOneWidget);
      final kept = await tester.getRestorationData();

      hoard.unreachable = true;
      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        reader: phone.reader,
        started: false,
      );
      await tester.restoreFrom(kept);
      await session.start();
      await seconds(tester, 2);

      expect(find.text('Chapter 4'), findsOneWidget);
      await fromMenu(tester, 'Close reader');
      expect(find.text('Fic Hoard could not reach your server'), findsOne);

      hoard.unreachable = false;
      await press(tester, 'Try again');
      await seconds(tester, 1);
      expectOpenPlace(tester, 'Hoard');
    });

    testWidgets('a link that starts the app is read in it once the app '
        'knows who is signed in, and stays; the app is under it', (
      tester,
    ) async {
      final at = chapter(longWayNow, 4);

      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        reader: phone.reader,
        links: FakeLinks('$at'),
        started: false,
      );
      await seconds(tester, 1);
      expect(find.text('Chapter 4'), findsNothing);
      await session.start();
      // (The places come; then the link is taken; then its page loads.)
      await seconds(tester, 4);

      expect(find.text('Chapter 4'), findsOneWidget);
      await fromMenu(tester, 'Close reader');
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('a link to a fic’s page opened with the app, to start it, '
        'is read in it', (tester) async {
      final at = chapter(longWayNow, 4);

      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        reader: phone.reader,
        links: FakeLinks('$at'),
      );
      await seconds(tester, 1);

      expect(find.text('Chapter 4'), findsOneWidget);
      await touchPage(tester);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      await touchPage(tester);

      // Closed, the app is there under it.
      await fromMenu(tester, 'Close reader');
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('a link opened with the app while it is open is read over '
        'wherever the reader was, once', (tester) async {
      final links = FakeLinks();
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/account',
        reader: phone.reader,
        links: links,
      );
      expect(find.byType(ChapterView), findsNothing);

      links.open('${chapter(longWayNow, 4)}');
      await tester.pumpAndSettle();
      await seconds(tester, 1);

      expect(find.text('Chapter 4'), findsOneWidget);
      expect(await links.take(), isNull);

      // Closed, the reader is back in the app the link was pressed in;
      // and this app is where it was, for when it is next opened.
      expect(links.wentBack, 0);
      await fromMenu(tester, 'Close reader');
      expectOpenPlace(tester, 'Account');
      expect(phone.windows, 1);
      expect(links.wentBack, 1);
    });

    testWidgets('the phone’s Back out of a link opened from another app '
        'goes back to that app; out of a fic opened in this one, it does '
        'not', (tester) async {
      final links = FakeLinks('${chapter(longWayNow, 4)}');
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
        links: links,
      );
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      expect(find.text('Chapter 4'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expectOpenPlace(tester, 'Hoard');
      expect(links.wentBack, 1);

      // Opened from the hoard, the reader is left for the hoard.
      final router = GoRouter.of(tester.element(placesBar));
      unawaited(router.push(readAddress(chapter(longWayNow, 4))));
      await tester.pumpAndSettle();
      await seconds(tester, 1);
      await fromMenu(tester, 'Close reader');

      expectOpenPlace(tester, 'Hoard');
      expect(links.wentBack, 1);
    });

    testWidgets('a second link opened over a fic being read: only the one '
        'in front is looked at, until it is closed', (tester) async {
      chapter(studyInRain, 3);
      final links = FakeLinks();
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
        links: links,
      );
      links.open('${chapter(longWayNow, 4)}');
      await tester.pumpAndSettle();
      await seconds(tester, 2);
      var before = phone.site.looks;
      await seconds(tester, 5);
      expect(phone.site.looks - before, 5);

      links.open('${ao3Chapter(studyInRain, 3)}');
      await tester.pumpAndSettle();
      await seconds(tester, 2);
      expect(phone.windows, 2);
      before = phone.site.looks;
      await seconds(tester, 5);
      expect(phone.site.looks - before, 5);

      // (The one in front is closed by name: the stand-in site is one
      // site for both, and its Back would be a page back in it.)
      await fromMenu(tester, 'Close reader');
      expect(find.byType(ReaderPage), findsOneWidget);
      await seconds(tester, 2);
      before = phone.site.looks;
      await seconds(tester, 5);
      expect(phone.site.looks - before, 5);
      expect(links.wentBack, 1);
    });

    testWidgets('a link that is not a fic site’s, handed to the app, opens '
        'nothing', (tester) async {
      for (final other in [
        'https://example.org/works/1',
        'http://archiveofourown.org/works/1',
        'content://app.other/secret',
        'not a link at all',
      ]) {
        await pumpApp(
          tester,
          hoard: hoard,
          store: store,
          reader: phone.reader,
          links: FakeLinks(other),
        );

        expectOpenPlace(tester, 'Home');
      }
      expect(phone.windows, 0);
      expect(opened, isEmpty);
    });

    testWidgets('the reader opens only on a fic site’s page', (tester) async {
      for (final elsewhere in [
        'https://example.org/works/1',
        'http://archiveofourown.org/works/1',
        'javascript:alert(1)',
        '',
      ]) {
        await pumpApp(
          tester,
          hoard: hoard,
          store: store,
          location: Uri(
            path: '/read',
            queryParameters: {'url': elsewhere},
          ).toString(),
          reader: phone.reader,
        );

        expectOpenPlace(tester, 'Home');
      }
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/read',
        reader: phone.reader,
      );
      expectOpenPlace(tester, 'Home');
      expect(phone.windows, 0);
    });

    testWidgets('a device with no reader has none: a fic opens outside '
        'the app, and the reader’s address is the first screen', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: readAddress(chapter(longWayNow, 4)),
      );
      expectOpenPlace(tester, 'Home');

      await pressOn(
        tester,
        onCard('The Long Way Round', 'Continue at chapter 4'),
      );

      expect(opened, [
        'https://archiveofourown.org/works/1234567/navigate#chapter-4',
      ]);
    });
  });

  testWidgets('a chapter of a fic whose page says it is in another language '
      'than the app’s is told to a screen reader in that language', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final letters = {
      ...fic(id: '9001', title: 'Письма из ниоткуда'),
      'language': 'Русский',
    };

    await read(tester, chapter(letters, 2));

    expect(
      tester
          .getSemantics(says('The rain had not let up, in chapter 2.'))
          .getSemanticsData()
          .locale,
      const Locale('ru'),
    );
    handle.dispose();
  });
}
