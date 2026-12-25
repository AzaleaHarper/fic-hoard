// What is around the screens: coming back to the app, what the browser's
// tab says, the ways in and out when the server is not there, addresses
// the app does not have.

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:fic_hoard/presentation/shared/focus_ring.dart';
import 'package:fic_hoard/presentation/shell/app_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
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

  // Each step a phone takes on the way out of an app and back into it (a
  // screen that listens for them is told no step it could not be).
  Future<void> lookAway(WidgetTester tester, Duration length) async {
    const away = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    away.forEach(tester.binding.handleAppLifecycleStateChanged);
    hoard.now = hoard.now.add(length);
    [
      ...away.reversed.skip(1),
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
  }

  group('coming back to the app', () {
    testWidgets('shows what was read somewhere else meanwhile', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      expect(
        find.descendant(
          of: cardOf('The Long Way Round'),
          matching: find.textContaining('Chapter 3 of 7'),
        ),
        findsOneWidget,
      );
      await readElsewhere();

      await lookAway(tester, const Duration(minutes: 3));

      expect(
        find.descendant(
          of: cardOf('The Long Way Round'),
          matching: find.textContaining('Chapter 5 of 7'),
        ),
        findsOneWidget,
      );
      expect(find.text('Looking…'), findsNothing);
    });

    testWidgets('after only a glance away asks for nothing', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      await readElsewhere();

      // By the test's clock, on purpose: after a glance away, nothing is
      // asked.
      await lookAway(tester, const Duration(seconds: 2));

      expect(
        find.descendant(
          of: cardOf('The Long Way Round'),
          matching: find.textContaining('Chapter 3 of 7'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('to a server that does not answer leaves what was '
        'shown', (tester) async {
      await pumpApp(tester, hoard: hoard, store: phone);
      hoard.unreachable = true;

      await lookAway(tester, const Duration(minutes: 3));

      expect(
        find.descendant(
          of: cardOf('The Long Way Round'),
          matching: find.textContaining('Chapter 3 of 7'),
        ),
        findsOneWidget,
      );
      expectOpenPlace(tester, 'Home');
    });

    testWidgets('shows the searches saved on another device meanwhile', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/discover/browse',
      );
      expect(find.text('Saved searches'), findsNothing);
      final other = hoard.client(token: await phone.read(StoreKey.token));
      await other.keepSearch(
        const SavedSearch(
          name: 'Moths',
          query: BrowseQuery(q: 'moth'),
        ),
      );
      other.close();

      await lookAway(tester, const Duration(minutes: 3));

      await expectShown(tester, 'Saved searches');
      await reveal(tester, find.text('Moths'));
      expect(find.text('Moths'), findsOneWidget);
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
      expect(tabTitle(tester), 'Sign in · Fic Hoard');
    });

    testWidgets('before the reader is in, which screen it is: choosing the '
        'server, signing in, creating an account', (tester) async {
      await pumpApp(tester);
      expect(tabTitle(tester), 'Your server · Fic Hoard');

      await typeInto(tester, 'Server address', 'hoard.example');
      await press(tester, 'Connect');
      expect(tabTitle(tester), 'Sign in · Fic Hoard');

      await press(tester, 'New here? Create an account');
      expect(tabTitle(tester), 'Create account · Fic Hoard');
    });

    testWidgets('with the server not answering: Server not answering · Fic '
        'Hoard', (tester) async {
      hoard.unreachable = true;
      await pumpApp(tester, hoard: hoard, store: phone);

      expect(tabTitle(tester), 'Server not answering · Fic Hoard');
    });

    testWidgets('the privacy page read before signing in: Privacy · Fic '
        'Hoard', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: '/privacy',
        inBrowser: true,
      );

      expect(find.text('Go back to sign in'), findsOneWidget);
      expect(tabTitle(tester), 'Privacy · Fic Hoard');
    });
  });

  group('the name of the app at the top', () {
    for (final device in ['phone', 'wide']) {
      testWidgets('goes to Home ($device)', (tester) async {
        useDevice(device);
        await pumpApp(tester, hoard: hoard, store: phone, location: '/account');

        await pressOn(tester, tipped('Go to Home'));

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

    testWidgets('is no reason not to show the way in to someone who is not '
        'signed in: trying it says the server did not answer, and it works '
        'once it does', (tester) async {
      hoard
        ..join('reader')
        ..unreachable = true;
      await pumpApp(tester, hoard: hoard, inBrowser: true);

      expect(find.text('Fic Hoard could not reach your server'), findsNothing);
      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', 'correct horse battery');
      await press(tester, 'Sign in');
      expect(
        find.text(
          'The server did not answer. Check your connection and try again.',
        ),
        findsOneWidget,
      );

      hoard.unreachable = false;
      await press(tester, 'Sign in');

      expect(placesBar, findsOneWidget);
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
      // (The hoard: its first card is of a fic finished, and says when.)
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      expect(find.textContaining('13 Jun 2026'), findsWidgets);
      expect(find.textContaining('Jun 13, 2026'), findsNothing);
    });

    testWidgets("stay in the app's language where the region writes "
        'another', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      expect(find.textContaining('Jun 13, 2026'), findsWidgets);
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

    testWidgets('in the app too, with a mouse', (tester) async {
      useDevice('wide');
      final copied = useClipboard(tester);
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await selectWord(tester, 'Your hoard');

      expect(copied, ['Your']);
    });

    testWidgets('on a phone, by a long press on a word, which the phone '
        'then offers to copy', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      useDevice('phone');
      final copied = useClipboard(tester);
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await tester.longPressAt(
        tester.getTopLeft(find.text('Your hoard')) + const Offset(12, 8),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();

      expect(copied, ['Your']);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('the phone’s Back', () {
    /// What the app tells the phone when Back has nowhere to go in it.
    List<String> useLeaving(WidgetTester tester) {
      final left = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemNavigator.pop') left.add(call.method);
          return null;
        });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      return left;
    }

    Future<void> back(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    testWidgets('goes back through the places the way the reader came, '
        'each as it was left, and only then leaves the app', (tester) async {
      useDevice('phone');
      final left = useLeaving(tester);
      await pumpApp(tester, hoard: hoard, store: phone);
      await pressOn(tester, placeCalled('Hoard'));
      await pressOn(tester, placeCalled('Account'));
      await press(tester, 'Import fics');
      expect(find.text('From a list or a file'), findsOneWidget);
      await pressOn(tester, placeCalled('Discover'));

      await back(tester);
      expectOpenPlace(tester, 'Account');
      // As it was left: on the screen inside it.
      expect(find.text('From a list or a file'), findsOneWidget);

      // Back closes that screen first, as anywhere.
      await back(tester);
      expectOpenPlace(tester, 'Account');
      expect(find.text('From a list or a file'), findsNothing);
      expect(find.text('Import fics'), findsOneWidget);

      await back(tester);
      expectOpenPlace(tester, 'Hoard');

      await back(tester);
      expectOpenPlace(tester, 'Home');
      expect(left, isEmpty);

      await back(tester);
      expect(left, ['SystemNavigator.pop']);
    });

    testWidgets('leaves the app at once from the place it opened in', (
      tester,
    ) async {
      useDevice('phone');
      final left = useLeaving(tester);
      await pumpApp(tester, hoard: hoard, store: phone);

      await back(tester);

      expect(left, ['SystemNavigator.pop']);
    });

    testWidgets('pressing the open place again is not a step to go back '
        'through', (tester) async {
      useDevice('phone');
      final left = useLeaving(tester);
      await pumpApp(tester, hoard: hoard, store: phone);
      await pressOn(tester, placeCalled('Hoard'));
      await pressOn(tester, placeCalled('Hoard'));

      await back(tester);
      expectOpenPlace(tester, 'Home');

      await back(tester);
      expect(left, ['SystemNavigator.pop']);
    });

    testWidgets('a place gone back to and left again is a step once '
        'more', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone);
      await pressOn(tester, placeCalled('Hoard'));
      await back(tester);
      expectOpenPlace(tester, 'Home');

      await pressOn(tester, placeCalled('Account'));
      await back(tester);

      expectOpenPlace(tester, 'Home');
    });
  });

  group('with a keyboard', () {
    Future<void> tab(WidgetTester tester, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
    }

    /// True when the keyboard is on what [what] finds.
    bool isOn(WidgetTester tester, Finder what) {
      final on = FocusManager.instance.primaryFocus!.rect;
      final it = tester.getRect(what);
      // On it, and on no more than it: not on a whole part of the screen
      // that happens to hold it.
      final there =
          it.inflate(12).contains(on.center) &&
          on.width <= it.width + 120 &&
          on.height <= it.height + 64;
      if (!there) {
        debugPrint(
          'the keyboard is on '
          '${FocusManager.instance.primaryFocus!.toStringShort()} at $on, '
          'not on $it',
        );
      }
      return there;
    }

    Rect? ring(WidgetTester tester) =>
        tester.state<FocusRingState>(find.byType(FocusRing)).at;

    testWidgets('Tab starts at the top, on the app’s name, and goes '
        'through the places before the screen (wide)', (tester) async {
      useDevice('wide');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await tab(tester);
      expect(isOn(tester, tipped('Go to Home')), isTrue);
      for (final place in ['Home', 'Discover', 'Hoard', 'Account']) {
        await tab(tester);
        expect(isOn(tester, placeCalled(place)), isTrue, reason: place);
      }
      await tab(tester);
      expect(isOn(tester, find.text('Hoard a fic').first), isTrue);
      // And then what is on the screen, from its top.
      await tab(tester);
      expect(isOn(tester, shelfChip('All')), isTrue);
    });

    testWidgets('what a button with no words on it is for comes up when '
        'the keyboard reaches it, and goes when the keyboard goes on', (
      tester,
    ) async {
      useDevice('wide');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
      // (The words that come up, not the name a screen reader is given.)
      final says = find.text('Go to Home');
      expect(says, findsNothing);

      await tab(tester);
      expect(isOn(tester, tipped('Go to Home')), isTrue);
      expect(says, findsOneWidget);

      await tab(tester);
      expect(isOn(tester, placeCalled('Home')), isTrue);
      expect(says, findsNothing);
    });

    testWidgets('on a phone it starts on the app’s name too, and the '
        'places come after the screen, where they are', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await tab(tester);
      expect(isOn(tester, tipped('Go to Home')), isTrue);
      await tab(tester);
      expect(isOn(tester, find.text('Hoard a fic').first), isTrue);
      await tab(tester);
      expect(isOn(tester, shelfChip('All')), isTrue);
    });

    testWidgets('a ring shows where it is: light on the app’s dark bar, '
        'the app’s green on a screen', (tester) async {
      useDevice('wide');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
      expect(ring(tester), isNull);

      await tab(tester);

      final name = FocusManager.instance.primaryFocus!.rect;
      expect(ring(tester), name.inflate(FocusRing.gap + FocusRing.width / 2));
      Color colour() =>
          (tester
                          .widget<CustomPaint>(
                            find
                                .descendant(
                                  of: find.byType(FocusRing),
                                  matching: find.byType(CustomPaint),
                                )
                                .first,
                          )
                          .foregroundPainter!
                      as dynamic)
                  .color
              as Color;
      expect(colour(), const Color(0xFFFFFFFF));

      await tab(tester, times: 6);
      expect(isOn(tester, shelfChip('All')), isTrue);
      expect(
        colour(),
        Theme.of(tester.element(find.byType(AppShell))).colorScheme.primary,
      );
    });

    testWidgets('the ring follows what it is round when the screen is '
        'scrolled', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
      await tab(tester, times: 3);
      final before = ring(tester)!;

      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(40);
      await tester.pumpAndSettle();

      expect(ring(tester), before.shift(const Offset(0, -40)));
    });

    testWidgets('a finger on the glass is shown no ring', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await pressOn(
        tester,
        find.widgetWithText(TextField, 'Search your hoard'),
      );

      expect(FocusManager.instance.primaryFocus, isNot(isA<FocusScopeNode>()));
      expect(ring(tester), isNull);
    });
  });

  group('for a screen reader', () {
    Finder landmark(SemanticsRole role, {String? label}) =>
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.role == role &&
              (label == null || widget.properties.label == label),
        );

    for (final device in devices.keys) {
      testWidgets('the places are a navigation called Main, and the screen '
          'is the main part of the page ($device)', (tester) async {
        useDevice(device);
        await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

        expect(landmark(SemanticsRole.main), findsOneWidget);
        expect(
          landmark(SemanticsRole.navigation, label: 'Main'),
          findsOneWidget,
        );
        // The places are in it, and the screen's own things are not.
        expect(
          find.descendant(
            of: landmark(SemanticsRole.navigation, label: 'Main'),
            matching: placeCalled('Discover'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: landmark(SemanticsRole.main),
            matching: find.text('Your hoard'),
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('Discover’s two lists are a navigation of their own, by '
        'name', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/discover');

      expect(
        landmark(SemanticsRole.navigation, label: "Discover's lists"),
        findsOneWidget,
      );
    });

    /// The level of the heading [text] is (in), as a browser is told it.
    int levelOf(WidgetTester tester, String text) => tester
        .widget<Semantics>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics &&
                      widget.properties.headingLevel != null,
                ),
              )
              .first,
        )
        .properties
        .headingLevel!;

    for (final device in devices.keys) {
      testWidgets('over every screen’s name is the app’s, in the bar at the '
          'top: the one heading of the first level, and still the way '
          'Home ($device)', (tester) async {
        useDevice(device);
        await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

        expect(levelOf(tester, 'Fic Hoard'), 1);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.headingLevel == 1,
          ),
          findsOneWidget,
        );
        // (Not in the screen's own part of the page: over it.)
        expect(
          find.descendant(
            of: landmark(SemanticsRole.main),
            matching: find.text('Fic Hoard'),
          ),
          findsNothing,
        );
        await pressOn(tester, tipped('Go to Home'));
        expectOpenPlace(tester, 'Home');
      });
    }

    testWidgets('a fic’s name is one thing on a phone, a heading that is '
        'also the link to its site; what comes up over it is told after '
        'its name, as what pressing it does, and is not part of its name', (
      tester,
    ) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');
      await reveal(tester, find.text('The Long Way Round'));

      final title = tester.getSemantics(find.text('The Long Way Round'));
      expect(
        title,
        isSemantics(
          label: 'The Long Way Round',
          hint: 'Open the fic on its site',
          isHeader: true,
          isLink: true,
          hasTapAction: true,
        ),
      );
      expect(title.getSemanticsData().headingLevel, 3);
      expect(title.getSemanticsData().tooltip, isEmpty);
    });

    testWidgets('the app’s name is told by its name, and what comes up '
        'over it as what pressing it does', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      final name = tester.getSemantics(
        find.descendant(
          of: tipped('Go to Home'),
          matching: find.text('Fic Hoard'),
        ),
      );
      expect(
        name,
        isSemantics(label: 'Fic Hoard', hint: 'Go to Home', hasTapAction: true),
      );
      expect(name.getSemanticsData().tooltip, isEmpty);
    });

    testWidgets('the way in, which has no places yet, is a main part of '
        'its page too, under the app’s name as its first heading', (
      tester,
    ) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phoneWithServer());

      expect(landmark(SemanticsRole.main), findsOneWidget);
      expect(
        find.descendant(
          of: landmark(SemanticsRole.main),
          matching: find.widgetWithText(TextField, 'Username'),
        ),
        findsOneWidget,
      );
      expect(levelOf(tester, 'Fic Hoard'), 1);
    });

    testWidgets('the privacy page read before signing in stands alone: its '
        'name is the first heading and its parts the second; inside the '
        'app they are the second and the third', (tester) async {
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
        location: '/privacy',
      );

      expect(landmark(SemanticsRole.main), findsOneWidget);
      expect(levelOf(tester, 'Privacy'), 1);
      expect(levelOf(tester, 'What is kept'), 2);
      expect(
        find.descendant(
          of: landmark(SemanticsRole.main),
          matching: find.text('What is kept'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the privacy page inside the app is under the app’s name '
        'like any screen', (tester) async {
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account/privacy',
      );

      expect(levelOf(tester, 'Privacy'), 2);
      expect(levelOf(tester, 'What is kept'), 3);
    });

    testWidgets('a screen’s name is a heading of the second level, and '
        'what is on it of the third', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      int level(String text) => tester
          .widget<Semantics>(
            find
                .ancestor(
                  of: find.text(text),
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is Semantics &&
                        (widget.properties.header ?? false),
                  ),
                )
                .first,
          )
          .properties
          .headingLevel!;

      expect(level('Your hoard'), 2);
      await reveal(tester, find.text('The Long Way Round'));
      expect(level('The Long Way Round'), 3);
      await pressOn(tester, placeCalled('Account'));
      expect(level('Account'), 2);
      expect(level('Signed in as reader'), 3);
    });
  });

  group('in a browser, a link is a link like any other', () {
    final made = <(String, {bool outside})>[];
    final followed = <String>[];
    // (To a screen reader as the package that makes links in a browser
    // makes one: all that is in a link is one thing, whatever it is made
    // of.)
    Widget real(
      Uri address, {
      required bool outside,
      required Widget Function(BuildContext, VoidCallback?) builder,
    }) {
      made.add(('$address', outside: outside));
      return MergeSemantics(
        child: Semantics(
          link: true,
          linkUrl: address,
          child: Builder(
            builder: (context) =>
                builder(context, () => followed.add('$address')),
          ),
        ),
      );
    }

    setUp(() {
      made.clear();
      followed.clear();
    });

    for (final device in devices.keys) {
      testWidgets('each place is one, and pressing it still goes there in '
          'the app ($device)', (tester) async {
        useDevice(device);
        await pumpApp(
          tester,
          hoard: hoard,
          store: phone,
          location: '/hoard',
          realLinks: real,
        );

        expect(
          made,
          containsAll([
            for (final place in ['/discover', '/hoard', '/account'])
              (place, outside: false),
          ]),
        );
        await pressOn(tester, placeCalled('Discover'));
        expectOpenPlace(tester, 'Discover');
        // (Nothing was handed to the browser: the app went there itself.)
        expect(followed, isEmpty);
        expect(
          made,
          containsAll([
            ('/discover', outside: false),
            ('/discover/browse', outside: false),
          ]),
        );
      });
    }

    testWidgets('the app’s name is one, to Home', (tester) async {
      useDevice('wide');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/hoard',
        realLinks: real,
      );

      expect(made, contains(('/', outside: false)));
    });

    testWidgets('a fic’s name there is a heading around the link to its '
        'site: a browser tells a thing as a heading or as a link, and of '
        'one told as both it makes a heading that leads nowhere', (
      tester,
    ) async {
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/hoard',
        realLinks: real,
      );
      await reveal(tester, find.text('The Long Way Round'));

      final link = tester.getSemantics(find.text('The Long Way Round'));
      expect(
        link,
        isSemantics(
          label: 'The Long Way Round',
          hint: 'Open the fic on its site',
          isLink: true,
          hasTapAction: true,
        ),
      );
      final told = link.getSemanticsData();
      expect(told.flagsCollection.isHeader, isFalse);
      expect(told.headingLevel, 0);
      expect(told.tooltip, isEmpty);
      final heading = link.parent!;
      expect(heading.getSemanticsData().headingLevel, 3);
      expect(heading.getSemanticsData().label, isEmpty);
      expect(heading.childrenCount, 1);
    });

    testWidgets('the name of a fic in another language than the app’s is '
        'told in that language there: the heading and, in it, the link, '
        'called by the fic’s name and pressed as before. The language is '
        'told of the whole of it, from outside the heading: a link is one '
        'thing to a browser, and what is in it cannot say a language of its '
        'own', (tester) async {
      useDevice('phone');
      final letters = {
        ...fic(id: '9001', title: 'Письма из ниоткуда'),
        'language': 'Русский',
      };
      hoard.now = hoard.now.add(const Duration(minutes: 1));
      final server = hoard.client(token: await phone.read(StoreKey.token));
      await server.hoard(idOf(letters), meta: letters);
      server.close();
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/hoard',
        realLinks: real,
      );

      final link = tester.getSemantics(find.text('Письма из ниоткуда'));
      expect(
        link,
        isSemantics(
          label: 'Письма из ниоткуда',
          hint: 'Open the fic on its site',
          isLink: true,
          hasTapAction: true,
        ),
      );
      expect(link.getSemanticsData().locale, const Locale('ru'));
      expect(link.getSemanticsData().flagsCollection.isHeader, isFalse);
      final heading = link.parent!;
      expect(heading.getSemanticsData().headingLevel, 3);
      expect(heading.getSemanticsData().label, isEmpty);
      expect(heading.childrenCount, 1);
      // (A browser is given a language where it changes: once, around the
      // heading.)
      final around = heading.parent!;
      expect(around.getSemanticsData().locale, const Locale('ru'));
      expect(around.getSemanticsData().label, isEmpty);
      expect(around.childrenCount, 1);
      expect(around.parent!.getSemanticsData().locale, isNull);

      // Pressed, it is still left to the browser.
      await pressOn(tester, find.text('Письма из ниоткуда'));
      expect(followed, ['https://archiveofourown.org/works/9001']);
      expect(opened, isEmpty);
    });

    testWidgets('a fic is one, to its site: pressing it is left to the '
        'browser, and the app opens nothing itself', (tester) async {
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/hoard',
        realLinks: real,
      );
      const site = 'https://archiveofourown.org/works/1234567';
      expect(made, contains((site, outside: true)));

      await pressOn(tester, find.text('The Long Way Round'));

      expect(followed, [site]);
      expect(opened, isEmpty);
    });

    testWidgets('the screens of Account are, and what is outside it', (
      tester,
    ) async {
      useDevice('phone');
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        realLinks: real,
      );
      await reveal(tester, find.text('Read the privacy page'));

      expect(
        made,
        containsAll([
          ('/account/import', outside: false),
          ('/account/privacy', outside: false),
        ]),
      );
      await press(tester, 'Read the privacy page');
      expect(find.text('Go back to Account'), findsOneWidget);
      expect(followed, isEmpty);
    });

    testWidgets('anywhere else nothing is wrapped, and the app opens a '
        'fic itself', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      await pressOn(tester, find.text('The Long Way Round'));

      expect(made, isEmpty);
      expect(opened, ['https://archiveofourown.org/works/1234567']);
    });
  });

  group('a reader who has asked their device for less motion', () {
    Future<void> openImport(WidgetTester tester, {required bool still}) async {
      useDevice('phone');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          FakeAccessibilityFeatures(disableAnimations: still);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpApp(tester, hoard: hoard, store: phone, location: '/account');
      await reveal(tester, find.text('Import fics'));
      await tester.tap(find.text('Import fics'));
      // The press is taken, and one more picture is drawn: no more.
      await tester.pump();
      await tester.pump();
    }

    testWidgets('has the next screen at once, not sliding in', (tester) async {
      await openImport(tester, still: true);

      expect(find.text('From a list or a file'), findsOneWidget);
      expect(find.text('Read the privacy page'), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('anyone else sees it arrive', (tester) async {
      await openImport(tester, still: false);

      // Both are there while one gives way to the other.
      expect(find.text('From a list or a file'), findsOneWidget);
      expect(find.text('Read the privacy page'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Read the privacy page'), findsNothing);
    });

    testWidgets('has what unfolds simply open', (tester) async {
      useDevice('phone');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpApp(tester, hoard: hoard, store: phone, location: '/hoard');

      final manage = onCard('The Long Way Round', 'More');
      await reveal(tester, manage);
      await tester.tap(manage);
      await tester.pump();
      await tester.pump();

      // As tall already as it will be: nothing is still opening.
      final card = cardOf('The Long Way Round');
      final atOnce = tester.getSize(card).height;
      expect(onCard('The Long Way Round', 'Unhoard'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(tester.getSize(card).height, atOnce);
    });
  });

  group('the top of a screen', () {
    double scrolled(WidgetTester tester) => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(PlaceBody).hitTestable(),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;

    Future<void> scrollDown(WidgetTester tester) async {
      await tester.drag(
        find.byType(PlaceBody).hitTestable(),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      expect(scrolled(tester), greaterThan(0));
    }

    for (final device in ['phone', 'wide']) {
      testWidgets('is where pressing the open place goes ($device)', (
        tester,
      ) async {
        useDevice(device);
        await pumpApp(tester, hoard: hoard, store: phone, location: '/account');
        await scrollDown(tester);

        await pressOn(tester, placeCalled('Account'));

        expect(scrolled(tester), 0);
      });
    }

    testWidgets('is where the app’s name goes, at Home', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone);
      await scrollDown(tester);

      await tester.tap(tipped('Go to Home'));
      await tester.pumpAndSettle();

      expect(scrolled(tester), 0);
    });

    testWidgets('a place gone to from another is at its top, as in the '
        'app before this one; also by the phone’s Back', (tester) async {
      useDevice('phone');
      await pumpApp(tester, hoard: hoard, store: phone, location: '/account');
      await scrollDown(tester);
      expect(scrolled(tester), greaterThan(0));

      await pressOn(tester, placeCalled('Home'));
      await scrollDown(tester);
      await pressOn(tester, placeCalled('Account'));

      expect(scrolled(tester), 0);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(scrolled(tester), 0);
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
