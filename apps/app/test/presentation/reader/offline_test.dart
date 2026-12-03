// Fics downloaded to the phone for reading where there is no connection:
// downloaded from Manage on a card, read from the phone (the reader shows
// the kept chapters as it shows a site's), saved as an EPUB, and taken
// off the phone again. The Reading shelf can be kept downloaded on Wi-Fi.
import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_offline.dart';
import '../../helpers/fake_site.dart';
import '../../helpers/fics.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/pump_reader.dart';

const _title = 'The Long Way Round';

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late FakePhone phone;
  late FakeKeeping keeping;

  setUpAll(loadReaderFonts);

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    await store.write(StoreKey.menuHint, 'shown');
    keeping = FakeKeeping();
    phone = FakePhone()..keeping = keeping;
    // (Seven chapters posted; the reader is at chapter 4.)
    keeping.post(longWay, 7);
  });

  Future<void> hoardScreen(WidgetTester tester) => pumpApp(
    tester,
    hoard: hoard,
    store: store,
    location: '/hoard',
    reader: phone.reader,
  );

  Future<void> manage(WidgetTester tester) => pressOn(
    tester,
    find.descendant(
      of: cardOf(_title),
      matching: find.textContaining('Manage'),
    ),
  );

  Future<void> download(WidgetTester tester) async {
    await pressOn(tester, onCard(_title, 'Download for offline reading'));
    // (The site's pages are read one after another, out of sight.)
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
  }

  Future<void> seconds(WidgetTester tester, int count) async {
    for (var second = 0; second < count; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
  }

  testWidgets('a fic is downloaded from Manage on its card: every chapter '
      'read from its site out of sight, and said to be on the phone', (
    tester,
  ) async {
    await hoardScreen(tester);
    await manage(tester);
    expect(
      onCard(
        _title,
        'Not downloaded. Download it to read it where there is no '
        'connection.',
      ),
      findsOneWidget,
    );

    await download(tester);

    expect(keeping.asked, hasLength(7));
    expect(
      find.descendant(
        of: cardOf(_title),
        matching: find.textContaining('Downloaded: 7 chapters'),
      ),
      findsOneWidget,
    );
    expect(onCard(_title, 'Read the downloaded copy'), findsOneWidget);
    expect(onCard(_title, 'Export as EPUB'), findsOneWidget);
    expect(phone.windows, 0, reason: 'no reader was opened for it');
  });

  testWidgets('with no connection, the fic opens from the phone where the '
      'reader is, a chapter at a time, and no site is asked', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);
    keeping
      ..online = false
      ..asked.clear();

    await pressOn(tester, onCard(_title, 'Continue at chapter 4'));
    await seconds(tester, 1);

    expect(find.byType(ChapterView), findsOneWidget);
    expect(find.text('The kept text of chapter 4.'), findsOneWidget);
    expect(phone.windows, 0, reason: "the site's page is not opened");

    await reveal(tester, find.text('Go to next chapter'));
    await press(tester, 'Go to next chapter');
    await seconds(tester, 1);
    expect(find.text('The kept text of chapter 5.'), findsOneWidget);
    expect(keeping.asked, isEmpty);

    // There is no site's page to look at: its menu does not offer one.
    await tester.tapAt(tester.getRect(find.byType(ChapterView)).center);
    await tester.pumpAndSettle();
    expect(find.text('View site page'), findsNothing);
    expect(find.text('Open in browser'), findsNothing);
  });

  testWidgets('with a connection, the fic opens on its site as ever; the '
      'downloaded copy is opened from Manage', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);

    await pressOn(tester, onCard(_title, 'Read the downloaded copy'));
    await seconds(tester, 1);
    expect(find.text('The kept text of chapter 4.'), findsOneWidget);
    expect(phone.windows, 0);
  });

  testWidgets('a download is saved as an EPUB named for the fic, and taken '
      'off the phone again', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);

    await pressOn(tester, onCard(_title, 'Export as EPUB'));
    expect(find.text('Saved as an EPUB.'), findsOneWidget);
    final saved = keeping.saved.single;
    expect(saved.name, '$_title.epub');
    expect(saved.type, 'application/epub+zip');
    expect(latin1.decode(saved.bytes.sublist(38, 58)), 'application/epub+zip');

    await pressOn(tester, onCard(_title, 'Remove the download'));
    expect(onCard(_title, 'Download for offline reading'), findsOneWidget);
    expect(keeping.copies.kept, isEmpty);
    expect(keeping.copies.text, isEmpty);
  });

  testWidgets('in a browser there is nothing of downloads', (tester) async {
    await pumpApp(tester, hoard: hoard, store: store, location: '/hoard');
    await manage(tester);
    expect(find.text('On this phone'), findsNothing);

    await pumpApp(tester, hoard: hoard, store: store, location: '/account');
    expect(find.text('Offline reading'), findsNothing);
  });

  testWidgets('the Reading shelf is kept downloaded on Wi-Fi, once chosen '
      'in Account', (tester) async {
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/account',
      reader: phone.reader,
    );
    expect(keeping.asked, isEmpty);
    await pressOn(tester, find.text('Keep my Reading shelf downloaded'));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();

    expect(await store.read(StoreKey.keepReading), 'on');
    // On Reading: The Long Way Round, and Paper Boats (on another site,
    // which has nothing posted here).
    expect(
      keeping.copies.kept.keys.map((fic) => fic.siteWorkId),
      contains('1234567'),
    );
    expect(keeping.copies.kept[idOf(longWay)]!.count, 7);
  });
}
