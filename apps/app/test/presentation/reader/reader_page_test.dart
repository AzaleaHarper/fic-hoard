// The reader on a phone: a fic read on its own site inside the app, with
// what the hoard has of it said underneath. (The site is a stand-in; the
// chapter is drawn by the app's own view.)

import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/reader/reader_settings.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:fic_hoard/presentation/reader/text_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/pump_reader.dart';

final Uri _search = Uri.parse(
  'https://archiveofourown.org/works/search?q=rain',
);
final Uri _second = Uri.parse(
  'https://archiveofourown.org/works/search?page=2&q=rain',
);

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late FakePhone phone;

  setUpAll(loadReaderFonts);

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    stockCatalogue(hoard);
    phone = FakePhone();
  });

  /// Time passes, the page being looked at once a second as it does.
  Future<void> seconds(WidgetTester tester, int count) async {
    for (var second = 0; second < count; second++) {
      hoard.now = hoard.now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  }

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

  ScrollPosition scroll(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(ChapterView),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  group('a chapter', () {
    testWidgets('is drawn by the app, and the line under it says where '
        'the reader is in the fic', (tester) async {
      await read(tester, chapter(longWay, 4, paragraphs: 60));

      expect(find.text('The Long Way Round'), findsOneWidget);
      expect(find.text('Chapter 4'), findsOneWidget);
      expect(
        find.textContaining('The rain had not let up, in chapter 4.'),
        findsOneWidget,
      );
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      expect(find.byTooltip('Close reader'), findsOneWidget);
      expect(find.text('Adjust text'), findsOneWidget);
      expect(find.text('View site page'), findsOneWidget);
      expect(find.text('Open in browser'), findsNothing);
      // The site's page is under the chapter, not something to press.
      expect(
        find.textContaining('The site’s page at').hitTestable(),
        findsNothing,
      );
    });

    testWidgets('is marked read once its end has been on screen, and that '
        'can be undone', (tester) async {
      await read(tester, chapter(longWay, 4, paragraphs: 60));

      await seconds(tester, 6);
      expect((await held_(longWay)).lastChapter, 3);

      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      expect(find.text('Go to next chapter'), findsOneWidget);
      await seconds(tester, 1);

      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);
      expect((await held_(longWay)).lastChapter, 4);

      await press(tester, 'Undo');

      expect(find.text('Undone: back at chapter 3 of 7.'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
      expect((await held_(longWay)).lastChapter, 3);
    });

    testWidgets('short enough to be all on screen is read after four '
        'seconds, not at once', (tester) async {
      await read(tester, chapter(longWay, 4));

      await seconds(tester, 2);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);

      await seconds(tester, 3);
      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);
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

    testWidgets('opens where the reader stopped in it, and offers its '
        'start', (tester) async {
      final api = hoard.client(token: await store.read(StoreKey.token));
      await api.keepPlace(idOf(longWay), chapter: 4, fraction: 0.425);

      await read(tester, chapter(longWay, 4, paragraphs: 60));
      await seconds(tester, 1);

      expect(
        find.text('Back where you stopped: 43% through chapter 4.'),
        findsOneWidget,
      );
      final position = scroll(tester);
      expect(
        position.pixels / position.maxScrollExtent,
        // (The line under the page has grown to say so, and the page is a
        // little shorter for it.)
        moreOrLessEquals(0.425, epsilon: 0.03),
      );

      await press(tester, 'Start chapter again');

      expect(scroll(tester).pixels, 0);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
    });

    testWidgets('has the reader’s place in it kept as they read, and '
        'when they put the app away', (tester) async {
      await read(tester, chapter(longWay, 4, paragraphs: 60));
      await seconds(tester, 1);
      final position = scroll(tester);

      position.jumpTo(position.maxScrollExtent * 0.3);
      await seconds(tester, 4);
      expect(
        (await held_(longWay)).place?.fraction,
        moreOrLessEquals(0.3, epsilon: 0.002),
      );

      position.jumpTo(position.maxScrollExtent * 0.6);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(
        (await held_(longWay)).place?.fraction,
        moreOrLessEquals(0.6, epsilon: 0.002),
      );

      // Put away, nothing is being read: time passing marks nothing.
      position.jumpTo(position.maxScrollExtent);
      await seconds(tester, 10);
      expect((await held_(longWay)).lastChapter, 3);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await seconds(tester, 2);
      expect((await held_(longWay)).lastChapter, 4);
    });

    testWidgets('goes on to the next chapter from its foot', (tester) async {
      chapter(longWay, 5);
      await read(tester, chapter(longWay, 4));

      await press(tester, 'Go to next chapter');
      await seconds(tester, 1);

      expect(find.text('Chapter 5'), findsOneWidget);
      expect(phone.site.showing, ao3Chapter(longWay, 5));
    });

    testWidgets('says “Loading…” until there is a chapter to draw', (
      tester,
    ) async {
      final at = chapter(longWay, 4);
      phone.site.blank = true;
      await read(tester, at);

      expect(find.text('Loading…'), findsOneWidget);
      // Nothing to adjust yet.
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Adjust text'))
            .onPressed,
        isNull,
      );

      phone.site.blank = false;
      await seconds(tester, 1);

      expect(find.text('Loading…'), findsNothing);
      expect(find.text('Chapter 4'), findsOneWidget);
    });
  });

  group('how the text looks', () {
    testWidgets('is changed under the chapter, seen at once, and kept', (
      tester,
    ) async {
      await read(tester, chapter(longWay, 4, paragraphs: 60));
      final before = styleOf(tester, 'Nobody minded.').fontSize;

      await press(tester, 'Adjust text');
      expect(find.text('How the text looks'), findsOneWidget);
      expect(find.byType(ChapterView), findsOneWidget);
      // The line gives way to the settings while they are open.
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Make text larger'));
      await tester.pumpAndSettle();

      expect(styleOf(tester, 'Nobody minded.').fontSize, before! + 1);
      expect((await ReaderSettings.load(store)).look.size, 19);

      await press(tester, 'Close');
      expect(find.byType(TextPanel), findsNothing);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
    });

    testWidgets('is as it was left, the next time a fic is opened', (
      tester,
    ) async {
      final kept = await ReaderSettings.load(store);
      kept.look = kept.look.but(size: 24);
      await kept.kept;

      await read(tester, chapter(longWay, 4));

      expect(styleOf(tester, 'Nobody minded.').fontSize, 24);
    });

    testWidgets('is put away by the phone’s back, before anything else', (
      tester,
    ) async {
      await read(tester, chapter(longWay, 4));
      await press(tester, 'Adjust text');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(TextPanel), findsNothing);
      expect(find.byType(ChapterView), findsOneWidget);
    });
  });

  group('the site’s own page', () {
    testWidgets('is shown instead of the chapter when the reader asks, '
        'and that is how the next fic opens', (tester) async {
      await read(tester, chapter(longWay, 4));

      await press(tester, 'View site page');

      expect(find.byType(ChapterView), findsNothing);
      expect(
        find.text('The site’s page at ${ao3Chapter(longWay, 4)}').hitTestable(),
        findsOneWidget,
      );
      expect(find.text('Use reader view'), findsOneWidget);
      expect(find.text('Adjust text'), findsNothing);
      expect(find.text('Open in browser'), findsOneWidget);
      expect((await ReaderSettings.load(store)).prefersReaderView, isFalse);

      await press(tester, 'Use reader view');

      expect(find.byType(ChapterView), findsOneWidget);
      expect((await ReaderSettings.load(store)).prefersReaderView, isTrue);
    });

    testWidgets('is opened in the phone’s browser when asked', (tester) async {
      await read(tester, chapter(longWay, 4));
      await press(tester, 'View site page');

      await press(tester, 'Open in browser');

      expect(phone.inBrowser, [ao3Chapter(longWay, 4)]);
      expect(phone.outside, isEmpty);
    });

    testWidgets('says so when the phone has no browser', (tester) async {
      phone.noBrowser = true;
      await read(tester, chapter(longWay, 4));
      await press(tester, 'View site page');

      await press(tester, 'Open in browser');

      expect(
        find.text('No app on this device can open that link.'),
        findsOneWidget,
      );
    });

    testWidgets('is what shows when the site wants something first, with '
        'a line saying why', (tester) async {
      final at = ao3Chapter(longWay, 4);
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
      expect(find.text('Use reader view'), findsNothing);
    });

    testWidgets('has what it wants said or asked put to the reader', (
      tester,
    ) async {
      await read(tester, chapter(longWay, 4));
      await press(tester, 'View site page');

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

    testWidgets('cannot send the reader to a browser by itself: a touch '
        'does', (tester) async {
      final at = chapter(longWay, 4);
      await read(tester, at);
      await press(tester, 'View site page');
      final elsewhere = Uri.parse('https://example.org/the-writers-blog');

      phone.site.leaveFor(elsewhere);
      expect(phone.outside, isEmpty);

      await tester.tap(find.text('The site’s page at $at'));
      phone.site.leaveFor(elsewhere);

      expect(phone.outside, [elsewhere]);
    });
  });

  group('a list of fics', () {
    final listed = [longWay, studyInRain, oldRoads, elsewhere, barricadeDays];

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
      expect(find.text('Use reader view'), findsNothing);
      expect(find.text('Open in browser'), findsOneWidget);
      expect(phone.site.marks!.keys, {'1234567', '31'});
    });

    testWidgets('is hoarded whole, on the shelf the reader chooses', (
      tester,
    ) async {
      list();
      await read(tester, _search);
      await seconds(tester, 1);

      await press(tester, 'Hoard the other 3');
      expect(find.text('Put these 3 fics on which shelf?'), findsOneWidget);
      await press(tester, 'Put on Waiting until it is finished');

      expect(
        find.text('5 of the 5 fics on this page are hoarded.'),
        findsOneWidget,
      );
      expect(find.text('Hoard the other 3'), findsNothing);
      expect((await held_(studyInRain)).status, Shelf.waiting);
      expect((await held_(longWay)).status, Shelf.reading);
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
          fics: [Listed(idOf(longWay), longWay)],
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

  group('when nothing can be kept', () {
    testWidgets('because nobody is signed in, the chapter is still read, '
        'and the line says so and leads back to the app', (tester) async {
      await read(tester, chapter(longWay, 4), kept: phoneWithServer());

      expect(find.text('Chapter 4'), findsOneWidget);
      expect(
        find.text('Sign in to Fic Hoard to keep your place here.'),
        findsOneWidget,
      );

      await press(tester, 'Go back to Fic Hoard');

      expect(find.text('Sign in'), findsOneWidget);
      expect(find.byType(ChapterView), findsNothing);
    });

    testWidgets('because the server does not answer, the line says so, '
        'and asks again when told to', (tester) async {
      hoard.unreachable = true;
      await read(tester, chapter(longWay, 4));

      expect(
        find.text(
          'That did not work: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Chapter 4'), findsOneWidget);

      hoard.unreachable = false;
      await press(tester, 'Try again');
      await seconds(tester, 1);

      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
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
      phone.site.put(list, OtherPage(forward: chapter(longWay, 4)));
      await pumpApp(tester, hoard: hoard, store: store, reader: phone.reader);

      await pressOn(
        tester,
        onCard('The Long Way Round', 'Continue at chapter 4'),
      );
      await seconds(tester, 2);

      expect(opened, isEmpty);
      expect(phone.site.history, [ao3Chapter(longWay, 4)]);
      expect(find.text('Chapter 4'), findsOneWidget);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
      // Nothing of the app's own places shows around the reader.
      expect(placesBar, findsNothing);

      await pressOn(tester, find.byTooltip('Close reader'));

      expect(find.byType(ChapterView), findsNothing);
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('what was read shows on the hoard when the reader is '
        'closed', (tester) async {
      phone.site.put(
        Uri.parse(
          'https://archiveofourown.org/works/1234567/navigate#chapter-4',
        ),
        OtherPage(forward: chapter(longWay, 4)),
      );
      await pumpApp(tester, hoard: hoard, store: store, reader: phone.reader);
      await pressOn(
        tester,
        onCard('The Long Way Round', 'Continue at chapter 4'),
      );
      await seconds(tester, 8);
      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);

      await pressOn(tester, find.byTooltip('Close reader'));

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
      chapter(longWay, 5);
      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        location: '/hoard',
        reader: phone.reader,
      );
      final router = GoRouter.of(tester.element(placesBar));
      unawaited(router.push(readAddress(chapter(longWay, 4))));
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

    testWidgets('a link to a fic’s page opened with the app, to start it, '
        'is read in it', (tester) async {
      final at = chapter(longWay, 4);

      await pumpApp(
        tester,
        hoard: hoard,
        store: store,
        reader: phone.reader,
        links: FakeLinks('$at'),
      );
      await seconds(tester, 1);

      expect(find.text('Chapter 4'), findsOneWidget);
      expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);

      // Closed, the app is there under it.
      await pressOn(tester, find.byTooltip('Close reader'));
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

      links.open('${chapter(longWay, 4)}');
      await tester.pumpAndSettle();
      await seconds(tester, 1);

      expect(find.text('Chapter 4'), findsOneWidget);
      expect(await links.take(), isNull);

      await pressOn(tester, find.byTooltip('Close reader'));
      expectOpenPlace(tester, 'Account');
      expect(phone.windows, 1);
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
        location: readAddress(chapter(longWay, 4)),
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
}
