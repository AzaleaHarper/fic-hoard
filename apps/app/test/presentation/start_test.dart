// The way in: choosing a server, signing in, creating an account, and what
// is said when the server does not answer.

import 'dart:async';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/pump_app.dart';

const _password = 'correct horse battery';

String _typedIn(WidgetTester tester, String label) => tester
    .widget<TextField>(find.widgetWithText(TextField, label))
    .controller!
    .text;

bool _hasKeys(WidgetTester tester, String box) => tester
    .widget<TextField>(find.widgetWithText(TextField, box))
    .focusNode!
    .hasFocus;

void main() {
  setUp(() => useDevice('phone'));

  testWidgets('before the server has answered there is only the name', (
    tester,
  ) async {
    await pumpApp(tester, started: false);

    expect(find.text('Fic Hoard'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });

  group('choosing a server', () {
    testWidgets('a first start asks for the address', (tester) async {
      await pumpApp(tester);

      expect(find.text('Server address'), findsOneWidget);
      expect(find.text('Connect'), findsOneWidget);
    });

    testWidgets('nothing typed is said to be nothing', (tester) async {
      await pumpApp(tester);

      await press(tester, 'Connect');

      expect(find.text('Enter the address first.'), findsOneWidget);
    });

    testWidgets('no Fic Hoard server there is said, and the address stays', (
      tester,
    ) async {
      final hoard = FakeHoard()..unreachable = true;
      await pumpApp(tester, hoard: hoard);

      await typeInto(tester, 'Server address', 'hoard.example');
      await press(tester, 'Connect');

      expect(
        find.text(
          'No Fic Hoard server answered at that address. '
          'Check it and try again.',
        ),
        findsOneWidget,
      );
      expect(_typedIn(tester, 'Server address'), 'hoard.example');

      // Tried again once it is there: straight on to signing in.
      hoard.unreachable = false;
      await press(tester, 'Connect');

      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Connected to https://hoard.example.'), findsOneWidget);
    });

    testWidgets('while the address is being asked, the screen says so, '
        'and a second press asks nothing more', (tester) async {
      final hoard = FakeHoard();
      await pumpApp(tester, hoard: hoard);
      expect(find.text('Checking…'), findsNothing);
      final answer = hoard.holding = Completer<void>();

      await typeInto(tester, 'Server address', 'hoard.example');
      await press(tester, 'Connect');

      expect(find.text('Checking…'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );

      hoard.holding = null;
      answer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Checking…'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets("the keyboard's own button connects too", (tester) async {
      await pumpApp(tester);

      await typeInto(tester, 'Server address', 'hoard.example');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets('another server can be chosen from the sign-in screen', (
      tester,
    ) async {
      final store = phoneWithServer();
      await pumpApp(tester, store: store);

      await press(tester, 'Use another server');

      expect(find.text('Server address'), findsOneWidget);
      expect(await store.read(StoreKey.server), isNull);
    });
  });

  group('signing in', () {
    testWidgets('the right name and password open the app', (tester) async {
      final hoard = FakeHoard()..join('reader');
      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
      );

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', _password);
      await press(tester, 'Sign in');

      expect(session.stage, SessionStage.signedIn);
      expect(placesBar, findsOneWidget);
      expect(find.text('Sign in'), findsNothing);
    });

    testWidgets("a wrong password is refused in the server's words, and "
        'what was typed stays', (tester) async {
      final hoard = FakeHoard()..join('reader');
      await pumpApp(tester, hoard: hoard, store: phoneWithServer());

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', 'not the password');
      await press(tester, 'Sign in');

      expect(find.text('Wrong username or password.'), findsOneWidget);
      expect(_typedIn(tester, 'Username'), 'reader');
      expect(_typedIn(tester, 'Password'), 'not the password');
      expect(placesBar, findsNothing);
    });

    testWidgets('an empty box is said before the server is asked, at the '
        'box itself, which is where the keys go; it is no longer said once '
        'something is typed in it', (tester) async {
      await pumpApp(tester, store: phoneWithServer());
      bool hasKeys(String box) => tester
          .widget<TextField>(find.widgetWithText(TextField, box))
          .focusNode!
          .hasFocus;

      await typeInto(tester, 'Username', 'reader');
      await press(tester, 'Sign in');

      expect(find.text('Fill in every box first.'), findsOneWidget);
      expect(find.text('Type your password.'), findsOneWidget);
      expect(find.text('Type your username.'), findsNothing);
      expect(hasKeys('Password'), isTrue);

      await typeInto(tester, 'Password', 'x');
      await tester.pump();
      expect(find.text('Type your password.'), findsNothing);

      // Nothing typed at all: each box says so, and the first has the keys.
      await typeInto(tester, 'Username', '');
      await typeInto(tester, 'Password', '');
      await press(tester, 'Sign in');

      expect(find.text('Type your username.'), findsOneWidget);
      expect(find.text('Type your password.'), findsOneWidget);
      expect(hasKeys('Username'), isTrue);
    });

    testWidgets('Enter pressed on a keyboard in a box is a key of its own: '
        'it sends the form, and when a box is empty the keys are in that '
        'box and were never out of it (asked whether the typing is done, a '
        'browser lets go of a box that is given the keys back at once: '
        'drawn as having them, and taking no typing)', (tester) async {
      final hoard = FakeHoard()..join('reader');
      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
      );
      final password = find.widgetWithText(TextField, 'Password');
      final left = <String>[];
      void watch(String box) {
        final keys = tester
            .widget<TextField>(find.widgetWithText(TextField, box))
            .focusNode!;
        keys.addListener(() {
          if (!keys.hasFocus) left.add(box);
        });
      }

      await typeInto(tester, 'Username', 'reader');
      await pressOn(tester, password);
      watch('Password');

      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Fill in every box first.'), findsOneWidget);
      expect(find.text('Type your password.'), findsOneWidget);
      expect(_hasKeys(tester, 'Password'), isTrue);
      expect(left, isEmpty, reason: 'the keys stayed in the box');

      // Held down, it is one press: the form is not sent over and over.
      await tester.enterText(password, _password);
      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isTrue);
      expect(await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(session.stage, SessionStage.signedIn);
    });

    testWidgets('creating an account with an invite: Enter in the password '
        'box is not the end of the form (the code comes after it), and in '
        'the box for the code it is', (tester) async {
      final hoard = FakeHoard(signup: Signup.invite)..invite(code: 'welcome');
      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
      );
      await press(tester, 'New here? Create an account');
      await typeInto(tester, 'Username', 'newcomer');
      final password = find.widgetWithText(
        TextField,
        'Password (10 or more characters)',
      );
      await pressOn(tester, password);

      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isFalse);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Fill in every box first.'), findsNothing);

      await tester.enterText(password, _password);
      await pressOn(tester, find.widgetWithText(TextField, 'Invite code'));
      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Type your invite code.'), findsOneWidget);
      expect(_hasKeys(tester, 'Invite code'), isTrue);

      await tester.enterText(
        find.widgetWithText(TextField, 'Invite code'),
        'welcome',
      );
      expect(await tester.sendKeyDownEvent(LogicalKeyboardKey.enter), isTrue);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(session.stage, SessionStage.signedIn);
    });

    testWidgets('creating an account, the empty boxes are said in its own '
        'words, and going to the other form says none of it', (tester) async {
      final hoard = FakeHoard(signup: Signup.invite);
      await pumpApp(tester, hoard: hoard, store: phoneWithServer());

      await press(tester, 'New here? Create an account');
      await typeInto(tester, 'Username', 'newcomer');
      await press(tester, 'Create account');

      expect(find.text('Choose a password.'), findsOneWidget);
      expect(find.text('Type your invite code.'), findsOneWidget);
      expect(find.text('Type your username.'), findsNothing);

      await press(tester, 'Have an account? Sign in');

      expect(find.text('Fill in every box first.'), findsNothing);
      expect(find.text('Choose a password.'), findsNothing);
      expect(find.text('Type your password.'), findsNothing);
    });

    testWidgets('a server that stops answering is said, not blamed on the '
        'password', (tester) async {
      final hoard = FakeHoard()..join('reader');
      await pumpApp(tester, hoard: hoard, store: phoneWithServer());
      hoard.unreachable = true;

      await typeInto(tester, 'Username', 'reader');
      await typeInto(tester, 'Password', _password);
      await press(tester, 'Sign in');

      expect(
        find.text(
          'The server did not answer. Check your connection and try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('in a browser nobody is asked for a server', (tester) async {
      await pumpApp(tester, inBrowser: true);

      expect(find.text('Sign in'), findsOneWidget);
      // What this is, for someone who has only the address.
      expect(
        find.text('Keep track of the fics you are reading.'),
        findsOneWidget,
      );
      expect(find.text('Use another server'), findsNothing);
      expect(find.textContaining('Connected to'), findsNothing);
    });

    testWidgets('an address inside the app waits behind the sign-in', (
      tester,
    ) async {
      await pumpApp(tester, inBrowser: true, location: '/hoard');

      expect(find.text('Sign in'), findsOneWidget);
      expect(placesBar, findsNothing);
    });
  });

  group('creating an account', () {
    testWidgets('on an open server: a name and a password', (tester) async {
      final session = await pumpApp(tester, store: phoneWithServer());

      await press(tester, 'New here? Create an account');
      expect(find.text('Invite code'), findsNothing);
      await typeInto(tester, 'Username', 'newcomer');
      await typeInto(tester, 'Password (10 or more characters)', _password);
      await press(tester, 'Create account');

      expect(session.stage, SessionStage.signedIn);
      expect(session.account!.username, 'newcomer');
    });

    testWidgets('what was typed survives going between the two forms', (
      tester,
    ) async {
      await pumpApp(tester, store: phoneWithServer());

      await typeInto(tester, 'Username', 'newcomer');
      await press(tester, 'New here? Create an account');

      expect(_typedIn(tester, 'Username'), 'newcomer');

      await press(tester, 'Have an account? Sign in');

      expect(_typedIn(tester, 'Username'), 'newcomer');
      expect(find.text('Sign in'), findsOneWidget);
    });

    testWidgets("a short password is refused in the server's words", (
      tester,
    ) async {
      await pumpApp(tester, store: phoneWithServer());

      await press(tester, 'New here? Create an account');
      await typeInto(tester, 'Username', 'newcomer');
      await typeInto(tester, 'Password (10 or more characters)', 'short');
      await press(tester, 'Create account');

      expect(
        find.text('"password" must be 10-200 characters.'),
        findsOneWidget,
      );
    });

    testWidgets('on an invite-only server: the code is asked for, and a '
        'wrong one refused', (tester) async {
      final hoard = FakeHoard(signup: Signup.invite)..invite(code: 'welcome');
      final session = await pumpApp(
        tester,
        hoard: hoard,
        store: phoneWithServer(),
      );

      await press(tester, 'New here? Create an account');
      expect(find.text('This server is invite-only for now.'), findsOneWidget);
      await typeInto(tester, 'Username', 'newcomer');
      await typeInto(tester, 'Password (10 or more characters)', _password);
      await typeInto(tester, 'Invite code', 'guess');
      await press(tester, 'Create account');

      expect(
        find.text('That invite code is not valid, or has been used.'),
        findsOneWidget,
      );

      await typeInto(tester, 'Invite code', 'welcome');
      await press(tester, 'Create account');

      expect(session.stage, SessionStage.signedIn);
    });

    testWidgets('an invite link opens on the form with its code filled in', (
      tester,
    ) async {
      final hoard = FakeHoard(signup: Signup.invite)..invite(code: 'welcome');
      final session = await pumpApp(
        tester,
        hoard: hoard,
        inBrowser: true,
        location: '/?invite=welcome',
      );

      expect(
        find.text(
          'You have been invited. Choose a username and password to start.',
        ),
        findsOneWidget,
      );
      expect(_typedIn(tester, 'Invite code'), 'welcome');
      expect(find.text('This server is invite-only for now.'), findsNothing);

      await typeInto(tester, 'Username', 'newcomer');
      await typeInto(tester, 'Password (10 or more characters)', _password);
      await press(tester, 'Create account');

      expect(session.stage, SessionStage.signedIn);
    });

    testWidgets('a closed server says so and offers no form for it', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: FakeHoard(signup: Signup.closed),
        store: phoneWithServer(),
      );

      expect(
        find.text(
          'This server is not taking new accounts. '
          'To get one, ask the person who runs it.',
        ),
        findsOneWidget,
      );
      expect(find.text('New here? Create an account'), findsNothing);
    });
  });

  group('a server that does not answer', () {
    testWidgets('is said, the sign-in is kept, and trying again goes on', (
      tester,
    ) async {
      final hoard = FakeHoard();
      final store = signedInPhone(hoard);
      hoard.unreachable = true;
      await pumpApp(tester, hoard: hoard, store: store);

      expect(
        find.text('Fic Hoard could not reach your server'),
        findsOneWidget,
      );
      expect(find.textContaining('https://hoard.example'), findsOneWidget);
      expect(find.text('Sign in'), findsNothing);

      // Still not there: the same screen, not an error and not a sign-out.
      await press(tester, 'Try again');
      expect(find.text('Try again'), findsOneWidget);
      expect(await store.read(StoreKey.token), isNotNull);

      hoard.unreachable = false;
      await press(tester, 'Try again');

      expect(placesBar, findsOneWidget);
    });
  });

  group('a server that answers, but not with what was asked', () {
    testWidgets('something in front of it that says it has a problem is '
        'told apart from no answer at all', (tester) async {
      final hoard = FakeHoard();
      final store = signedInPhone(hoard);
      hoard.failing = const Unreachable('502 from a proxy', status: 502);
      await pumpApp(tester, hoard: hoard, store: store);

      expect(
        find.text('Fic Hoard could not reach your server'),
        findsOneWidget,
      );
      expect(
        find.text(
          'https://hoard.example answered, but not with what Fic Hoard '
          'asked for. Nothing is lost: try again in a moment.',
        ),
        findsOneWidget,
      );
      expect(await store.read(StoreKey.token), isNotNull);

      hoard.failing = null;
      await press(tester, 'Try again');

      expect(placesBar, findsOneWidget);
    });

    testWidgets('the server’s own sentence is shown when it gave one', (
      tester,
    ) async {
      final hoard = FakeHoard();
      final store = signedInPhone(hoard);
      hoard.failing = const ApiError(
        status: 429,
        code: 'rate_limited',
        message: 'Too many requests. Wait a minute and try again.',
      );
      await pumpApp(tester, hoard: hoard, store: store);

      expect(
        find.text('Too many requests. Wait a minute and try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('answered, but not with'), findsOneWidget);
      expect(await store.read(StoreKey.token), isNotNull);
    });
  });

  group('once in', () {
    for (final device in devices.keys) {
      testWidgets('what was signed in opens straight on Home ($device)', (
        tester,
      ) async {
        useDevice(device);
        final hoard = FakeHoard();
        await pumpApp(tester, hoard: hoard, store: signedInPhone(hoard));

        expectOpenPlace(tester, 'Home');
      });

      testWidgets('each of the four places opens, and says it is open '
          '($device)', (tester) async {
        useDevice(device);
        final hoard = FakeHoard();
        await pumpApp(tester, hoard: hoard, store: signedInPhone(hoard));

        // Something only that place shows.
        const shows = {
          'Home': 'Your hoard is empty',
          'Discover':
              'Hoard a few fics you like first: suggestions are built from '
              'your shelves.',
          'Hoard': 'Your hoard',
          'Account': 'Signed in as reader',
        };
        for (final place in placeNames.reversed) {
          await tester.tap(placeCalled(place));
          await tester.pumpAndSettle();

          expectOpenPlace(tester, place);
          expect(find.text(shows[place]!), findsOneWidget);
        }
      });
    }

    testWidgets('an address inside the app opens that place', (tester) async {
      final hoard = FakeHoard();
      await pumpApp(
        tester,
        hoard: hoard,
        store: signedInPhone(hoard),
        location: '/account',
      );

      expect(find.text('Signed in as reader'), findsOneWidget);
    });

    testWidgets('signing out goes back to the sign-in screen, on the same '
        'server', (tester) async {
      final hoard = FakeHoard();
      final store = signedInPhone(hoard);
      await pumpApp(tester, hoard: hoard, store: store, location: '/account');

      await press(tester, 'Sign out');

      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Connected to https://hoard.example.'), findsOneWidget);
      expect(await store.read(StoreKey.token), isNull);
    });
  });
}
