// What is around the screens: coming back to the app, what the browser's
// tab says, the ways in and out when the server is not there, addresses
// the app does not have.

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fics.dart';
import '../helpers/pump_app.dart';

const _untoldBrowser =
    'Signed out of this browser. The server could not be told: use "Sign '
    'out everywhere else" from another sign-in to be sure.';
const _untoldApp =
    'Signed out of this app. The server could not be told: use "Sign out '
    'everywhere else" from another sign-in to be sure.';

/// What the browser's tab says (the innermost title is the one in force).
String tabTitle(WidgetTester tester) =>
    tester.widgetList<Title>(find.byType(Title)).last.title;

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() async {
    useDevice('phone');
    hoard = FakeHoard();
    phone = await stockedPhone(hoard);
  });

  Future<void> readElsewhere() async {
    final other = hoard.client(token: await phone.read(StoreKey.token));
    await other.progress(idOf(longWay), chapter: 5);
    other.close();
  }

  Future<void> lookAway(WidgetTester tester, Duration length) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    hoard.now = hoard.now.add(length);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  group('coming back to the app', () {
    testWidgets('shows what was read somewhere else meanwhile', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      expect(
        onCard('The Long Way Round', 'Mark chapter 4 read'),
        findsOneWidget,
      );
      await readElsewhere();

      await lookAway(tester, const Duration(minutes: 3));

      expect(
        onCard('The Long Way Round', 'Mark chapter 6 read'),
        findsOneWidget,
      );
      expect(find.text('Looking…'), findsNothing);
    });

    testWidgets('after only a glance away asks for nothing', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      await readElsewhere();

      await lookAway(tester, const Duration(seconds: 2));

      expect(
        onCard('The Long Way Round', 'Mark chapter 4 read'),
        findsOneWidget,
      );
    });

    testWidgets('to a server that does not answer leaves what was '
        'shown', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      hoard.unreachable = true;

      await lookAway(tester, const Duration(minutes: 3));

      expect(
        onCard('The Long Way Round', 'Mark chapter 4 read'),
        findsOneWidget,
      );
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('asks again what the account may do', (tester) async {
      final session = await pumpApp(tester, hoard: hoard, store: phone);
      expect(session.account!.invitesLeft, 0);
      hoard.invitesPerUser = 2;

      await lookAway(tester, const Duration(minutes: 3));

      expect(session.account!.invitesLeft, 2);
    });

    testWidgets('to a sign-in that was ended meanwhile asks to sign in, and '
        'says why', (tester) async {
      final session = await pumpApp(tester, hoard: hoard, store: phone);
      hoard.endSignIns();

      await lookAway(tester, const Duration(minutes: 3));

      expect(session.stage, SessionStage.signedOut);
      expect(find.text('You were signed out. Sign in again.'), findsOneWidget);
    });
  });

  group("what the browser's tab says", () {
    const titles = {
      '/': 'Home · Fic Hoard',
      '/discover': 'Discover · Fic Hoard',
      '/discover/browse': 'Browse · Discover · Fic Hoard',
      '/hoard': 'Your hoard · Fic Hoard',
      '/account': 'Account · Fic Hoard',
      '/account/import': 'Import fics · Fic Hoard',
      '/account/privacy': 'Privacy · Fic Hoard',
    };
    for (final MapEntry(key: address, value: title) in titles.entries) {
      testWidgets('at $address: $title', (tester) async {
        await pumpApp(
          tester,
          hoard: hoard,
          store: phone,
          location: address,
          inBrowser: true,
        );

        expect(tabTitle(tester), title);
      });
    }

    testWidgets('at /account/people: People · Fic Hoard', (tester) async {
      final run = FakeHoard(admins: {'reader'});
      await pumpApp(
        tester,
        hoard: run,
        store: signedInPhone(run),
        location: '/account/people',
      );

      expect(tabTitle(tester), 'People · Fic Hoard');
    });

    testWidgets('follows the reader from place to place, and out', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      expect(tabTitle(tester), 'Home · Fic Hoard');

      await pressOn(tester, placeCalled('Account'));
      expect(tabTitle(tester), 'Account · Fic Hoard');

      await press(tester, 'Sign out');
      expect(tabTitle(tester), 'Fic Hoard');
    });
  });

  group('the name of the app at the top', () {
    for (final device in ['phone', 'wide']) {
      testWidgets('goes to Home ($device)', (tester) async {
        useDevice(device);
        await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

        await pressOn(tester, find.byTooltip('Go to Home'));

        expectOpenPlace(tester, 'Home');
      });
    }
  });

  group('an address', () {
    testWidgets('the hoard had before it was called that still leads to '
        'it', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/library');

      expectOpenPlace(tester, 'Hoard');
      expect(find.text('Your hoard'), findsOneWidget);
    });

    for (final address in ['/nowhere', '/hoard/7/x', '/account/nothing']) {
      testWidgets('the app does not have ($address) is Home, not a dead '
          'end', (tester) async {
        await pumpApp(tester, hoard: hoard, store: phone, location: address);

        expectOpenPlace(tester, 'Home');
      });
    }

    testWidgets('the app does not have, asked for before signing in, is Home '
        'afterwards', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: '/nowhere',
      );

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', 'correct horse battery');
      await press(tester, 'Sign in');

      expectOpenPlace(tester, 'Home');
    });
  });

  group('signing out', () {
    testWidgets('is said on the way in', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

      await press(tester, 'Sign out');

      expect(find.text('Signed out.'), findsOneWidget);
    });

    for (final (inBrowser, said) in [
      (true, _untoldBrowser),
      (false, _untoldApp),
    ]) {
      testWidgets('while the server does not answer says the server was not '
          'told (${inBrowser ? 'browser' : 'app'})', (tester) async {
        final session = await pumpApp(
          tester,
          hoard: hoard,
          store: phone,
          location: '/account',
          inBrowser: inBrowser,
        );
        hoard.unreachable = true;

        await press(tester, 'Sign out');

        expect(session.stage, SessionStage.signedOut);
        expect(find.text(said), findsOneWidget);
        expect(await phone.read(StoreKey.token), isNull);
      });
    }

    testWidgets('what was said goes when the reader tries to sign in', (
      tester,
    ) async {
      await pumpApp(tester, hoard: hoard, store: phone, location: '/account');
      await press(tester, 'Sign out');

      await press(tester, 'Sign in');

      expect(find.text('Signed out.'), findsNothing);
      expect(find.text('Fill in every box first.'), findsOneWidget);
    });
  });

  group('a server that does not answer', () {
    for (final (inBrowser, way) in [
      (true, 'Sign out of this browser instead'),
      (false, 'Sign out of this app instead'),
    ]) {
      testWidgets('is not a dead end for someone signed in: "$way"', (
        tester,
      ) async {
        hoard.unreachable = true;
        final session = await pumpApp(
          tester,
          hoard: hoard,
          store: phone,
          inBrowser: inBrowser,
        );
        expect(session.stage, SessionStage.unreachable);

        await press(tester, way);

        expect(session.stage, SessionStage.signedOut);
        expect(
          find.text(inBrowser ? _untoldBrowser : _untoldApp),
          findsOneWidget,
        );
        expect(await phone.read(StoreKey.token), isNull);
      });
    }

    testWidgets('offers no signing out to someone who is not signed in', (
      tester,
    ) async {
      hoard.unreachable = true;
      await pumpApp(tester, hoard: hoard, inBrowser: true);

      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('Sign out of this'), findsNothing);
    });
  });

  group('why something did not work', () {
    final words = lookupAppLocalizations(const Locale('en'));

    test('no answer at all: the connection', () {
      expect(
        failureText(words, const Unreachable('no route')),
        'The server did not answer. Check your connection and try again.',
      );
    });

    test('an error from something in front of the server: the server', () {
      expect(
        failureText(words, const Unreachable('HTTP 502', status: 502)),
        'The server had a problem. Try again in a moment.',
      );
    });
  });

  group('dates', () {
    testWidgets("are written the way the reader's region writes them", (
      tester,
    ) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'GB');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpApp(tester, hoard: hoard, store: phone);

      expect(find.textContaining('(12 Jun 2026)'), findsWidgets);
      expect(find.textContaining('Jun 12, 2026'), findsNothing);
    });

    testWidgets("stay in the app's language where the region writes "
        'another', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpApp(tester, hoard: hoard, store: phone);

      expect(find.textContaining('(Jun 12, 2026)'), findsWidgets);
    });
  });

  group('what is written on a screen', () {
    Future<void> selectWord(WidgetTester tester, String text) async {
      final word = tester.getTopLeft(find.text(text)) + const Offset(12, 8);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      for (var click = 0; click < 2; click++) {
        await mouse.down(word);
        await tester.pump();
        await mouse.up();
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    testWidgets('in a browser can be selected and copied, as on any '
        'page', (tester) async {
      useDevice('wide');
      final copied = useClipboard(tester);
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/hoard',
        inBrowser: true,
      );

      await selectWord(tester, 'Your hoard');

      expect(copied, ['Your']);
    });

    testWidgets('in the app is left to the buttons, as in any app', (
      tester,
    ) async {
      useDevice('wide');
      final copied = useClipboard(tester);
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await selectWord(tester, 'Your hoard');

      expect(copied, isEmpty);
    });
  });

  group('an empty hoard', () {
    const hint =
        'On a phone: install this app from your browser menu, then use Share '
        'on any fic page.';

    testWidgets('in a browser says how sharing comes to work', (tester) async {
      final empty = FakeHoard();
      await pumpApp(
        tester,
        hoard: empty,
        store: signedInPhone(empty),
        inBrowser: true,
      );

      expect(find.text(hint), findsOneWidget);
    });

    testWidgets('in the app does not speak of installing it', (tester) async {
      final empty = FakeHoard();
      await pumpApp(tester, hoard: empty, store: signedInPhone(empty));

      expect(find.text('Your hoard is empty'), findsOneWidget);
      expect(find.text(hint), findsNothing);
      expect(find.textContaining('use Share'), findsNothing);
    });

    testWidgets('on a phone whose Share list has the app, says how to '
        'hoard from a fic’s page', (tester) async {
      final empty = FakeHoard();
      await pumpApp(
        tester,
        hoard: empty,
        store: signedInPhone(empty),
        shares: FakeShares(),
      );

      expect(
        find.text(
          'From a browser or another app: use Share on any fic page, and '
          'choose "Add to Fic Hoard".',
        ),
        findsOneWidget,
      );
      expect(find.text(hint), findsNothing);
    });

    testWidgets('a link that nothing on the device opens is said, not '
        'left as a press that did nothing', (tester) async {
      final hoard = FakeHoard();
      await pumpApp(
        tester,
        hoard: hoard,
        store: await stockedPhone(hoard),
        location: '/hoard',
        openLink: (address) async =>
            throw PlatformException(code: 'nothing_opens'),
      );

      await press(tester, 'The Long Way Round');

      expect(
        find.text('No app on this device can open that link.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a link shared while the hoard is showing another shelf is '
      'shown on the shelf it went to', (tester) async {
    stockCatalogue(hoard);
    await phone.write(StoreKey.hoardView, '{"shelf":"finished"}');

    await pumpApp(
      tester,
      hoard: hoard,
      store: phone,
      location: '/share?url=https%3A%2F%2Farchiveofourown.org%2Fworks%2F2',
    );

    expect(cardTitles(tester), contains('A Study in Rain'));
    expect((await held(hoard, phone, idOf(studyInRain))).status, Shelf.toRead);
  });
}
