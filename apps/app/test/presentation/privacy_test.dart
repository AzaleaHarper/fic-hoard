// The privacy page: what a server keeps and never keeps, readable from
// Account and, before there is an account, from the sign-in screen.

import 'dart:io';

import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/pump_app.dart';

const _headings = [
  'Privacy',
  'What is kept',
  'What is never kept',
  'Who can see it',
  'When your phone checks for new chapters',
  'What the people running this server can see and do',
  'Your controls',
];

/// The days the server keeps its note of a place signed in from
/// (apps/server/src/places.ts), read out of its source: the page names them.
int _theServersDays() {
  final source = File('../server/src/places.ts').readAsStringSync();
  final found = RegExp(
    r'^export const PLACE_DAYS = (\d+);$',
    multiLine: true,
  ).firstMatch(source);
  if (found == null) fail('PLACE_DAYS is not where it was');
  return int.parse(found[1]!);
}

void main() {
  setUp(() => useDevice('phone'));

  Future<void> open(WidgetTester tester, {String? contact}) {
    final hoard = FakeHoard(contact: contact);
    return pumpApp(
      tester,
      hoard: hoard,
      store: signedInPhone(hoard),
      location: '/account/privacy',
    );
  }

  group('for someone signed in', () {
    testWidgets('says each thing under a heading a screen reader can jump '
        'to', (tester) async {
      await open(tester);
      final handle = tester.ensureSemantics();

      for (final heading in _headings) {
        await reveal(tester, find.text(heading));
        expect(
          tester.getSemantics(find.text(heading)),
          isSemantics(isHeader: true),
          reason: heading,
        );
      }
      expectOpenPlace(tester, 'Account');
      handle.dispose();
    });

    testWidgets('says that fic text is never kept, and that nothing is '
        'tracked', (tester) async {
      await open(tester);

      await expectShown(
        tester,
        'No chapters and no author notes. Only what describes a fic: its '
        "title, authors, tags, counts and dates, and the author's own "
        'summary, with a link back to the site. A fic you download to read '
        'offline is kept on your phone alone, never sent here.',
      );
      await reveal(tester, find.textContaining('No adverts, no analytics'));
    });

    testWidgets('says what a phone that checks for new chapters asks, whom, '
        'and what the server learns', (tester) async {
      await open(tester);

      for (final said in [
        'each about once a day, or once a week after six months',
        'The site sees what it sees when you open the fic',
        'so you show as active on that day',
        'passes through nobody else',
      ]) {
        await reveal(tester, find.textContaining(said));
      }
    });

    testWidgets('says that a scrambled note of the address signed in from '
        'is kept, for as many days as the server keeps it', (tester) async {
      final days = _theServersDays();
      await open(tester);

      await expectShown(
        tester,
        'Each place you are signed in, and each device token: its name, '
        'when it was made and when it was last used. A sign-in unused for '
        '90 days is removed. For $days days after you sign in, a scrambled '
        'note of the network address you signed in from.',
      );
      await expectShown(
        tester,
        'No adverts, no analytics, no third-party scripts. Fic Hoard uses '
        'your network address to limit sign-in attempts. After you sign '
        'in, it keeps a scrambled note of that address for $days days, so '
        'someone guessing your password cannot lock you out. The web '
        'server it runs behind may keep its own logs: that is up to '
        'whoever runs this server.',
      );
    });

    testWidgets('says who can see the hoard, and what the people running '
        'the server can see and do', (tester) async {
      await open(tester);

      await reveal(tester, find.textContaining('Only you.'));
      await expectShown(
        tester,
        'Their screen shows your username, when you joined and were last '
        'active, who invited you, and the invites you have made with the '
        'reminders you wrote on them. It does not show your hoard, ratings '
        'or notes. They can sign you out, suspend your account, or delete '
        'it with everything in it.',
      );
      await expectShown(
        tester,
        'Whoever runs a server also controls the computer it is on. Use a '
        'server run by someone you trust, or run your own.',
      );
    });

    testWidgets('says that on a small server the catalogue can give a reader '
        'away, and keeps those fics after an account is deleted; and that '
        'what Browse reads of a fandom on FanFiction.Net can too', (
      tester,
    ) async {
      await open(tester);

      await expectShown(
        tester,
        'On a server with only a few readers, the catalogue can give you '
        'away. The fics you open with the app or the browser script, and '
        'those you add by link, go into it whether you hoard them or not, '
        'and Discover can show them to the others. With few readers, they '
        'may guess which were yours. Those fics stay in the catalogue after '
        'you delete your account. Browse also tells this server which '
        "characters and languages a FanFiction.Net fandom's page offers "
        'when it reads that page, so the others may guess which fandoms you '
        'browsed there.',
      );
    });

    testWidgets('lists sign-ins with device tokens, and how far into a '
        'chapter a reader is', (tester) async {
      await open(tester);

      await reveal(tester, find.text('Sign-ins and device tokens'));
      await reveal(
        tester,
        find.textContaining('how far you are into the next one'),
      );
    });

    testWidgets('ends by saying what Fic Hoard is', (tester) async {
      await open(tester);

      await expectShown(
        tester,
        'Fic Hoard is free, open-source software. Each server is run '
        'independently.',
      );
    });

    testWidgets('leads back to Account', (tester) async {
      await open(tester);

      await press(tester, 'Go back to Account');

      expect(find.text('Signed in as reader'), findsOneWidget);
    });

    testWidgets('the address it had in the old app opens it in a browser '
        'that has yet to hear from its server', (tester) async {
      final hoard = FakeHoard();
      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: signedInPhone(hoard),
        inBrowser: true,
        started: false,
        location: '/privacy',
      );

      await session.start();
      await tester.pumpAndSettle();

      expect(find.text('What is kept'), findsOneWidget);
      expect(find.text('Go back to Account'), findsOneWidget);
    });

    testWidgets('the address it had in the old app opens it', (tester) async {
      final hoard = FakeHoard();
      await pumpApp(
        tester,
        hoard: hoard,
        store: signedInPhone(hoard),
        location: '/privacy',
      );

      expect(find.text('What is kept'), findsOneWidget);
      expect(find.text('Go back to Account'), findsOneWidget);
    });
  });

  group('who to ask', () {
    testWidgets('is not said by a server that gives nobody', (tester) async {
      await open(tester);

      await expectNowhere(tester, find.text('Contact'));
    });

    testWidgets('given as an email address is said plainly, and opens the '
        "reader's mail", (tester) async {
      await open(tester, contact: 'mailto:keeper@hoard.example');

      await expectShown(
        tester,
        'The person running this server can be reached at: '
        'keeper@hoard.example',
      );
      await press(tester, 'Open the contact address');

      expect(opened, ['mailto:keeper@hoard.example']);
    });

    testWidgets('given as a page opens it', (tester) async {
      await open(tester, contact: 'https://hoard.example/about');

      await expectShown(
        tester,
        'The person running this server can be reached at: '
        'https://hoard.example/about',
      );
      await press(tester, 'Open the contact address');

      expect(opened, ['https://hoard.example/about']);
    });

    testWidgets('given in words is said, with nothing to open', (tester) async {
      await open(tester, contact: 'Ask in the reading group');

      await expectShown(
        tester,
        'The person running this server can be reached at: Ask in the '
        'reading group',
      );
      expect(find.text('Open the contact address'), findsNothing);
    });

    testWidgets('given as an address the app will not open is only said', (
      tester,
    ) async {
      await open(tester, contact: 'javascript:alert(1)');

      await reveal(tester, find.textContaining('can be reached at'));
      expect(find.text('Open the contact address'), findsNothing);
    });
  });

  group('for someone not signed in', () {
    late FakeHoard hoard;
    late MemoryStore phone;

    setUp(() {
      hoard = FakeHoard(contact: 'mailto:keeper@hoard.example');
      phone = phoneWithServer();
    });

    testWidgets('is a press away from the sign-in screen, and leads back to '
        'it with what was typed still there', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      await typeInto(tester, 'Username', 'wren');

      await press(tester, 'Read the privacy page');

      expect(find.text('What is kept'), findsOneWidget);
      await expectShown(
        tester,
        'The person running this server can be reached at: '
        'keeper@hoard.example',
      );

      await press(tester, 'Go back to sign in');

      expect(find.text('What is kept'), findsNothing);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Username'))
            .controller!
            .text,
        'wren',
      );
    });

    testWidgets('opened by its own address, leads to the sign-in screen', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/privacy');

      expect(find.text('What is kept'), findsOneWidget);

      await press(tester, 'Go back to sign in');

      expect(find.text('What is kept'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets('opened by its own address in a browser, it is the page '
        'that opens once the app has heard from its server, not the '
        'sign-in screen', (tester) async {
      final session = await pumpApp(
        tester,
        hoard: hoard,
        inBrowser: true,
        started: false,
        location: '/privacy',
      );
      expect(find.text('What is kept'), findsNothing);

      await session.start();
      await tester.pumpAndSettle();

      expect(find.text('What is kept'), findsOneWidget);
      expect(find.text('Sign in'), findsNothing);

      await press(tester, 'Go back to sign in');

      expect(find.text('What is kept'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets('it can be read while the server does not answer, by '
        'someone no sign-in is kept for', (tester) async {
      hoard.unreachable = true;

      await pumpApp(tester, hoard: hoard, store: phone, location: '/privacy');

      expect(find.text('What is kept'), findsOneWidget);

      await press(tester, 'Go back to sign in');

      expect(find.widgetWithText(TextField, 'Username'), findsOneWidget);
    });

    testWidgets('someone signed in whose server does not answer is told '
        'that first, and has the page once it does', (tester) async {
      final store = signedInPhone(hoard);
      hoard.unreachable = true;

      await pumpApp(tester, hoard: hoard, store: store, location: '/privacy');

      expect(
        find.text('Fic Hoard could not reach your server'),
        findsOneWidget,
      );

      hoard.unreachable = false;
      await press(tester, 'Try again');

      expect(find.text('What is kept'), findsOneWidget);
      expect(find.text('Go back to Account'), findsOneWidget);
    });

    testWidgets('a device with no server yet is asked for one first', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, location: '/privacy');

      expect(find.text('What is kept'), findsNothing);
      expect(find.text('Server address'), findsOneWidget);
    });
  });
}
