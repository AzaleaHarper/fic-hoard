// Fics downloaded to the phone for reading where there is no connection:
// downloaded from under More on a card, read from the phone (the reader shows
// the kept chapters as it shows a site's), saved as an EPUB, and taken
// off the phone again. The Reading shelf can be kept downloaded on Wi-Fi.
import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/reader/chapter_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  Future<void> manage(WidgetTester tester) => openMore(tester, _title);

  Future<void> download(WidgetTester tester) async {
    await pressOn(tester, onCard(_title, 'Download for offline reading'));
    // (The site's pages are read one after another, out of sight.)
    await pumpUntil(tester, () => keeping.ended(idOf(longWay)), 'the download');
  }

  Future<void> seconds(WidgetTester tester, int count) =>
      passSeconds(tester, hoard, count);

  testWidgets('a fic is downloaded from under More on its card: every chapter '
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

  testWidgets('a download whose site says it is being asked too often '
      'says so, and that it goes on by itself: which it does, once the '
      'site has been left alone a while', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    keeping.tooOften = true;

    await pressOn(tester, onCard(_title, 'Download for offline reading'));
    await tester.pumpAndSettle();

    expect(
      onCard(
        _title,
        'The site says it is being asked too often. The download goes on '
        'by itself in a few minutes.',
      ),
      findsOneWidget,
    );
    expect(onCard(_title, 'Stop the download'), findsOneWidget);
    expect(keeping.asked, isEmpty);

    keeping
      ..tooOften = false
      ..aloneOver();
    await pumpUntil(tester, () => keeping.ended(idOf(longWay)), 'the download');
    await tester.pumpAndSettle();

    expect(keeping.asked, hasLength(7));
    expect(
      find.descendant(
        of: cardOf(_title),
        matching: find.textContaining('Downloaded: 7 chapters'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a download waiting for a site left alone is stopped at once '
      'when the reader says', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    keeping.tooOften = true;
    await pressOn(tester, onCard(_title, 'Download for offline reading'));
    await tester.pumpAndSettle();

    await pressOn(tester, onCard(_title, 'Stop the download'));
    await tester.pumpAndSettle();

    expect(
      onCard(
        _title,
        'Not downloaded. Download it to read it where there is no '
        'connection.',
      ),
      findsOneWidget,
    );
    expect(onCard(_title, 'Download for offline reading'), findsOneWidget);
  });

  testWidgets('"Check for new chapters" says what it found: none, with when '
      'it looked; a new one is downloaded, and then nothing more is said', (
    tester,
  ) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);
    final nothingNew = find.descendant(
      of: cardOf(_title),
      matching: find.textContaining(
        RegExp(r'^Checked at \d{1,2}:\d\d( [AP]M)?: no new chapters\.$'),
      ),
    );
    expect(nothingNew, findsNothing, reason: 'a first download is no check');
    Future<void> check() async {
      keeping.asked.clear();
      await pressOn(tester, onCard(_title, 'Check for new chapters'));
      await pumpUntil(
        tester,
        () => keeping.downloads.checked(idOf(longWay)) != null,
        'the check',
      );
      await tester.pumpAndSettle();
    }

    await check();

    expect(keeping.asked, hasLength(1), reason: 'its last chapter, again');
    expect(nothingNew, findsOneWidget);
    // (Said to someone who cannot see it appear, too.)
    expect(
      tester
          .getSemantics(nothingNew)
          .getSemanticsData()
          .flagsCollection
          .isLiveRegion,
      isTrue,
    );

    // An eighth chapter is posted, which the server has not heard of.
    keeping.post(longWay, 8);
    await check();

    expect(nothingNew, findsNothing);
    expect(
      find.descendant(
        of: cardOf(_title),
        matching: find.textContaining('Downloaded: 8 chapters'),
      ),
      findsOneWidget,
    );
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
    await touchPage(tester);
    expect(find.text('View site page'), findsNothing);
    expect(find.text('Open in browser'), findsNothing);
  });

  testWidgets('with a connection, the fic opens on its site as ever; the '
      'downloaded copy is opened from under More', (tester) async {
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
    await pumpUntil(
      tester,
      () => keeping.ended(idOf(longWay)) && keeping.ended(idOf(paperBoats)),
      'both downloads',
    );

    expect(await store.read(StoreKey.keepReading), 'on');
    // On Reading: The Long Way Round, and Paper Boats (on another site,
    // which has nothing posted here).
    expect(
      keeping.copies.kept.keys.map((fic) => fic.siteWorkId),
      contains('1234567'),
    );
    expect(keeping.copies.kept[idOf(longWay)]!.count, 7);
  });

  testWidgets('when the server does not answer, the downloaded fics are '
      'read from the phone; what is read there is told the server when it '
      'answers again', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);

    // The phone is away from any connection, and the app opened again.
    hoard.unreachable = true;
    keeping.online = false;
    await hoardScreen(tester);
    expect(find.text('Fic Hoard could not reach your server'), findsOneWidget);
    expect(find.text('Downloaded to this phone'), findsOneWidget);

    await pressOn(tester, find.text('Read $_title'));
    await seconds(tester, 1);
    expect(find.text('The kept text of chapter 4.'), findsOneWidget);
    // (What the hoard said of the fic is what the phone kept.)
    await touchPage(tester);
    expect(find.text('Hoarded: Reading · chapter 3 of 7'), findsOneWidget);
    await touchPage(tester);

    await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
    await tester.pumpAndSettle();
    await seconds(tester, 5);
    await touchPage(tester);
    expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);
    // (Kept on the phone to tell the server.)
    expect(await store.read(StoreKey.outbox), contains('"chapter":4'));

    // Back home, the server answers again.
    hoard.unreachable = false;
    keeping.online = true;
    await press(tester, 'Close reader');
    await press(tester, 'Try again');
    await tester.pumpAndSettle();

    expect((await held(hoard, store, idOf(longWay))).lastChapter, 4);
    expect(find.text('Continue at chapter 5'), findsWidgets);
  });

  testWidgets('signing out with the server not answering asks first, saying '
      'the downloads are deleted; Cancel keeps them', (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);
    expect(keeping.copies.kept, isNotEmpty);

    hoard.unreachable = true;
    await pumpApp(tester, hoard: hoard, store: store, reader: phone.reader);
    await pressOn(tester, find.text('Sign out of this app instead'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Sign out without the server? The fic downloaded to this phone is '
        'deleted.',
      ),
      findsOneWidget,
    );
    await pressOn(tester, find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(keeping.copies.kept, isNotEmpty);
    expect(await store.read(StoreKey.token), isNotNull);

    await pressOn(tester, find.text('Sign out of this app instead'));
    await tester.pumpAndSettle();
    await pressOn(tester, find.text('Sign out anyway'));
    await tester.pumpAndSettle();
    expect(keeping.copies.kept, isEmpty);
    expect(await store.read(StoreKey.token), isNull);
  });

  testWidgets('signing out takes the downloads off the phone with the rest '
      "of what is the reader's own", (tester) async {
    await hoardScreen(tester);
    await manage(tester);
    await download(tester);
    expect(keeping.copies.kept, isNotEmpty);

    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/account',
      reader: phone.reader,
    );
    await pressOn(tester, find.text('Sign out').first);
    await tester.pumpAndSettle();

    // Asked first: it takes something off the phone.
    final asked = find.byType(AlertDialog);
    expect(
      find.descendant(
        of: asked,
        matching: find.text(
          'Sign out? The fic downloaded to this phone is deleted.',
        ),
      ),
      findsOneWidget,
    );
    await pressOn(tester, find.text('Cancel'));
    expect(keeping.copies.kept, isNotEmpty);
    expect(await store.read(StoreKey.token), isNotNull);

    await pressOn(tester, find.text('Sign out').first);
    await pressOn(
      tester,
      find.descendant(of: asked, matching: find.text('Sign out')),
    );

    expect(find.text('Signed out.'), findsOneWidget);
    expect(keeping.copies.kept, isEmpty);
    expect(keeping.copies.text, isEmpty);
    expect(await store.read(StoreKey.outbox), isNull);
  });

  testWidgets('signing out with nothing on the phone to lose is one press, '
      'as it was', (tester) async {
    await pumpApp(
      tester,
      hoard: hoard,
      store: store,
      location: '/account',
      reader: phone.reader,
    );

    await pressOn(tester, find.text('Sign out').first);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Signed out.'), findsOneWidget);
  });

  group('signed out by the server while away, with a chapter read from '
      'the phone', () {
    /// Chapter 4 is read with no connection; every sign-in is ended from
    /// somewhere else meanwhile; back home, the server answers and says
    /// so.
    Future<void> readAwayThenSignedOut(WidgetTester tester) async {
      await hoardScreen(tester);
      await manage(tester);
      await download(tester);

      hoard.unreachable = true;
      keeping.online = false;
      await hoardScreen(tester);
      await pressOn(tester, find.text('Read $_title'));
      await seconds(tester, 1);
      await tester.drag(find.byType(ChapterView), const Offset(0, -30000));
      await tester.pumpAndSettle();
      await seconds(tester, 5);
      await touchPage(tester);
      expect(find.text('Chapter 4 of 7 marked read.'), findsOneWidget);

      hoard
        ..unreachable = false
        ..endSignIns();
      keeping.online = true;
      await press(tester, 'Close reader');
      await press(tester, 'Try again');
      await tester.pumpAndSettle();
    }

    Future<void> signIn(WidgetTester tester, String username) async {
      await typeInto(tester, 'Username', username);
      await typeInto(tester, 'Password', 'correct horse battery');
      await press(tester, 'Sign in');
      await tester.pumpAndSettle();
    }

    testWidgets('what was read is still on the phone, and the way in says '
        'so; the downloads have gone with the sign-in. Signing in again '
        'tells the server', (tester) async {
      await readAwayThenSignedOut(tester);

      expect(find.text('You were signed out. Sign in again.'), findsOneWidget);
      expect(
        find.text(
          'What you read on this phone without the server is still here. '
          'It is told to the server when you sign in again.',
        ),
        findsOneWidget,
      );
      expect(keeping.copies.kept, isEmpty);
      final kept = await store.read(StoreKey.outbox);
      expect(kept, contains('"chapter":4'));
      expect(kept, isNot(contains('"known"')));

      await signIn(tester, 'reader');

      expect((await held(hoard, store, idOf(longWay))).lastChapter, 4);
      expect(await store.read(StoreKey.outbox), isNull);
      // (And the hoard on the screen is as the server now has it.)
      expect(find.text('Continue at chapter 5'), findsWidgets);
    });

    testWidgets('someone else who signs in on the phone is not told it: '
        'their own hoard stays as it was', (tester) async {
      // (Someone with the same fic in their hoard, at its start.)
      final other = hoard.client(token: hoard.join('someone-else'));
      await other.observe([longWayNow]);
      await other.hoard(idOf(longWay));
      await readAwayThenSignedOut(tester);

      await signIn(tester, 'someone-else');

      // (Asked with the sign-in the phone now holds: theirs.)
      expect((await held(hoard, store, idOf(longWay))).lastChapter, 0);
      expect(await store.read(StoreKey.outbox), isNull);
    });
  });
}
