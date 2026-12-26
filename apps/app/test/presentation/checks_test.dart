// Having the phone check the reader's fics for new chapters while the app is
// closed: chosen in Account, and the notification that opens the hoard.
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/fic_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_checks.dart';
import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

const _check = 'Check my fics for new chapters';
const _mobile = 'Check for new chapters over mobile data';

void main() {
  late FakeHoard hoard;
  late MemoryStore store;
  late FakeChecks checks;
  late FakePhone phone;

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    store = await stockedPhone(hoard);
    checks = FakeChecks();
    phone = FakePhone()..checks = checks;
  });

  Future<void> open(WidgetTester tester, String location) => pumpApp(
    tester,
    hoard: hoard,
    store: store,
    location: location,
    reader: phone.reader,
  );

  SwitchListTile tile(WidgetTester tester, String name) =>
      tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, name));

  testWidgets('off until it is turned on, and the reader is asked about '
      'notifications only then', (tester) async {
    await open(tester, '/account');
    await reveal(tester, find.text(_mobile));
    expect(tile(tester, _check).value, isFalse);
    expect(tile(tester, _mobile).onChanged, isNull);
    expect(checks.asked, 0);
    expect(checks.keptOverMobile, isNull);

    await press(tester, _check);
    expect(checks.asked, 1);
    expect(checks.keptOverMobile, isFalse);
    expect(await store.read(StoreKey.checkFics), 'on');
    await expectShown(
      tester,
      'No check yet. Android chooses the moment, usually within a day.',
    );
    expect(find.text('Open notification settings'), findsNothing);

    await press(tester, _mobile);
    expect(checks.keptOverMobile, isTrue);

    await press(tester, _check);
    expect(checks.keptOverMobile, isNull);
    expect(await store.read(StoreKey.checkFics), isNull);
  });

  testWidgets('chosen before: the phone is asked again at the start, and the '
      'reader is not', (tester) async {
    await store.write(StoreKey.checkFics, 'on');
    await store.write(StoreKey.checkOverMobile, 'on');
    checks.allowed = true;
    await open(tester, '/');
    expect(checks.keptOverMobile, isTrue);
    expect(checks.asked, 0);
  });

  testWidgets('notifications refused: said, with the way to the phone’s '
      'settings; allowed there, it is said no more', (tester) async {
    checks.answers = false;
    await open(tester, '/account');
    await press(tester, _check);
    expect(checks.keptOverMobile, isFalse, reason: 'checked all the same');
    await press(tester, 'Open notification settings');
    expect(checks.settingsOpened, 1);

    checks.allowed = true;
    await lookAwayAndBack(tester, hoard);
    expect(find.text('Open notification settings'), findsNothing);
  });

  testWidgets('what the last check read is said, and a site that asks the '
      'reader something is opened to answer it', (tester) async {
    await store.write(StoreKey.checkFics, 'on');
    checks.allowed = true;
    await store.write(
      StoreKey.lastCheck,
      CheckRecord(
        at: DateTime(2026, 6, 15, 7, 40),
        read: 12,
        news: 2,
        unread: 1,
        asks: const {
          'ffn': (fics: 1, url: 'https://www.fanfiction.net/s/555/1/'),
        },
      ).toJson(),
    );
    await open(tester, '/account');
    await expectShown(
      tester,
      'Last check: Jun 15, 2026, 7:40 AM. 12 fics read; 2 fics have news.',
    );
    await expectShown(
      tester,
      '1 fic could not be read: the page is gone, or its site did not answer.',
    );
    await expectShown(
      tester,
      'FanFiction.Net asks something only you can answer, such as signing in '
      'or showing you are a person. 1 fic could not be checked.',
    );
    await press(tester, 'Answer on FanFiction.Net');
    expect(phone.site.shown.value?.host, 'www.fanfiction.net');
  });

  testWidgets('what came of the last check, whatever it read and whoever '
      'found the news', (tester) async {
    await store.write(StoreKey.checkFics, 'on');
    checks.allowed = true;
    await open(tester, '/account');
    await reveal(tester, find.text(_mobile));
    final at = DateTime(2026, 6, 15, 7, 40);
    const asks = {'ffn': (fics: 1, url: 'https://www.fanfiction.net/s/555/1/')};
    for (final (last, said) in [
      for (final (news, told) in [
        (0, ', nothing new.'),
        (1, '; 1 fic has news.'),
        (2, '; 2 fics have news.'),
      ]) ...[
        (
          CheckRecord(at: at, read: 0, news: news, nothingDue: true),
          'Nothing had to be read$told',
        ),
        (CheckRecord(at: at, read: 0, news: news), 'No fic was read$told'),
        (CheckRecord(at: at, read: 1, news: news), '1 fic read$told'),
        (CheckRecord(at: at, read: 3, news: news), '3 fics read$told'),
      ],
      // Not where the lines below it tell of fics that were not read.
      (
        CheckRecord(at: at, read: 0, news: 0, unread: 1, nothingDue: true),
        'No fic was read, nothing new.',
      ),
      (
        CheckRecord(at: at, read: 0, news: 0, asks: asks, nothingDue: true),
        'No fic was read, nothing new.',
      ),
    ]) {
      await store.write(StoreKey.lastCheck, last.toJson());
      checks.checked();
      await tester.pumpAndSettle();
      expect(
        find.text('Last check: Jun 15, 2026, 7:40 AM. $said'),
        findsOneWidget,
        reason: said,
      );
    }
  });

  testWidgets('what shows a page here too old to read any: said, with what to '
      'update by its own name, and not that pages are gone', (tester) async {
    await store.write(StoreKey.checkFics, 'on');
    checks.allowed = true;
    Future<void> came(String package) => store.write(
      StoreKey.lastCheck,
      CheckRecord(
        at: DateTime(2026, 6, 15, 7, 40),
        read: 0,
        news: 0,
        unread: 2,
        oldWebView: (package: package, version: 69),
      ).toJson(),
    );
    await came('com.google.android.webview');
    await open(tester, '/account');
    await expectShown(
      tester,
      "Fic Hoard cannot read your fics' pages on this phone as it is. It "
      "reads a fic site's pages with a part of Android called Android System "
      'WebView, and this phone has version 69 of it. Version 105 or newer is '
      'needed. Update it, and the next check reads them.',
    );
    expect(find.textContaining('the page is gone'), findsNothing);

    await came('com.android.chrome');
    checks.checked();
    await tester.pumpAndSettle();
    await expectShown(
      tester,
      "Fic Hoard cannot read your fics' pages on this phone as it is. On "
      "this phone it reads a fic site's pages with Chrome, and this phone has "
      'version 69 of it. Version 105 or newer is needed. Update Chrome, and '
      'the next check reads them.',
    );
  });

  testWidgets('signed out, the phone checks no more, and the choice is gone', (
    tester,
  ) async {
    await store.write(StoreKey.checkFics, 'on');
    await store.write(StoreKey.lastCheck, '{}');
    await open(tester, '/account');
    expect(checks.keptOverMobile, isFalse);
    await press(tester, 'Sign out');
    expect(checks.keptOverMobile, isNull);
    expect(await store.read(StoreKey.checkFics), isNull);
    expect(await store.read(StoreKey.lastCheck), isNull);
  });

  testWidgets('signed out by the server, found out at a start: the phone '
      'checks no more', (tester) async {
    await store.write(StoreKey.checkFics, 'on');
    checks.keptOverMobile = false;
    hoard.endSignIns();
    await open(tester, '/');
    expect(checks.keptOverMobile, isNull);
  });

  testWidgets('a device that cannot check offers nothing', (tester) async {
    await pumpApp(tester, hoard: hoard, store: store, location: '/account');
    expect(find.text(_check, skipOffstage: false), findsNothing);
  });

  // The titles on the hoard's screen, from the top.
  List<String> titles(WidgetTester tester) => [
    for (final card in tester.widgetList<FicCard>(find.byType(FicCard)))
      card.entry.work.title,
  ];

  testWidgets('a pressed notification opens the hoard with its fics on top, '
      'whatever shelf was shown, until the usual list is asked for', (
    tester,
  ) async {
    await open(tester, '/hoard');
    await pressOn(tester, shelfChip('Finished'));
    expect(titles(tester), ['Three Rooms']);
    goTo(tester, '/account');
    await tester.pumpAndSettle();

    checks.tap(['ffn:555']);
    await tester.pumpAndSettle();
    expect(addressOf(tester), '/hoard');
    expect(find.text('New in 1 fic'), findsOneWidget);
    expect(titles(tester).first, 'Paper Boats');
    await expectShown(tester, 'The rest of your hoard');
    expect(titles(tester).length, greaterThan(1));

    await press(tester, 'Show my usual list');
    expect(titles(tester), ['Three Rooms']);
    expect(find.text('New in 1 fic'), findsNothing);
  });

  testWidgets('choosing a shelf puts them back in their places too', (
    tester,
  ) async {
    await open(tester, '/hoard');
    checks.tap(['ffn:555']);
    await tester.pumpAndSettle();
    await pressOn(tester, shelfChip('Reading'));
    expect(find.text('New in 1 fic'), findsNothing);
    expect(titles(tester).first, isNot('Paper Boats'));
  });

  testWidgets('a notification that started the app is taken once', (
    tester,
  ) async {
    checks.tap(['ffn:555']);
    await open(tester, '/');
    expect(addressOf(tester), '/hoard');
    expect(titles(tester).first, 'Paper Boats');
    expect(await checks.takeTapped(), isNull);
  });

  testWidgets('of fics that are in this hoard no more, the hoard is shown as '
      'it always is', (tester) async {
    await open(tester, '/hoard');
    await pressOn(tester, shelfChip('Finished'));
    checks.tap(['ao3:0']);
    await tester.pumpAndSettle();
    expect(titles(tester), ['Three Rooms']);
    expect(find.text('Show my usual list'), findsNothing);
  });

  group('news that Home has shown', () {
    Future<void> posted(int chapters) =>
        hoard.client(token: hoard.join('writer')).observe([
          {...paperBoats, 'chaptersPosted': chapters},
        ]);

    testWidgets('counts as told, once checking is on', (tester) async {
      await posted(11);
      await open(tester, '/');
      expect(checks.kept, isNull);

      await store.write(StoreKey.checkFics, 'on');
      await open(tester, '/account');
      expect(checks.kept, isNull, reason: 'Home has not been open');
      await open(tester, '/');
      expect(checks.kept, contains('[11,false]'));
    });

    testWidgets('never undoes what a check has told since', (tester) async {
      await store.write(StoreKey.checkFics, 'on');
      await posted(11);
      final key = idOf(paperBoats);
      checks.kept = '{"${key.site}:${key.siteWorkId}":[12,true]}';
      await open(tester, '/');
      expect(checks.kept, contains('[12,true]'));
    });
  });

  testWidgets('a check the open app has made is shown: the last check, and '
      'the hoard', (tester) async {
    await store.write(StoreKey.checkFics, 'on');
    await open(tester, '/account');
    await reveal(tester, find.text(_mobile));
    expect(find.textContaining('Last check'), findsNothing);
    await store.write(
      StoreKey.lastCheck,
      CheckRecord(at: DateTime(2026, 6, 15, 7, 40), read: 3, news: 0).toJson(),
    );
    checks.checked();
    await tester.pumpAndSettle();
    expect(find.textContaining('Last check'), findsOneWidget);
  });
}
