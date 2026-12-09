// A link shared to the app (the web app's share target, a phone's share
// sheet), and an address asked for before the reader is in: both arrive
// where they were going.

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/hoard/share_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

const _password = 'correct horse battery';
const _link = 'https://archiveofourown.org/works/2';

String _share(Map<String, String> shared) =>
    Uri(path: '/share', queryParameters: shared).toString();

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
    stockCatalogue(hoard);
  });

  Future<List<Entry>> library() async {
    final client = hoard.client(token: await phone.read(StoreKey.token));
    return await client.library();
  }

  group('the link in what was shared', () {
    test('is the address, when there is one', () {
      expect(sharedLink({'url': ' $_link ', 'text': 'https://other'}), _link);
    });

    test('is found among the words that came with it', () {
      expect(
        sharedLink({'title': 'A Study in Rain', 'text': 'Read this: $_link !'}),
        _link,
      );
      expect(sharedLink({'title': 'See $_link', 'url': ''}), _link);
    });

    test('is nothing when nothing looks like a link', () {
      expect(sharedLink({'title': 'A Study in Rain', 'text': 'so good'}), null);
      expect(sharedLink({}), null);
    });
  });

  group('a link shared to the app', () {
    testWidgets('is hoarded, and the reader is shown their hoard and told', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'url': _link}),
      );

      expectOpenPlace(tester, 'Hoard');
      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(
        (await library()).map((entry) => entry.work.title),
        contains('A Study in Rain'),
      );
      expect(
        (await held(hoard, phone, idOf(studyInRain))).status,
        Shelf.toRead,
      );
    });

    testWidgets('is found in the words a share sheet sends with it', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({
          'title': 'A Study in Rain',
          'text': 'A Study in Rain - Archive of Our Own $_link',
        }),
      );

      expect(find.text('Hoarded: To read.'), findsOneWidget);
    });

    testWidgets('that is in the hoard already changes nothing, and says where '
        'it is', (tester) async {
      final before = await library();

      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({
          'url':
              'https://archiveofourown.org/works/${longWay['siteWorkId']}'
              '/chapters/31',
        }),
      );

      expect(
        find.text('Already in your hoard, on Reading. Nothing was changed.'),
        findsOneWidget,
      );
      expect(await library(), before);
    });

    testWidgets('with no link in it says so', (tester) async {
      final before = await library();

      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'title': 'A Study in Rain', 'text': 'so good'}),
      );

      expectOpenPlace(tester, 'Hoard');
      expect(
        find.text('There was no fic link in what was shared.'),
        findsOneWidget,
      );
      expect(await library(), before);
    });

    testWidgets('what went wrong stays until it is hidden (the reader was '
        'in another app when it happened), and looks like something that '
        'went wrong', (tester) async {
      const nothing = 'There was no fic link in what was shared.';
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'title': 'A Study in Rain', 'text': 'so good'}),
      );
      expect(find.text(nothing), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        const Color(0xFF7A1A14),
      );

      // By the test's clock, on purpose: the message does NOT go by itself.
      await tester.pump(const Duration(minutes: 5));
      await tester.pumpAndSettle();
      expect(find.text(nothing), findsOneWidget);

      await press(tester, 'Hide this message');

      expect(find.text(nothing), findsNothing);
    });

    testWidgets('what went well is said in the app’s own colour, and goes '
        'by itself', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'url': _link}),
      );
      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(find.text('Hide this message'), findsNothing);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).backgroundColor,
        const Color(0xFF2A1F45),
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Hoarded: To read.'), findsNothing);
    });

    testWidgets('what was said goes when the reader goes elsewhere: it '
        'belongs to the screen it was earned on', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'url': _link}),
      );
      expect(find.text('Hoarded: To read.'), findsOneWidget);

      // (Well inside the four seconds it would stay for by itself.)
      await pressOn(tester, placeCalled('Home'));

      expect(find.text('Hoarded: To read.'), findsNothing);
    });

    testWidgets("that is not a fic says so in the app's own words", (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'url': 'https://example.org/a-recipe'}),
      );

      expect(
        find.text(
          'That is not the link of a fic on Archive of Our Own, '
          'FanFiction.Net, SpaceBattles or Sufficient Velocity. Check it and '
          'try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('when the server does not answer says so', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'url': _link}),
        whenStarted: () => hoard.unreachable = true,
      );

      expect(
        find.text(
          'That did not work: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('is not shared again by coming back to the hoard', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: _share({'url': _link}),
      );
      final after = await library();

      await pressOn(tester, placeCalled('Home'));
      await pressOn(tester, placeCalled('Hoard'));

      expect(find.text('Looking…'), findsNothing);
      expect(await library(), after);
    });

    testWidgets('by someone not signed in is hoarded once they are', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: _share({'url': _link}),
      );
      expect(find.text('Sign in'), findsOneWidget);

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', _password);
      await press(tester, 'Sign in');

      expectOpenPlace(tester, 'Hoard');
      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(
        (await library()).map((entry) => entry.work.title),
        contains('A Study in Rain'),
      );
    });
  });

  group('a fic shared from another app on a phone', () {
    const said = 'A Study in Rain - Chapter 1 $_link';

    Future<Iterable<String>> hoarded() async =>
        (await library()).map((entry) => entry.work.title);

    testWidgets('to open the app is hoarded, and the reader is shown their '
        'hoard and told', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        shares: FakeShares(said),
      );

      expectOpenPlace(tester, 'Hoard');
      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(await hoarded(), contains('A Study in Rain'));
    });

    testWidgets('while the app is open, wherever the reader is in it, is '
        'hoarded then', (tester) async {
      final shares = FakeShares();
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        shares: shares,
      );
      expectOpenPlace(tester, 'Account');
      expect(await hoarded(), isNot(contains('A Study in Rain')));

      shares.share(said);
      await tester.pumpAndSettle();

      expectOpenPlace(tester, 'Hoard');
      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(await hoarded(), contains('A Study in Rain'));
    });

    testWidgets('is taken once: a second share is a second fic, and nothing '
        'is hoarded twice', (tester) async {
      final shares = FakeShares(said);
      await pumpApp(tester, hoard: hoard, store: phone, shares: shares);
      final after = (await library()).length;
      expect(await shares.take(), isNull);

      shares.share(
        'https://archiveofourown.org/works/${barricadeDays['siteWorkId']}',
      );
      await tester.pumpAndSettle();

      expect((await library()).length, after + 1);
      expect(await hoarded(), contains(barricadeDays['title']));
    });

    testWidgets('by someone not signed in is hoarded once they are', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        shares: FakeShares(said),
      );
      expect(find.text('Sign in'), findsOneWidget);

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', _password);
      await press(tester, 'Sign in');

      expectOpenPlace(tester, 'Hoard');
      expect(find.text('Hoarded: To read.'), findsOneWidget);
      expect(await hoarded(), contains('A Study in Rain'));
    });

    testWidgets('with nothing shared, the app opens where it always does', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, store: phone, shares: FakeShares());

      expectOpenPlace(tester, 'Home');
    });
  });

  group('an address asked for before the reader is in', () {
    Future<void> signIn(WidgetTester tester) async {
      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', _password);
      await press(tester, 'Sign in');
    }

    testWidgets('is where they arrive once they are', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: '/discover/browse',
      );
      expect(find.text('Sign in'), findsOneWidget);

      await signIn(tester);

      expectOpenPlace(tester, 'Discover');
      expect(find.text('Search the catalogue'), findsOneWidget);
    });

    testWidgets('survives a look at the privacy page on the way', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: '/hoard',
      );

      await press(tester, 'Read the privacy page');
      await press(tester, 'Go back to sign in');
      await signIn(tester);

      expectOpenPlace(tester, 'Hoard');
    });

    for (final outside in [
      '//elsewhere.example/hoard',
      'https://elsewhere.example/',
      r'/\elsewhere.example',
      '/sign-in',
      'hoard',
    ]) {
      testWidgets('is never somewhere outside the app ($outside)', (
        tester,
      ) async {
        await pumpApp(
          tester,
          hoard: hoard,
          store: phoneWithServer(),
          location: Uri(
            path: '/sign-in',
            queryParameters: {'from': outside},
          ).toString(),
        );

        await signIn(tester);

        expectOpenPlace(tester, 'Home');
        expect(opened, isEmpty);
      });
    }

    testWidgets('is not kept for whoever signs in after a sign-out', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

      await press(tester, 'Sign out');
      await signIn(tester);

      expectOpenPlace(tester, 'Home');
    });

    testWidgets('an invite link still brings its code to the form', (
      tester,
    ) async {
      final byInvite = FakeHoard(signup: Signup.invite)
        ..invite(code: 'welcome');
      await pumpApp(
        tester,
        hoard: byInvite,
        store: phoneWithServer(),
        location: '/?invite=welcome',
      );

      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Invite code'))
            .controller!
            .text,
        'welcome',
      );
    });
  });
}
