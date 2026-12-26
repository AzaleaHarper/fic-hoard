// "Your reading": the reader's own reading in numbers, and what is said of
// what the numbers leave out.

import 'dart:async';

import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';
import '../helpers/screens.dart';

/// What is said of the month, fandom, pairing or tag called [name].
Finder _of(String name, String said) => find.descendant(
  of: find.ancestor(
    of: find.text(name),
    matching: find.byKey(const Key('listed')),
  ),
  matching: find.text(said),
);

void main() {
  setUp(() => useDevice('phone'));

  Future<void> expectSaid(WidgetTester tester, Finder what) async {
    await reveal(tester, what);
    expect(what, findsOneWidget);
  }

  testWidgets('is opened from Account, and leads back there', (tester) async {
    final hoard = FakeHoard();
    await pumpApp(
      tester,
      hoard: hoard,
      store: signedInPhone(hoard),
      location: '/account',
    );

    await press(tester, 'See your reading in numbers');
    expect(find.text('Nothing read yet'), findsOneWidget);

    await press(tester, 'Go back to Account');
    expect(find.text('See your reading in numbers'), findsOneWidget);
  });

  testWidgets('says since when it counts, and what came of it by month', (
    tester,
  ) async {
    await showReading(tester, readForMonths);

    expect(
      find.text(
        'Counted from what this server has written down since Jan 9, 2026, '
        'when your account was made. Only you can see it.',
      ),
      findsOneWidget,
    );
    await expectSaid(tester, find.text('4 fics finished'));
    await expectSaid(tester, find.text('41 chapters read'));
    await expectSaid(tester, find.text('188,600 words in the fics finished'));
    await expectSaid(
      tester,
      find.text(
        'The longest: The Lighthouse Keeper Counts the Ships, 118,400 words',
      ),
    );
    await expectSaid(
      tester,
      _of('June 2026', '1 fic finished (9,800 words) · 1 chapter read'),
    );
    await expectSaid(
      tester,
      _of('May 2026', '1 fic finished (52,300 words) · 16 chapters read'),
    );
    await expectSaid(
      tester,
      _of('March 2026 to April 2026', 'Nothing marked read'),
    );
    await expectSaid(tester, _of('January 2026', '9 chapters read'));
    await expectSaid(
      tester,
      _of('Month not known', '1 fic finished (8,100 words)'),
    );
  });

  testWidgets('says what the numbers leave out, where they leave it out', (
    tester,
  ) async {
    await showReading(tester, readForMonths);

    await expectSaid(
      tester,
      find.text(
        '1 fic was already finished when you hoarded it. When you read it is '
        'not known, so it stands under "Month not known".',
      ),
    );
    await expectSaid(
      tester,
      find.text('2 chapters you had read before an import are not counted.'),
    );
    expect(find.textContaining('length of'), findsNothing);
  });

  testWidgets('does not speak of an import to someone who made none', (
    tester,
  ) async {
    await showReading(tester, readALittle);

    await expectSaid(tester, find.text('No fic finished yet'));
    expect(find.text('5 chapters read'), findsWidgets);
    await expectSaid(tester, _of('June 2026', '5 chapters read'));
    await reveal(tester, find.textContaining('A fic you unhoard'));
    expect(find.textContaining('import'), findsNothing);
    expect(find.textContaining('already finished when'), findsNothing);
    expect(find.text('Month not known'), findsNothing);
    expect(find.textContaining('The longest'), findsNothing);
  });

  testWidgets('shows the first five tags, and all of them when asked', (
    tester,
  ) async {
    await showReading(tester, readForMonths);
    await reveal(tester, find.text('Show all 9 tags'));
    expect(find.text('Dragons'), findsNothing);

    await press(tester, 'Show all 9 tags');
    await expectSaid(tester, find.text('Dragons'));

    await press(tester, 'Show fewer tags');
    expect(find.text('Dragons'), findsNothing);
  });

  testWidgets('shows a year of months, and every month when asked', (
    tester,
  ) async {
    final story = fic(chapters: 40, planned: null);
    await showReading(tester, since: DateTime.utc(2025, 2, 3), (
      hoard,
      api,
    ) async {
      await api.observe([story]);
      for (var month = 2; month <= 17; month++) {
        hoard.now = DateTime.utc(2025, month, 5);
        await api.progress(idOf(story), chapter: month);
      }
    });
    await reveal(tester, find.text('Show every month'));
    expect(find.text('June 2025'), findsNothing);

    await press(tester, 'Show every month');
    await expectSaid(tester, _of('June 2025', '1 chapter read'));
    await expectSaid(tester, _of('February 2025', '2 chapters read'));

    await press(tester, 'Show fewer months');
    expect(find.text('February 2025'), findsNothing);
  });

  testWidgets('is counted again at each visit, and stays while it is', (
    tester,
  ) async {
    final hoard = await showReading(tester, readALittle);
    await press(tester, 'Go back to Account');
    final elsewhere = hoard.client(
      token: (await hoard.client().signIn(
        username: 'reader',
        password: 'correct horse battery',
      )).token,
    );
    await elsewhere.progress(idOf(longWay), chapter: 5);
    final answer = hoard.holding = Completer<void>();

    await reveal(tester, find.text('See your reading in numbers'));
    await tester.tap(find.text('See your reading in numbers'));
    await tester.pump();
    // By the test's clock, on purpose: "Looking…" does NOT come while the
    // numbers are already there.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('5 chapters read'), findsWidgets);
    expect(find.text('Looking…'), findsNothing);

    hoard.holding = null;
    answer.complete();
    await tester.pumpAndSettle();
    await expectSaid(tester, find.text('7 chapters read').first);
  });

  testWidgets('a server that does not answer can be asked again', (
    tester,
  ) async {
    final hoard = await showReading(
      tester,
      readALittle,
      failing: const Unreachable('no route'),
    );
    expect(
      find.textContaining('Could not count your reading:'),
      findsOneWidget,
    );

    hoard.failing = null;
    await press(tester, 'Try again');

    expect(find.text('No fic finished yet'), findsOneWidget);
  });

  testWidgets('a server from before it could be asked is said to be, and is '
      'not asked again', (tester) async {
    await showReading(tester, null, failing: serverWithoutReads);

    expect(
      find.text(
        'Your server cannot do this yet: it needs a newer version of Fic '
        'Hoard.',
      ),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('each month and name is one thing to a screen reader, with '
      'what was read', (tester) async {
    await showReading(tester, readALittle);
    final handle = tester.ensureSemantics();

    await reveal(tester, find.text('June 2026'));
    expect(
      tester.getSemantics(find.text('June 2026')).label,
      'June 2026\n5 chapters read',
    );
    handle.dispose();
  });

  testWidgets('a fic with nothing read of it names nothing', (tester) async {
    await showReading(tester, (hoard, api) async {
      await readALittle(hoard, api);
      await api.observe([threeRooms]);
      await api.hoard(idOf(threeRooms), shelf: Shelf.toRead);
    });

    await reveal(tester, find.text('By fandom'));
    expect(find.text('Les Misérables - Victor Hugo'), findsNothing);
  });
}
