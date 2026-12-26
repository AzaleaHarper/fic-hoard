// Home: what is new, what to carry on with, what was just finished.

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  testWidgets('an empty hoard says so, and offers the way to fill it', (
    tester,
  ) async {
    final empty = FakeHoard();
    await pumpApp(tester, hoard: empty, store: signedInPhone(empty));

    expect(find.text('Your hoard is empty'), findsOneWidget);

    await press(tester, 'Hoard your first fic');

    expect(find.text('Link to the fic'), findsOneWidget);
  });

  testWidgets('what is new comes first, then what to carry on with, then '
      'what was just finished', (tester) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(find.text('New since you last looked'), findsOneWidget);
    // What is new, with how much there is of it to read.
    expect(
      onCard('The Long Way Round', '2 new chapters · 14,650 words'),
      findsOneWidget,
    );
    expect(
      onCard('The Long Way Round', 'Chapter 3 of 7 · 4 chapters to read'),
      findsOneWidget,
    );
    for (final line in [
      'In progress · updated 3 days ago',
      'by quillfeather · Sherlock Holmes - Arthur Conan Doyle',
    ]) {
      expect(onCard('The Long Way Round', line), findsOneWidget, reason: line);
    }

    await reveal(tester, find.text('Continue reading'));
    expect(
      onCard('Paper Boats', 'Chapter 2 of 10 · 8 chapters to read'),
      findsOneWidget,
    );

    await reveal(tester, find.text('Just finished: want more like it?'));
    await reveal(tester, find.text("Don't ask about this one"));
    expect(
      onCard(
        'Three Rooms',
        'You finished it Jun 13, 2026 · 3 chapters · 9,800 words',
      ),
      findsOneWidget,
    );

    // In that order down the screen: what is new leads.
    final down = [
      for (final title in [
        'New since you last looked',
        'Continue reading',
        'Just finished: want more like it?',
      ])
        await depthOf(tester, find.text(title)),
    ];
    expect(down, orderedEquals([...down]..sort()));
    expect(down.toSet(), hasLength(3));
  });

  testWidgets('Home says how many fics have something new', (tester) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(
      find.descendant(of: placesBar, matching: find.text('1')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('1 fic with something new')),
      findsOneWidget,
    );
  });

  testWidgets('the one thing to do with a fic is read it: where the reader '
      'is, on its site', (tester) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    await pressOn(
      tester,
      onCard('The Long Way Round', 'Continue at chapter 4'),
    );
    await press(tester, 'The Long Way Round');

    expect(opened, [
      'https://archiveofourown.org/works/1234567/navigate#chapter-4',
      'https://archiveofourown.org/works/1234567',
    ]);
  });

  testWidgets('a chapter read is counted, on the card and on the server', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    await openMore(tester, 'The Long Way Round');
    await pressOn(tester, onCard('The Long Way Round', 'Mark chapter 4 read'));

    expect(
      onCard('The Long Way Round', 'Chapter 4 of 7 · 3 chapters to read'),
      findsOneWidget,
    );
    expect(
      onCard('The Long Way Round', 'Continue at chapter 5'),
      findsOneWidget,
    );
    expect((await held(hoard, phone, idOf(longWay))).lastChapter, 4);
  });

  testWidgets('marked as seen, a fic with news is simply being read', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    await press(tester, 'Mark as seen');

    expect(
      find.text(
        'Nothing new. Fics on your shelves appear here when they get new '
        'chapters or are completed.',
      ),
      findsOneWidget,
    );
    expect(find.text('2 new chapters'), findsNothing);
    expect(cardTitles(tester).take(2), ['The Long Way Round', 'Paper Boats']);
    expect(find.bySemanticsLabel(RegExp('with something new')), findsNothing);
    expect((await held(hoard, phone, idOf(longWay))).newChapters, 0);
  });

  testWidgets('with several fics new, all can be marked seen at once', (
    tester,
  ) async {
    await hoard.client().observe([
      fic(
        site: 'ffn',
        id: '555',
        title: 'Paper Boats',
        chapters: 11,
        updatedAt: '2026-06-14',
      ),
    ]);
    await pumpApp(tester, hoard: hoard, store: phone);
    expect(
      find.bySemanticsLabel(RegExp('2 fics with something new')),
      findsOneWidget,
    );

    await press(tester, 'Mark all as seen');

    expect(
      find.text('All marked as seen. The fics stay in your hoard.'),
      findsOneWidget,
    );
    expect(find.text('Mark as seen'), findsNothing);
    expect(cardTitles(tester).take(2), ['The Long Way Round', 'Paper Boats']);
  });

  testWidgets('with one fic new there is nothing to mark "all" of', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(find.text('Mark all as seen'), findsNothing);
  });

  testWidgets('a fic just finished offers the way to its kudos button: its '
      'page on its site is opened there, and nothing else is done', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester, hoard: hoard, store: phone);
    final leave = onCard('Three Rooms', 'Leave kudos on its site');
    await reveal(tester, leave);
    expect(find.text('Leave kudos on its site'), findsOneWidget);
    expect(
      tester.getSemantics(leave),
      isSemantics(
        label: 'Leave kudos on its site: Three Rooms',
        isButton: true,
      ),
    );

    await pressOn(tester, leave);

    expect(opened, ['https://archiveofourown.org/works/777#feedback']);
    // (Whether they did is between them and the site: the card stays.)
    expect(leave, findsOneWidget);
    // Under More it is not there a second time.
    await openMore(tester, 'Three Rooms');
    expect(leave, findsOneWidget);
    handle.dispose();
  });

  testWidgets('"more like this" about a fic just finished is noted, and not '
      'asked again', (tester) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    await pressOn(tester, onCard('Three Rooms', 'More like this'));

    expect(find.text('Noted: more like this.'), findsOneWidget);
    expect(find.text('Just finished: want more like it?'), findsNothing);
    expect((await held(hoard, phone, idOf(threeRooms))).signal, Steer.more);
  });

  testWidgets('"don\'t ask" is kept: not asked now, nor at the next start', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    await pressOn(tester, onCard('Three Rooms', "Don't ask about this one"));

    expect(find.text('Just finished: want more like it?'), findsNothing);
    expect(await phone.read(StoreKey.asked), contains('ao3:777'));

    await pumpApp(tester, hoard: hoard, store: phone);

    expect(find.text('New since you last looked'), findsOneWidget);
    expect(find.text('Just finished: want more like it?'), findsNothing);
  });

  group('with several fics just finished', () {
    setUp(() async {
      hoard = FakeHoard();
      phone = await seriesPhone(hoard, finished: [threeRooms, studyInRain]);
    });

    testWidgets('"don\'t ask" on a card is about that fic alone, and is '
        'called by its name', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpApp(tester, hoard: hoard, store: phone);
      final stop = onCard('Three Rooms', "Don't ask about this one");
      await reveal(tester, stop);
      expect(
        tester.getSemantics(stop),
        isSemantics(
          label: "Don't ask about this one: Three Rooms",
          isButton: true,
        ),
      );

      await pressOn(tester, stop);

      expect(cardOf('Three Rooms'), findsNothing);
      await reveal(tester, cardOf('A Study in Rain'));
      expect(find.text('Just finished: want more like it?'), findsOneWidget);
      expect(await phone.read(StoreKey.asked), '["ao3:777"]');
      // (Of one fic, its own card asks: nothing is left to answer for.)
      expect(find.text("Don't ask about these"), findsNothing);
      handle.dispose();
    });

    testWidgets('one press after them answers for all', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);

      await press(tester, "Don't ask about these");

      expect(find.text('Just finished: want more like it?'), findsNothing);
      expect(
        await phone.read(StoreKey.asked),
        allOf(contains('ao3:777'), contains('ao3:2')),
      );
    });
  });

  testWidgets('a finished fic known only by its link can be left unasked '
      'too: nothing else is asked about it', (tester) async {
    final bare = FakeHoard();
    phone = signedInPhone(bare);
    final api = bare.client(token: await phone.read(StoreKey.token));
    await api.hoard(unopened, shelf: Shelf.finished);
    await pumpApp(tester, hoard: bare, store: phone);
    await reveal(tester, find.text("Don't ask about this one"));
    expect(find.text('More like this'), findsNothing);

    await press(tester, "Don't ask about this one");

    expect(find.text('Just finished: want more like it?'), findsNothing);
  });

  testWidgets('caught up on everything, the reader is pointed at To read', (
    tester,
  ) async {
    final api = hoard.client(token: await phone.read(StoreKey.token));
    await api.markSeen();
    await api.progress(idOf(longWay), chapter: 7);
    await api.progress(idOf(paperBoats), chapter: 10);
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(
      find.text('You are caught up on everything you are reading.'),
      findsOneWidget,
    );

    await press(tester, 'Pick something from To read');

    expectOpenPlace(tester, 'Hoard');
    expect(cardTitles(tester), ['']);
    expect(find.text('https://archiveofourown.org/works/999'), findsOneWidget);
  });

  testWidgets('what is being read with new chapters is said to be above', (
    tester,
  ) async {
    final api = hoard.client(token: await phone.read(StoreKey.token));
    await api.progress(idOf(paperBoats), chapter: 10);
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(
      find.text(
        'Nothing else in progress: what you are reading is above, with its '
        'new chapters.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a server that stops answering is said, and nothing changes', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone);
    hoard.unreachable = true;

    await openMore(tester, 'The Long Way Round');
    await pressOn(tester, onCard('The Long Way Round', 'Mark chapter 4 read'));

    expect(
      find.text(
        'That did not work: The server did not answer. Check your '
        'connection and try again.',
      ),
      findsOneWidget,
    );
    expect(
      onCard('The Long Way Round', 'Chapter 3 of 7 · 4 chapters to read'),
      findsOneWidget,
    );
  });

  testWidgets('signed out on another device, the app asks to sign in again', (
    tester,
  ) async {
    final session = await pumpApp(tester, hoard: hoard, store: phone);
    hoard.endSignIns();

    await openMore(tester, 'The Long Way Round');
    await pressOn(tester, onCard('The Long Way Round', 'Mark chapter 4 read'));

    expect(session.stage, SessionStage.signedOut);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('You were signed out. Sign in again.'), findsOneWidget);
    expect(await phone.read(StoreKey.token), isNull);
  });

  testWidgets('a hoard that cannot be fetched is said, and fetched again '
      'when asked', (tester) async {
    await pumpApp(
      tester,
      hoard: hoard,
      store: phone,
      whenStarted: () => hoard.unreachable = true,
    );

    expect(find.textContaining('Your hoard could not be fetched.'), findsOne);

    hoard.unreachable = false;
    await press(tester, 'Try again');

    expect(find.text('New since you last looked'), findsOneWidget);
  });

  testWidgets('signing in again opens the hoard as it comes: nothing '
      'searched for, no shelf chosen, left over from before', (tester) async {
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await pressOn(tester, shelfChip('To read'));
    await typeInto(tester, 'Search your hoard', 'boats');
    await tester.pumpAndSettle();
    expect(find.text('No fics match your search and filters.'), findsOneWidget);

    await pressOn(tester, placeCalled('Account'));
    await press(tester, 'Sign out');
    await typeInto(tester, 'Username', 'reader');
    await typeInto(tester, 'Password', 'correct horse battery');
    await press(tester, 'Sign in');
    await pressOn(tester, placeCalled('Hoard'));

    expect(typingIn(tester, 'Search your hoard').textEditingValue.text, '');
    expect(find.textContaining('Showing'), findsNothing);
    expect(await allCardTitles(tester), hasLength(5));
  });

  testWidgets("the next reader of this phone sees none of the last one's "
      'hoard', (tester) async {
    hoard.join('another');
    await phone.write(StoreKey.asked, '["ao3:777"]');
    await phone.write(StoreKey.hoardView, '{"shelf":"finished"}');
    await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

    await press(tester, 'Sign out');
    await typeInto(tester, 'Username', 'another');
    await typeInto(tester, 'Password', 'correct horse battery');
    await press(tester, 'Sign in');

    expect(find.text('Your hoard is empty'), findsOneWidget);
    expect(await phone.read(StoreKey.asked), isNull);
    expect(await phone.read(StoreKey.hoardView), isNull);
  });

  testWidgets('a card opened under More stays open while it is used', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone);

    await openMore(tester, 'The Long Way Round');
    await pressOn(tester, find.byTooltip('4 stars').first);

    expect(find.text('Your rating'), findsOneWidget);
    expect((await held(hoard, phone, idOf(longWay))).rating, 4);
  });
}
