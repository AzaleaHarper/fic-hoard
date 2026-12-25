// The people on a server, for whoever runs it: account facts only, and
// what can be done about an account.

import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/pump_app.dart';

const _password = 'correct horse battery';
const _facts =
    "You see account facts only: never anyone's hoard, ratings or notes.";
const _noAnswer =
    'The server did not answer. Check your connection and try again.';

/// The card of the person called [name].
Finder _cardOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(Card));

/// What says [text] on the card of the person called [name].
Finder _on(String name, String text) =>
    find.descendant(of: _cardOf(name), matching: find.text(text));

/// The button in the question that is open.
Finder _answer(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() {
    useDevice('phone');
    hoard = FakeHoard(
      admins: {'keeper', 'warden'},
      invitesPerUser: 2,
      signup: Signup.invite,
    );
    phone = signedInPhone(hoard, username: 'keeper');
  });

  Future<void> open(WidgetTester tester) =>
      pumpApp(tester, hoard: hoard, store: phone, location: '/account/people');

  Future<HoardApi> signedInAs(String username) async => hoard.client(
    token: (await hoard.client().signIn(
      username: username,
      password: _password,
    )).token,
  );

  /// Lets [name] in on an invite made by [by]. Answers their sign-in.
  Future<String> letIn(String name, {required String by}) async {
    final invite = await (await signedInAs(by)).createInvite();
    return (await hoard.client().createAccount(
      username: name,
      password: _password,
      invite: invite.code,
    )).token;
  }

  /// Everyone the server has, by name.
  Future<List<String>> everyone() async => [
    for (final person in await (await signedInAs('keeper')).people())
      person.username,
  ];

  group('the list', () {
    testWidgets('is there at once when the reader comes back to it, as it '
        'was, while it is asked for again', (tester) async {
      await letIn('wren', by: 'keeper');
      await open(tester);
      expect(find.text('wren'), findsOneWidget);
      await press(tester, 'Go back to Account');
      await letIn('robin', by: 'keeper');
      final answer = hoard.holding = Completer<void>();

      await reveal(tester, find.text('Manage people'));
      await tester.tap(find.text('Manage people'));
      await tester.pump();
      // By the test's clock, on purpose: "Looking…" does NOT come while a
      // list is already there.
      await tester.pump(const Duration(seconds: 1));

      // Not "Looking…": the list as it was.
      expect(find.text('Looking…'), findsNothing);
      expect(find.text('wren'), findsOneWidget);
      expect(find.text('robin'), findsNothing);

      hoard.holding = null;
      answer.complete();
      await tester.pumpAndSettle();

      expect(find.text('robin'), findsOneWidget);
    });

    testWidgets('of one says so', (tester) async {
      await open(tester);

      expect(find.text('People on this server'), findsOneWidget);
      expect(find.text('1 account. $_facts'), findsOneWidget);
      expectOpenPlace(tester, 'Account');
    });

    testWidgets('says of each when they joined, were last active, who let '
        'them in and how many they let in', (tester) async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');
      hoard.now = DateTime.utc(2026, 6, 20, 9);
      await (await signedInAs('wren')).library();

      await open(tester);

      expect(find.text('3 accounts. $_facts'), findsOneWidget);
      expect(
        _on(
          'keeper',
          'Joined Jun 15, 2026 · last active Jun 20, 2026 · has invited 2 '
              'people, directly or through them',
        ),
        findsOneWidget,
      );
      expect(
        _on(
          'wren',
          'Joined Jun 15, 2026 · last active Jun 20, 2026 · invited by '
              'keeper · has invited 1 person, directly or through them',
        ),
        findsOneWidget,
      );
      await reveal(tester, find.text('ash'));
      expect(
        _on('ash', 'Joined Jun 15, 2026 · not active yet · invited by wren'),
        findsOneWidget,
      );
    });

    testWidgets('marks whose account is the one looking, and leaves nothing '
        'to do to it', (tester) async {
      await open(tester);

      expect(_on('keeper', 'You'), findsOneWidget);
      expect(find.text('Manage keeper'), findsNothing);
    });

    testWidgets('marks who else runs the server, and leaves nothing to do to '
        'them', (tester) async {
      hoard.join('warden');
      await letIn('wren', by: 'keeper');

      await open(tester);

      expect(_on('warden', 'Runs this server'), findsOneWidget);
      expect(_on('keeper', 'Runs this server'), findsNothing);
      expect(find.text('Manage warden'), findsNothing);
      await expectShown(tester, 'Manage wren');
    });

    testWidgets('is asked for again when the reader comes back', (
      tester,
    ) async {
      await open(tester);
      await pressOn(tester, placeCalled('Hoard'));

      await letIn('wren', by: 'keeper');
      await pressOn(tester, placeCalled('Account'));

      expect(find.text('2 accounts. $_facts'), findsOneWidget);
      expect(find.text('wren'), findsOneWidget);
    });

    testWidgets('leads back to Account', (tester) async {
      await open(tester);

      await press(tester, 'Go back to Account');

      expect(find.text('Signed in as keeper'), findsOneWidget);
    });

    testWidgets('that cannot be fetched says why, with a way to try again', (
      tester,
    ) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account/people',
        whenStarted: () => hoard.unreachable = true,
      );

      expect(find.text('Could not load the list: $_noAnswer'), findsOneWidget);

      hoard.unreachable = false;
      await press(tester, 'Try again');

      expect(find.textContaining('Could not load'), findsNothing);
      expect(find.text('1 account. $_facts'), findsOneWidget);
    });

    testWidgets('is refused to someone who does not run the server', (
      tester,
    ) async {
      final theirs = await letIn('wren', by: 'keeper');

      await pumpApp(
        tester,
        hoard: hoard,
        store: MemoryStore({
          StoreKey.server: phoneServer,
          StoreKey.token: theirs,
        }),
        location: '/account/people',
      );

      expect(
        find.text(
          'Could not load the list: Only the people who run this server can '
          'do that.',
        ),
        findsOneWidget,
      );
      expect(find.text('keeper'), findsNothing);
      // The server would refuse again: asking again is not offered, and
      // the way back to the account is.
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Go back to Account'), findsOneWidget);
    });
  });

  group('signing someone out everywhere', () {
    testWidgets('is asked about, and cancelling ends nothing', (tester) async {
      final theirs = await letIn('wren', by: 'keeper');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, 'Sign wren out everywhere');

      expect(
        find.text(
          'Sign wren out of every browser and device? They can sign in again '
          'with their password.',
        ),
        findsOneWidget,
      );

      await press(tester, 'Cancel');

      expect(await hoard.client(token: theirs).library(), isEmpty);
    });

    testWidgets('ends every sign-in of theirs, and says how many', (
      tester,
    ) async {
      final theirs = await letIn('wren', by: 'keeper');
      await signedInAs('wren');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, 'Sign wren out everywhere');
      await press(tester, 'Sign wren out');

      expect(find.text('Signed wren out of 2 places.'), findsOneWidget);
      await expectLater(
        hoard.client(token: theirs).library(),
        throwsA(anything),
      );
      // They can come back with their password.
      expect(await signedInAs('wren'), isNotNull);
    });
  });

  group('a suspension', () {
    testWidgets('is asked about, saying what it does', (tester) async {
      await letIn('wren', by: 'keeper');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, 'Suspend wren');

      expect(
        find.text(
          'Suspend wren? They are signed out everywhere and cannot sign in '
          'until you lift it. Invites they have not handed out are '
          'withdrawn. Nothing else of theirs is deleted.',
        ),
        findsOneWidget,
      );

      await press(tester, 'Cancel');

      expect(_on('wren', 'Suspended'), findsNothing);
      expect(await signedInAs('wren'), isNotNull);
    });

    testWidgets('keeps them out, and is shown on their card', (tester) async {
      await letIn('wren', by: 'keeper');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, 'Suspend wren');
      await pressOn(tester, _answer('Suspend wren'));

      expect(find.text('wren is suspended.'), findsOneWidget);
      expect(_on('wren', 'Suspended'), findsOneWidget);
      // In the colour a problem is written in: green is for news.
      expect(
        tester.widget<Text>(_on('wren', 'Suspended')).style?.color,
        Theme.of(tester.element(_on('wren', 'Suspended'))).colorScheme.error,
      );
      await expectLater(signedInAs('wren'), throwsA(anything));
      // What can be done to them is still open, and now offers the way
      // back.
      expect(find.text('Suspend wren'), findsNothing);
      expect(find.text("Lift wren's suspension"), findsOneWidget);
    });

    testWidgets('is lifted without being asked about', (tester) async {
      await letIn('wren', by: 'keeper');
      await (await signedInAs('keeper')).suspend('wren', suspended: true);
      await open(tester);
      expect(_on('wren', 'Suspended'), findsOneWidget);

      await press(tester, 'Manage wren');
      await press(tester, "Lift wren's suspension");

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('wren can sign in again.'), findsOneWidget);
      expect(_on('wren', 'Suspended'), findsNothing);
      expect(await signedInAs('wren'), isNotNull);
    });
  });

  group('deleting an account', () {
    testWidgets('is asked about, and cancelling deletes nobody', (
      tester,
    ) async {
      await letIn('wren', by: 'keeper');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, "Delete wren's account");

      expect(
        find.text(
          "Delete wren's account? Their hoard, reading log and unused "
          'invites are erased. This cannot be undone.',
        ),
        findsOneWidget,
      );

      await press(tester, 'Cancel');

      expect(await everyone(), ['keeper', 'wren']);
    });

    testWidgets('removes them, and leaves those they let in', (tester) async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, "Delete wren's account");
      await pressOn(tester, _answer("Delete wren's account"));

      expect(find.text('wren has been deleted.'), findsOneWidget);
      expect(find.text('wren'), findsNothing);
      expect(find.text('2 accounts. $_facts'), findsOneWidget);
      // Whoever let wren in now answers for ash.
      expect(
        _on('ash', 'Joined Jun 15, 2026 · not active yet · invited by keeper'),
        findsOneWidget,
      );
      expect(await everyone(), ['keeper', 'ash']);
    });

    testWidgets('with everyone they let in is its own button, which says how '
        'many, and afterwards who', (tester) async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');
      await letIn('birch', by: 'ash');
      await open(tester);

      await press(tester, 'Manage wren');
      await press(tester, 'Delete wren and the 2 people they invited');

      expect(
        find.text(
          'Delete wren AND the 2 people they invited (directly or through '
          'others)? All of their data is erased. This cannot be undone.',
        ),
        findsOneWidget,
      );

      await pressOn(
        tester,
        _answer('Delete wren and the 2 people they invited'),
      );

      expect(find.text('Deleted wren, ash, birch.'), findsOneWidget);
      expect(find.text('1 account. $_facts'), findsOneWidget);
      expect(await everyone(), ['keeper']);
    });

    testWidgets('with one person let in says "1 person"', (tester) async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');
      await open(tester);

      await press(tester, 'Manage wren');

      await expectShown(tester, 'Delete wren and the 1 person they invited');
    });

    testWidgets('of someone who let nobody in has only the one button', (
      tester,
    ) async {
      await letIn('wren', by: 'keeper');
      await open(tester);

      await press(tester, 'Manage wren');

      await expectShown(tester, "Delete wren's account");
      expect(find.textContaining('they invited'), findsNothing);
    });
  });

  testWidgets('what could not be done is said, and the list is as it was', (
    tester,
  ) async {
    await letIn('wren', by: 'keeper');
    await open(tester);
    await press(tester, 'Manage wren');

    hoard.unreachable = true;
    await press(tester, 'Suspend wren');
    await pressOn(tester, _answer('Suspend wren'));

    expect(find.text('That did not work: $_noAnswer'), findsOneWidget);
    expect(_on('wren', 'Suspended'), findsNothing);
    hoard.unreachable = false;
    expect(await signedInAs('wren'), isNotNull);
  });

  testWidgets('the address the list had in the old app opens it', (
    tester,
  ) async {
    await pumpApp(tester, hoard: hoard, store: phone, location: '/people');

    expect(find.text('People on this server'), findsOneWidget);
  });
}
