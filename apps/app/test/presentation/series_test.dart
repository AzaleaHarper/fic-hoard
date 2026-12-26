// A fic's place in its series on its card, and the next part on Home.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

void main() {
  late FakeHoard hoard;

  setUp(() {
    useDevice('phone');
    hoard = FakeHoard();
  });

  const title = 'Next in the series';
  const two = 'The Lamplighter’s Apprentice';

  testWidgets('a card says which part of what its fic is, and opens the '
      'series', (tester) async {
    final phone = await seriesPhone(hoard, finished: [], kept: [lampTwo]);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    await pressOn(tester, onCard(two, 'Part 2 of The Baker Street Lamps'));

    expect(opened, ['https://archiveofourown.org/series/55']);
  });

  testWidgets('a screen reader is told it is a link, and where to', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final phone = await seriesPhone(hoard, finished: [], kept: [lampTwo]);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

    expect(
      tester.getSemantics(find.text('Part 2 of The Baker Street Lamps')),
      isSemantics(
        label: 'Part 2 of The Baker Street Lamps',
        hint: 'Open the series on its site',
        isLink: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('a fic of several series says the first, and all under More', (
    tester,
  ) async {
    final phone = await seriesPhone(hoard, finished: [], kept: [kettleYears]);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    expect(find.textContaining('Part 12 of'), findsOneWidget);
    expect(find.text('Part 104 of Winter Exchange 2025'), findsNothing);

    await openMore(tester, kettleYears['title'] as String);
    await press(tester, 'Part 104 of Winter Exchange 2025');

    expect(opened, ['https://archiveofourown.org/series/57']);
  });

  testWidgets('a long name is one line on the card, and whole under More', (
    tester,
  ) async {
    final phone = await seriesPhone(hoard, finished: [], kept: [kettleYears]);
    await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
    final name = find.textContaining('Part 12 of the kettle is always on');
    final line = tester.getSize(name).height;

    await openMore(tester, kettleYears['title'] as String);

    expect(name, findsNWidgets(2));
    expect(tester.getSize(name.first).height, line);
    expect(tester.getSize(name.last).height, greaterThan(line * 2));
  });

  testWidgets('a fic of no series says nothing of one', (tester) async {
    final phone = await seriesPhone(hoard, finished: [threeRooms]);
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(find.text(title), findsNothing);
    expect(find.textContaining('Part '), findsNothing);
  });

  testWidgets('a part finished: Home has the next one, ready to begin', (
    tester,
  ) async {
    final phone = await seriesPhone(
      hoard,
      finished: [lampOne],
      kept: [lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone);

    expect(find.text(title), findsOneWidget);
    expect(
      find.text('You finished A Lamp in the Window. Next:'),
      findsOneWidget,
    );
    await pressOn(tester, onCard(two, 'Start reading'));

    expect(opened.single, contains('/works/5502'));
  });

  testWidgets('one not hoarded is hoarded from there, and can be begun', (
    tester,
  ) async {
    final phone = await seriesPhone(
      hoard,
      finished: [lampOne],
      seen: [lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone);

    await press(tester, 'Hoard it');

    expect(find.text('Hoarded: To read.'), findsOneWidget);
    expect((await held(hoard, phone, idOf(lampTwo))).status, Shelf.toRead);
    expect(onCard(two, 'Start reading'), findsOneWidget);
  });

  testWidgets('one nobody has seen: the way to the page of the series, and the '
      'part itself once that has been open', (tester) async {
    final phone = await seriesPhone(hoard, finished: [lampOne]);
    await pumpApp(tester, hoard: hoard, store: phone);
    expect(find.text('Part 2 of The Baker Street Lamps'), findsOneWidget);

    await press(tester, 'Open the series');
    expect(opened, ['https://archiveofourown.org/series/55']);

    hoard.observe(lampTwo);
    await lookAwayAndBack(tester, hoard);

    expect(find.text('Open the series'), findsNothing);
    expect(find.text(two), findsOneWidget);
  });

  testWidgets('not wanted, it is not offered again', (tester) async {
    final phone = await seriesPhone(
      hoard,
      finished: [lampOne],
      seen: [lampTwo],
    );
    await pumpApp(tester, hoard: hoard, store: phone);

    await press(tester, "Don't offer this one");
    expect(find.text(title), findsNothing);
    expect(await phone.read(StoreKey.seriesPassed), contains('ao3:5501 55'));

    await pumpApp(tester, hoard: hoard, store: phone);

    expect(find.text('Just finished: want more like it?'), findsOneWidget);
    expect(find.text(title), findsNothing);
  });
}
