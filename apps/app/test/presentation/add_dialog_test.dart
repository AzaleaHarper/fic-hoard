// "Hoard a fic": by its link, onto a shelf.

import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

const _link = 'https://archiveofourown.org/works/4242/chapters/9';
const _new = WorkId(site: 'ao3', siteWorkId: '4242');

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  Future<void> open(WidgetTester tester, {String device = 'phone'}) async {
    useDevice(device);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    await press(tester, 'Hoard a fic');
  }

  for (final device in devices.keys) {
    testWidgets('a link is hoarded on To read unless another shelf is '
        'chosen ($device)', (tester) async {
      await open(tester, device: device);

      await typeInto(tester, 'Link to the fic', _link);
      await press(tester, 'Hoard it');

      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(find.text('Link to the fic'), findsNothing);
      await expectSaid(tester, 'All, 6 fics');
      expect((await held(hoard, phone, _new)).status, Shelf.toRead);
    });
  }

  testWidgets('the shelf can be chosen while hoarding', (tester) async {
    await open(tester);

    await typeInto(tester, 'Link to the fic', _link);
    await choose(tester, 'Put it on', 'Reading');
    await press(tester, 'Hoard it');

    expect(find.text('Hoarded: Reading.'), findsOneWidget);
    expect((await held(hoard, phone, _new)).status, Shelf.reading);
  });

  testWidgets('only the shelves a fic starts on are offered', (tester) async {
    await open(tester);

    await pressOn(tester, find.byWidgetPredicate((w) => w is DropdownButton));

    expect(find.text('Waiting until it is finished'), findsOneWidget);
    expect(find.text('Finished'), findsNothing);
    expect(find.text('Dropped'), findsNothing);
  });

  testWidgets('what a share pastes (a title with the link in it) is '
      'understood', (tester) async {
    await open(tester);

    await typeInto(
      tester,
      'Link to the fic',
      'A Fine Story - Chapter 9 $_link via the Archive',
    );
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();

    expect(find.text('Hoarded: To read.'), findsOneWidget);
    expect(await held(hoard, phone, _new), isNotNull);
  });

  testWidgets('a fic already hoarded is left exactly as it is, and that is '
      'said', (tester) async {
    await open(tester);

    await typeInto(
      tester,
      'Link to the fic',
      'https://www.fanfiction.net/s/555/7/Paper-Boats',
    );
    await choose(tester, 'Put it on', 'Waiting until it is finished');
    await press(tester, 'Hoard it');

    expect(
      find.text('Already in your hoard, on Reading. Nothing was changed.'),
      findsOneWidget,
    );
    final entry = await held(hoard, phone, idOf(paperBoats));
    expect(entry.status, Shelf.reading);
    expect(entry.lastChapter, 2);
  });

  testWidgets('a link that is not a fic is said to be that, and stays to be '
      'corrected', (tester) async {
    await open(tester);

    await typeInto(tester, 'Link to the fic', 'https://example.org/a-page');
    await press(tester, 'Hoard it');

    expect(
      find.text(
        'That is not the link of a fic on Archive of Our Own or '
        'FanFiction.Net. Check it and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('https://example.org/a-page'), findsOneWidget);
    await expectSaid(tester, 'All, 5 fics');
  });

  testWidgets('nothing typed is said to be nothing', (tester) async {
    await open(tester);

    await press(tester, 'Hoard it');

    expect(find.text('Enter the link first.'), findsOneWidget);
  });

  testWidgets('a server that does not answer is said in the dialog, which '
      'stays', (tester) async {
    await open(tester);
    hoard.unreachable = true;

    await typeInto(tester, 'Link to the fic', _link);
    await press(tester, 'Hoard it');

    expect(
      find.text(
        'The server did not answer. Check your connection and try again.',
      ),
      findsOneWidget,
    );

    hoard.unreachable = false;
    await press(tester, 'Hoard it');

    expect(find.text('Hoarded: To read.'), findsOneWidget);
  });

  testWidgets('Cancel closes it and hoards nothing', (tester) async {
    await open(tester);

    await typeInto(tester, 'Link to the fic', _link);
    await press(tester, 'Cancel');

    expect(find.text('Link to the fic'), findsNothing);
    await expectSaid(tester, 'All, 5 fics');
  });
}
