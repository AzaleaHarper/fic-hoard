// Account: where the reader is signed in, what else can act as them, who
// they have invited, their password, their data, and the ways out.

import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/files.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:fic_hoard/presentation/shared/section.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/fake_site.dart';
import '../helpers/pump_app.dart';
import '../helpers/told.dart';

const _password = 'correct horse battery';
const _here = 'Signed in as reader';
const _script = 'Track reading in your browser';
const _tokens = 'Devices and bridges';
const _invites = 'Invite people';
const _data = 'Your data';
const _hereOnly = 'Signed in here only.';

/// The button, not the heading over it that says the same.
final Finder changePassword = find.widgetWithText(
  OutlinedButton,
  'Change password',
);

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;

  setUp(() {
    useDevice('phone');
    hoard = FakeHoard();
    phone = signedInPhone(hoard);
  });

  Future<Session> open(
    WidgetTester tester, {
    bool inBrowser = false,
    Future<bool> Function({required String name, required String text})?
    saveFile,
  }) => pumpApp(
    tester,
    hoard: hoard,
    store: phone,
    location: '/account',
    inBrowser: inBrowser,
    saveFile: saveFile,
  );

  /// Signs [username] in somewhere else. Answers that sign-in.
  Future<String> elsewhere({String username = 'reader'}) async =>
      (await hoard.client().signIn(
        username: username,
        password: _password,
      )).token;

  /// The server as this device's sign-in sees it: for what the reader did
  /// before the test began, or does somewhere else.
  Future<HoardApi> asReader() async =>
      hoard.client(token: await phone.read(StoreKey.token));

  /// Leaves Account for the hoard and comes back, as a reader does.
  Future<void> comeBack(WidgetTester tester) async {
    await pressOn(tester, placeCalled('Hoard'));
    await pressOn(tester, placeCalled('Account'));
  }

  group('where the reader is signed in', () {
    testWidgets('says who, and that it is here only', (tester) async {
      await open(tester);

      expect(find.text(_here), findsOneWidget);
      expect(inSection(_here, _hereOnly), findsOneWidget);
      // With nowhere else to sign out of, the button could only say so.
      expect(find.text('Sign out everywhere else'), findsNothing);
      expectOpenPlace(tester, 'Account');
    });

    testWidgets('counts one other place', (tester) async {
      await elsewhere();

      await open(tester);

      expect(
        find.text(
          'Also signed in on 1 other browser or app. A sign-in nobody uses '
          'for 90 days ends by itself.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('signing out everywhere else ends the others, and says how '
        'many', (tester) async {
      final other = await elsewhere();
      await elsewhere();
      await open(tester);
      expect(
        find.textContaining('Also signed in on 2 other browsers or apps.'),
        findsOneWidget,
      );

      await press(tester, 'Sign out everywhere else');

      expect(
        find.text('Signed out of 2 other browsers or apps.'),
        findsOneWidget,
      );
      expect(inSection(_here, _hereOnly), findsOneWidget);
      expect(find.text('Sign out everywhere else'), findsNothing);
      // This device is still signed in; the other is not.
      expect(find.text(_here), findsOneWidget);
      await expectLater(
        hoard.client(token: other).library(),
        throwsA(anything),
      );
    });

    testWidgets('a sign-in made while the reader was elsewhere in the app is '
        'there when they come back', (tester) async {
      await open(tester);
      expect(inSection(_here, _hereOnly), findsOneWidget);

      await elsewhere();
      await comeBack(tester);

      expect(
        find.textContaining('Also signed in on 1 other browser or app.'),
        findsOneWidget,
      );
    });

    testWidgets('a sign-in ended from somewhere else is found out, and the '
        'reader is asked to sign in', (tester) async {
      await open(tester);

      hoard.endSignIns();
      await press(tester, 'Create connection code');

      expect(find.text('You were signed out. Sign in again.'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(await phone.read(StoreKey.token), isNull);
    });
  });

  group('before the server has answered', () {
    testWidgets('"Looking…" stands in for the screen', (tester) async {
      late Completer<void> answer;
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        whenStarted: () => answer = hoard.holding = Completer<void>(),
      );

      expect(find.text('Looking…'), findsOneWidget);
      expect(find.text(_here), findsNothing);

      hoard.holding = null;
      answer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Looking…'), findsNothing);
      expect(find.text(_here), findsOneWidget);
    });

    testWidgets('what was known stays on the screen while it looks again', (
      tester,
    ) async {
      await open(tester);
      await pressOn(tester, placeCalled('Hoard'));
      await elsewhere();
      final answer = hoard.holding = Completer<void>();

      await pressOn(tester, placeCalled('Account'));

      expect(find.text('Looking…'), findsNothing);
      expect(inSection(_here, _hereOnly), findsOneWidget);

      hoard.holding = null;
      answer.complete();
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Also signed in on 1 other browser or app.'),
        findsOneWidget,
      );
    });

    testWidgets('a server that cannot be reached is said, with a way to try '
        'again and a way out', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        whenStarted: () => hoard.unreachable = true,
      );

      expect(
        find.text(
          'Could not load your account: The server did not answer. Check '
          'your connection and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text(_here), findsNothing);
      expect(find.text('Sign out'), findsOneWidget);

      hoard.unreachable = false;
      await press(tester, 'Try again');

      expect(find.textContaining('Could not load'), findsNothing);
      expect(find.text(_here), findsOneWidget);
    });

    testWidgets('signing out still works when the account could not be '
        'loaded', (tester) async {
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        whenStarted: () => hoard.unreachable = true,
      );

      await press(tester, 'Sign out');

      expect(await phone.read(StoreKey.token), isNull);
    });
  });

  group('the browser script', () {
    testWidgets('is installed from the newest release', (tester) async {
      await open(tester);

      await press(tester, 'Install the Fic Hoard script');

      expect(
        opened.single,
        'https://github.com/AzaleaHarper/fic-hoard/releases/latest/download/'
        'fic-hoard.user.js',
      );
    });

    testWidgets('a connection code is made, shown once, and copied', (
      tester,
    ) async {
      final copied = useClipboard(tester);
      await open(tester);

      await press(tester, 'Create connection code');

      await expectShown(tester, 'Your connection code. It is not shown again.');
      final box = find.descendant(
        of: sectionCalled(_script),
        matching: find.byType(Secret),
      );
      final code = tester.widget<Secret>(box).text;
      expect(find.text(code), findsOneWidget);
      // A screen reader is told what the box holds, not only its letters.
      expect(
        find.descendant(
          of: box,
          matching: find.bySemanticsLabel('Connection code'),
        ),
        findsOneWidget,
      );
      // One press on it selects all of it, ready to copy; no keyboard
      // comes up for it.
      TextField field() => tester.widget<TextField>(
        find.descendant(of: box, matching: find.byType(TextField)),
      );
      expect(field().readOnly, isTrue);
      expect(field().controller!.selection.isCollapsed, isTrue);
      await pressOn(tester, box);
      expect(
        field().controller!.selection,
        TextSelection(baseOffset: 0, extentOffset: code.length),
      );
      // What the script reads out of it: this server, and a token that
      // opens the hoard.
      final read = jsonDecode(
        utf8.decode(
          base64Url.decode(
            base64Url.normalize(code.substring('fichoard1.'.length)),
          ),
        ),
      ) as Map<String, dynamic>;
      expect(read['s'], phoneServer);
      expect(await hoard.client(token: read['t'] as String).library(), isEmpty);

      await press(tester, 'Copy code');

      expect(copied, [code]);
      expect(find.text('Code copied.'), findsOneWidget);
      // The token behind it is listed, so that it can be removed.
      await reveal(tester, listedCalled('Browser script'));
      expect(listed(tester, _tokens), [('Browser script', 'Never used')]);
    });

    testWidgets('once one is shown, the button offers another', (tester) async {
      await open(tester);

      await press(tester, 'Create connection code');

      expect(find.text('Create connection code'), findsNothing);
      await press(tester, 'Create another code');
      await reveal(tester, find.text(_tokens));
      expect(listed(tester, _tokens), hasLength(2));
    });

    testWidgets('a code is not shown again after a look at another screen: '
        'it said it would not be', (tester) async {
      await open(tester);
      await press(tester, 'Create connection code');
      await expectShown(tester, 'Your connection code. It is not shown again.');

      await comeBack(tester);

      await expectNowhere(
        tester,
        find.text('Your connection code. It is not shown again.'),
      );
    });

    testWidgets('a code is still there when the reader comes back from '
        'pasting it into another app', (tester) async {
      await open(tester);
      await press(tester, 'Create connection code');

      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pumpAndSettle();

      await expectShown(tester, 'Your connection code. It is not shown again.');
    });

    testWidgets('a token and an invite link shown once go the same way', (
      tester,
    ) async {
      await open(tester);
      await typeInto(tester, 'Name for a new token', 'Kobo bridge');
      await press(tester, 'Create token');
      await expectShown(
        tester,
        'Copy the token for "Kobo bridge" now. It is not shown again.',
      );

      await press(tester, 'Read the privacy page');
      await press(tester, 'Go back to Account');

      await expectNowhere(
        tester,
        find.textContaining('It is not shown again.'),
      );
    });

    testWidgets('where copying is not allowed, the reader is told to copy it '
        'by hand', (tester) async {
      final copied = useClipboard(tester, refuses: true);
      await open(tester);
      await press(tester, 'Create connection code');

      await press(tester, 'Copy code');

      expect(copied, isEmpty);
      expect(
        find.text('Could not copy. Select it and copy it by hand.'),
        findsOneWidget,
      );
    });
  });

  group('device tokens', () {
    testWidgets('one needs a name', (tester) async {
      await open(tester);

      await press(tester, 'Create token');

      expect(
        problemOf(tester, 'Name for a new token'),
        'Give the token a name first.',
      );
      expect(listed(tester, _tokens), isEmpty);
    });

    testWidgets('one made is shown once, copied, and listed', (tester) async {
      final copied = useClipboard(tester);
      await open(tester);

      await typeInto(tester, 'Name for a new token', '  Kobo bridge ');
      await press(tester, 'Create token');

      await expectShown(
        tester,
        'Copy the token for "Kobo bridge" now. It is not shown again.',
      );
      await reveal(tester, listedCalled('Kobo bridge'));
      expect(listed(tester, _tokens), [('Kobo bridge', 'Never used')]);
      // The box is ready for the next.
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'Name for a new token'),
            )
            .controller!
            .text,
        isEmpty,
      );

      await press(tester, 'Copy token');

      expect(copied.single, startsWith('fh_'));
      expect(await hoard.client(token: copied.single).library(), isEmpty);
      expect(find.text('Token copied.'), findsOneWidget);
    });

    testWidgets('the name can be sent from the keyboard', (tester) async {
      await open(tester);

      await typeInto(tester, 'Name for a new token', 'Kobo bridge');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await reveal(tester, listedCalled('Kobo bridge'));
      expect(listed(tester, _tokens), [('Kobo bridge', 'Never used')]);
    });

    testWidgets('one says when it was last used', (tester) async {
      final api = await asReader();
      final bridge = await api.createToken('Kobo bridge');
      await api.createToken('Spare');
      hoard.now = DateTime.utc(2026, 6, 20, 9);
      await hoard.client(token: bridge.token).library();

      await open(tester);

      await reveal(tester, listedCalled('Spare'));
      expect(listed(tester, _tokens), [
        ('Kobo bridge', 'Last used Jun 20, 2026'),
        ('Spare', 'Never used'),
      ]);
    });

    testWidgets('removing one is asked about, and cancelling keeps it', (
      tester,
    ) async {
      final api = await asReader();
      await api.createToken('Kobo bridge');
      await open(tester);

      await press(tester, 'Remove token');

      expect(
        find.text(
          'Remove the token "Kobo bridge"? The device using it will stop '
          'syncing.',
        ),
        findsOneWidget,
      );

      await press(tester, 'Cancel');

      expect(listed(tester, _tokens), [('Kobo bridge', 'Never used')]);
      expect((await api.access()).tokens, hasLength(1));
    });

    testWidgets('removing one takes that one away, and no other', (
      tester,
    ) async {
      final api = await asReader();
      await api.createToken('Kobo bridge');
      final spare = await api.createToken('Spare');
      await open(tester);

      await pressOn(tester, besideListed('Kobo bridge', 'Remove token'));
      // The dialog's own button says the same.
      await pressOn(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Remove token'),
        ),
      );

      expect(find.text('Token removed.'), findsOneWidget);
      expect(listed(tester, _tokens), [('Spare', 'Never used')]);
      expect(await hoard.client(token: spare.token).library(), isEmpty);
    });

    testWidgets('each "Remove token" tells a screen reader which', (
      tester,
    ) async {
      final api = await asReader();
      await api.createToken('Kobo bridge');
      await api.createToken('Spare');
      await open(tester);

      await expectSaid(tester, 'Remove token: Kobo bridge');
      await expectSaid(tester, 'Remove token: Spare');
    });
  });

  group('invites', () {
    testWidgets('are not offered to someone with none to give', (tester) async {
      await open(tester);

      await expectNowhere(tester, find.text(_invites));
    });

    group('on a server that takes people by invite', () {
      setUp(() {
        hoard = FakeHoard(invitesPerUser: 2, signup: Signup.invite);
        phone = signedInPhone(hoard);
      });

      testWidgets('the reader is told how many they can make', (tester) async {
        await open(tester);

        await expectShown(
          tester,
          'This server takes new accounts by invite only. Each invite works '
          'once. You can make 2 more invites. You answer for the people you '
          'invite: if you are removed for misuse, they can be too.',
        );
      });

      testWidgets('one made is shown once as a link, copied, and listed', (
        tester,
      ) async {
        final copied = useClipboard(tester);
        await open(tester);

        await typeInto(tester, 'Who is it for? (optional)', 'Wren');
        await press(tester, 'Create invite');

        await expectShown(tester, 'Send this link. It is not shown again.');
        final link = tester
            .widget<Secret>(
              find.descendant(
                of: sectionCalled(_invites),
                matching: find.byType(Secret),
              ),
            )
            .text;
        expect(link, startsWith('$phoneServer/?invite='));
        final code = Uri.parse(link).queryParameters['invite']!;
        expect(find.text('Or the code by itself: $code'), findsOneWidget);

        await press(tester, 'Copy link');

        expect(copied, [link]);
        expect(find.text('Link copied.'), findsOneWidget);
        await reveal(tester, listedCalled('Wren'));
        expect(listed(tester, _invites), [
          ('Wren', 'Not used yet · made Jun 15, 2026'),
        ]);
        await expectShown(
          tester,
          'This server takes new accounts by invite only. Each invite works '
          'once. You can make 1 more invite. You answer for the people you '
          'invite: if you are removed for misuse, they can be too.',
        );
        // The link lets someone in.
        final joined = await hoard.client().createAccount(
          username: 'wren',
          password: _password,
          invite: code,
        );
        expect(joined.username, 'wren');
      });

      testWidgets('to a screen reader an invite made is told in the order '
          'it is drawn: what is read out as it appears says to send the '
          'link; the box with the link is next, then the code by itself, '
          'which is not read out', (tester) async {
        final handle = tester.ensureSemantics();
        await open(tester);
        await press(tester, 'Create invite');
        const send = 'Send this link. It is not shown again.';
        await expectShown(tester, send);
        // (All of it on the screen: what is past the edge is not told.)
        await reveal(tester, find.text('Copy link'));

        final notice = tester.getSemantics(
          find.byWidgetPredicate(
            (widget) => widget is RichText && widget.text.toPlainText() == send,
          ),
        );
        expect(notice.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
        expect(notice.getSemanticsData().label, send);
        expect(told(tester, of: notice), [
          'Invite link (box)',
          startsWith('Or the code by itself: hoard-invite-'),
          'Copy link',
        ]);
        handle.dispose();
      });

      testWidgets('the Enter key in the note makes it, as the button does', (
        tester,
      ) async {
        await open(tester);

        await typeInto(tester, 'Who is it for? (optional)', 'Wren');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        await expectShown(tester, 'Send this link. It is not shown again.');
        await reveal(tester, listedCalled('Wren'));
      });

      testWidgets('one made without a note says so', (tester) async {
        await open(tester);

        await press(tester, 'Create invite');

        await reveal(tester, listedCalled('No note'));
        expect(listed(tester, _invites), [
          ('No note', 'Not used yet · made Jun 15, 2026'),
        ]);
      });

      testWidgets('when all are used, no more can be asked for', (
        tester,
      ) async {
        await open(tester);
        await press(tester, 'Create invite');

        await press(tester, 'Create invite');

        await expectShown(
          tester,
          'This server takes new accounts by invite only. Each invite works '
          'once. You have used all your invites. Withdrawing one nobody has '
          'used gives it back. You answer for the people you invite: if you '
          'are removed for misuse, they can be too.',
        );
        await expectNowhere(tester, find.text('Create invite'));
        await expectNowhere(
          tester,
          find.widgetWithText(TextField, 'Who is it for? (optional)'),
        );
      });

      testWidgets('withdrawing one is asked about, and gives it back', (
        tester,
      ) async {
        final api = await asReader();
        final made = await api.createInvite(note: 'Wren');
        await api.createInvite(note: 'Ash');
        await open(tester);

        await pressOn(tester, besideListed('Wren', 'Withdraw invite'));

        expect(
          find.text('Withdraw this invite? A link already sent stops working.'),
          findsOneWidget,
        );

        await press(tester, 'Cancel');

        expect(await api.invites(), hasLength(2));

        await pressOn(tester, besideListed('Wren', 'Withdraw invite'));
        await pressOn(
          tester,
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Withdraw invite'),
          ),
        );

        expect(find.text('Invite withdrawn.'), findsOneWidget);
        expect(listed(tester, _invites), [
          ('Ash', 'Not used yet · made Jun 15, 2026'),
        ]);
        // One more can be made again.
        await expectShown(tester, 'Create invite');
        await expectLater(
          hoard.client().createAccount(
            username: 'wren',
            password: _password,
            invite: made.code,
          ),
          throwsA(anything),
        );
      });

      testWidgets('one taken up says by whom, and cannot be withdrawn', (
        tester,
      ) async {
        final api = await asReader();
        final made = await api.createInvite(note: 'Wren');
        await hoard.client().createAccount(
          username: 'wren',
          password: _password,
          invite: made.code,
        );

        await open(tester);

        await reveal(tester, listedCalled('Wren'));
        expect(listed(tester, _invites), [
          ('Wren', 'Used by wren · made Jun 15, 2026'),
        ]);
        expect(find.text('Withdraw invite'), findsNothing);
      });

      testWidgets('each "Withdraw invite" tells a screen reader which', (
        tester,
      ) async {
        final api = await asReader();
        await api.createInvite(note: 'Wren');
        await api.createInvite();
        await open(tester);

        await expectSaid(tester, 'Withdraw invite: Wren');
        await expectSaid(tester, 'Withdraw invite: No note');
      });
    });

    testWidgets('made before the server was opened to anyone are still '
        'shown, with why they are not needed', (tester) async {
      hoard = FakeHoard(invitesPerUser: 2, signup: Signup.invite);
      phone = signedInPhone(hoard);
      await (await asReader()).createInvite(note: 'Wren');
      hoard.signup = Signup.open;

      await open(tester);

      await expectShown(
        tester,
        'Invites are only needed while sign-up is by invite. Right now '
        'anyone can make an account here. You can make 1 more invite. You '
        'answer for the people you invite: if you are removed for misuse, '
        'they can be too.',
      );
    });

    testWidgets('someone who runs the server has no count, and sees whose '
        'each invite is', (tester) async {
      hoard = FakeHoard(
        admins: {'keeper'},
        invitesPerUser: 2,
        signup: Signup.invite,
      );
      phone = signedInPhone(hoard, username: 'keeper');
      final keeper = await asReader();
      final forWren = await keeper.createInvite(note: 'Wren');
      final wren = await hoard.client().createAccount(
        username: 'wren',
        password: _password,
        invite: forWren.code,
      );
      await hoard.client(token: wren.token).createInvite(note: 'Ash');

      await open(tester);

      await expectShown(
        tester,
        'This server takes new accounts by invite only. Each invite works '
        'once. You answer for the people you invite: if you are removed for '
        'misuse, they can be too.',
      );
      await reveal(tester, listedCalled('Ash'));
      expect(listed(tester, _invites), [
        ('Ash', 'Not used yet · made Jun 15, 2026 · by wren'),
        ('Wren', 'Used by wren · made Jun 15, 2026'),
      ]);
    });
  });

  group('changing the password', () {
    testWidgets('needs both', (tester) async {
      await open(tester);

      await pressOn(tester, changePassword);

      // Said beside each box that is empty, and there until it is typed
      // into.
      for (final box in ['Current password', 'New password']) {
        expect(
          problemOf(tester, box),
          'Enter your current password and a new one.',
          reason: box,
        );
      }
      await tester.pump(const Duration(minutes: 1));
      expect(problemOf(tester, 'New password'), isNotNull);
      await typeInto(tester, 'New password', 'a');
      await tester.pump();
      expect(problemOf(tester, 'New password'), isNull);
      expect(problemOf(tester, 'Current password'), isNotNull);
    });

    testWidgets('needs a new one of 10 or more characters', (tester) async {
      await open(tester);

      await typeInto(tester, 'Current password', _password);
      await typeInto(tester, 'New password', 'too short');
      await pressOn(tester, changePassword);

      expect(
        problemOf(tester, 'New password'),
        'A password needs 10 or more characters.',
      );
      // The old one still signs in.
      expect(await elsewhere(), isNotEmpty);
    });

    testWidgets('with the wrong current one says so, and keeps what was '
        'typed', (tester) async {
      await open(tester);

      await typeInto(tester, 'Current password', 'not the password');
      await typeInto(tester, 'New password', 'a much newer password');
      await pressOn(tester, changePassword);

      expect(find.text('That did not work: Wrong password.'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'New password'))
            .controller!
            .text,
        'a much newer password',
      );
      expect(find.text('Sign in'), findsNothing);
    });

    testWidgets('changes it, says who was signed out, and empties the boxes', (
      tester,
    ) async {
      await elsewhere();
      await open(tester);

      await typeInto(tester, 'Current password', _password);
      await typeInto(tester, 'New password', 'a much newer password');
      await pressOn(tester, changePassword);

      expect(
        find.text('Password changed. Signed out of 1 other browser or app.'),
        findsOneWidget,
      );
      for (final box in ['Current password', 'New password']) {
        expect(
          tester
              .widget<TextField>(find.widgetWithText(TextField, box))
              .controller!
              .text,
          isEmpty,
        );
      }
      // Still signed in here; the new password is the one that works.
      await expectShown(tester, _here);
      await expectLater(elsewhere(), throwsA(anything));
      final again = await hoard.client().signIn(
        username: 'reader',
        password: 'a much newer password',
      );
      expect(again.username, 'reader');
    });

    testWidgets('once it is changed, whatever fills in forms (the phone’s '
        'password manager, a browser) is told that the form is done with, '
        'to keep the new one; not after a try that did not work', (
      tester,
    ) async {
      await open(tester);
      List<Object?> doneWith() => [
        for (final call in tester.testTextInput.log)
          if (call.method == 'TextInput.finishAutofillContext') call.arguments,
      ];
      tester.testTextInput.log.clear();

      await typeInto(tester, 'Current password', 'not the password');
      await typeInto(tester, 'New password', 'a much newer password');
      await pressOn(tester, changePassword);
      expect(find.text('That did not work: Wrong password.'), findsOneWidget);
      expect(doneWith(), isEmpty);

      await typeInto(tester, 'Current password', _password);
      await pressOn(tester, changePassword);
      expect(find.text('Password changed.'), findsOneWidget);
      expect(doneWith(), [true]);
    });

    testWidgets('with nobody else signed in says only that it changed', (
      tester,
    ) async {
      await open(tester);

      await typeInto(tester, 'Current password', _password);
      await typeInto(tester, 'New password', 'a much newer password');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text('Password changed.'), findsOneWidget);
    });

    testWidgets('with device tokens asks whether to withdraw them, ticked to '
        'start with, and withdraws them', (tester) async {
      final api = await asReader();
      final bridge = await api.createToken('Kobo bridge');
      await open(tester);

      await reveal(tester, find.text('Also withdraw device tokens'));
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isTrue,
      );
      await typeInto(tester, 'Current password', _password);
      await typeInto(tester, 'New password', 'a much newer password');
      await pressOn(tester, changePassword);

      expect(
        find.text(
          'Password changed. 1 device token withdrawn: make a new one for '
          'anything that should keep reporting.',
        ),
        findsOneWidget,
      );
      await expectLater(
        hoard.client(token: bridge.token).library(),
        throwsA(anything),
      );
      await expectShown(tester, _here);
    });

    testWidgets('unticked, device tokens keep working', (tester) async {
      final api = await asReader();
      final bridge = await api.createToken('Kobo bridge');
      await open(tester);

      await reveal(tester, find.text('Also withdraw device tokens'));
      await tester.tap(find.text('Also withdraw device tokens'));
      await tester.pump();
      await typeInto(tester, 'Current password', _password);
      await typeInto(tester, 'New password', 'a much newer password');
      await pressOn(tester, changePassword);

      expect(find.text('Password changed.'), findsOneWidget);
      expect(await hoard.client(token: bridge.token).library(), isEmpty);
    });

    testWidgets('with no device tokens does not ask', (tester) async {
      await open(tester);

      await reveal(tester, find.widgetWithText(TextField, 'New password'));
      expect(find.text('Also withdraw device tokens'), findsNothing);
    });

    testWidgets('neither password can be read on the screen', (tester) async {
      await open(tester);

      for (final box in ['Current password', 'New password']) {
        await reveal(tester, find.widgetWithText(TextField, box));
        expect(
          tester
              .widget<TextField>(find.widgetWithText(TextField, box))
              .obscureText,
          isTrue,
        );
      }
    });
  });

  group("the reader's data", () {
    testWidgets('on a phone, which cannot save a file, says where it can be '
        'downloaded', (tester) async {
      await open(tester);

      await expectShown(
        tester,
        'Everything this server holds about you, as one file. To download '
        'it, open your server in a browser: this app cannot save files.',
      );
      expect(find.text('Download my data'), findsNothing);
    });

    testWidgets('where a file can be saved, is saved as one', (tester) async {
      final saved = <String, String>{};
      await (await asReader()).createToken('Kobo bridge');
      await open(
        tester,
        inBrowser: true,
        saveFile: ({required name, required text}) async {
          saved[name] = text;
          return true;
        },
      );

      await expectShown(
        tester,
        'Everything this server holds about you, as one file.',
      );
      await press(tester, 'Download my data');

      expect(find.text('Saved.'), findsOneWidget);
      final data =
          jsonDecode(saved['fic-hoard-export.json']!) as Map<String, dynamic>;
      expect((data['user'] as Map)['username'], 'reader');
      expect(
        (data['tokens'] as List).map((each) => (each as Map)['name']),
        contains('Kobo bridge'),
      );
    });

    testWidgets('a place that cannot be written to is said, and the reader '
        'can choose another', (tester) async {
      var asked = 0;
      await open(
        tester,
        saveFile: ({required name, required text}) async {
          asked++;
          if (asked == 1) throw const FileNotSaved();
          return true;
        },
      );

      await press(tester, 'Download my data');
      expect(
        find.text('The file could not be saved there. Choose another place.'),
        findsOneWidget,
      );
      expect(find.text('Saved.'), findsNothing);

      await press(tester, 'Download my data');
      await expectShown(tester, 'Saved.');
    });

    testWidgets('a reader who chooses not to save is told nothing', (
      tester,
    ) async {
      await open(
        tester,
        saveFile: ({required name, required text}) async => false,
      );

      await press(tester, 'Download my data');

      expect(find.text('Saved.'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a server that cannot be reached is said, and nothing is '
        'saved', (tester) async {
      var saved = 0;
      await open(
        tester,
        saveFile: ({required name, required text}) async {
          saved++;
          return true;
        },
      );

      hoard.unreachable = true;
      await press(tester, 'Download my data');

      expect(
        find.text(
          'That did not work: The server did not answer. Check your '
          'connection and try again.',
        ),
        findsOneWidget,
      );
      expect(saved, 0);
    });

    testWidgets('leads to the licences of what the app is made with', (
      tester,
    ) async {
      await open(tester);

      await reveal(tester, find.text('Read the licences'));
      await tester.tap(find.text('Read the licences'));
      await tester.pump();
      // (Not pumpAndSettle: the licences go on loading out of sight, and it
      // would wait for ever. Half a second draws the page.)
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LicensePage), findsOneWidget);
      expect(find.text('Fic Hoard'), findsWidgets);
    });

    testWidgets('leads to the privacy page', (tester) async {
      await open(tester);

      await press(tester, 'Read the privacy page');

      expect(find.text('What is kept'), findsOneWidget);
      expectOpenPlace(tester, 'Account');
    });
  });

  group('this app', () {
    testWidgets('says which server it is connected to', (tester) async {
      await open(tester);

      await expectShown(tester, 'Connected to https://hoard.example.');
    });

    testWidgets('says its own version too, on a device where it has '
        'one', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        version: '1.2.3',
      );

      await expectShown(
        tester,
        'Fic Hoard for Android 1.2.3, connected to https://hoard.example.',
      );
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('on a device that is not an Android phone, the same '
        'without that word', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        version: '1.2.3',
      );

      await expectShown(
        tester,
        'Fic Hoard 1.2.3, connected to https://hoard.example.',
      );
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('where fics open inside the app, says what that is, and '
        'that Fic Hoard is unofficial', (tester) async {
      const reader =
          'Fics open inside the app as their text alone, in colours and '
          'type you choose, and your place is kept as you read. The text '
          'goes from its site to your screen and nowhere else; a fic you '
          'download to read offline is kept on this phone alone. Your sign-in '
          'for a fic site stays between you and that site: Fic Hoard never '
          'sees it. Fic Hoard is unofficial: it is not connected to Archive '
          'of Our Own, FanFiction.Net, SpaceBattles or Sufficient Velocity.';
      await open(tester);
      await expectNowhere(tester, find.text(reader));

      await pumpApp(
        tester,
        hoard: hoard,
        store: phone,
        location: '/account',
        reader: FakePhone().reader,
      );

      await expectShown(tester, reader);
    });

    testWidgets('in a browser there is no server to choose', (tester) async {
      await open(tester, inBrowser: true);

      await expectNowhere(tester, find.text('This app'));
      await expectNowhere(tester, find.text('Use another server'));
    });

    testWidgets('choosing a different server is asked about first', (
      tester,
    ) async {
      await open(tester);

      await press(tester, 'Use another server');

      expect(
        find.text(
          'Disconnect this app from this server and choose another? Your '
          'account here is not affected.',
        ),
        findsOneWidget,
      );

      await press(tester, 'Cancel');

      expect(find.text('Use another server'), findsOneWidget);
      expect(await phone.read(StoreKey.server), phoneServer);
    });

    testWidgets('choosing a different server forgets this one, and the '
        'account is untouched', (tester) async {
      await open(tester);

      await press(tester, 'Use another server');
      await press(tester, 'Disconnect');

      expect(find.text('Server address'), findsOneWidget);
      expect(await phone.read(StoreKey.server), isNull);
      expect(await phone.read(StoreKey.token), isNull);
      // The account is still there to sign in to.
      expect(await elsewhere(), isNotEmpty);
    });
  });

  group('deleting the account', () {
    testWidgets('asks for the password, in a box that hides it', (
      tester,
    ) async {
      await open(tester);

      await press(tester, 'Delete my account');

      expect(find.text('Delete your account?'), findsOneWidget);
      expect(
        find.text(
          'Your account, hoard and reading log are removed from this '
          'server. This cannot be undone.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Your password'))
            .obscureText,
        isTrue,
      );
    });

    testWidgets('opens with the cursor in the password’s box: typed at '
        'once, the box not touched first', (tester) async {
      await open(tester);

      await press(tester, 'Delete my account');

      expect(tester.testTextInput.isVisible, isTrue);
      tester.testTextInput.enterText('not the password');
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Your password'))
            .controller!
            .text,
        'not the password',
      );
    });

    testWidgets('once the question is put away, whatever fills in forms is '
        'told that the form is done with, and to keep nothing of it', (
      tester,
    ) async {
      await open(tester);
      await press(tester, 'Delete my account');
      await typeInto(tester, 'Your password', 'not the password');
      tester.testTextInput.log.clear();

      await press(tester, 'Cancel');

      expect(find.text('Delete your account?'), findsNothing);
      expect(
        [
          for (final call in tester.testTextInput.log)
            if (call.method == 'TextInput.finishAutofillContext')
              call.arguments,
        ],
        [false],
      );
    });

    testWidgets('cancelling deletes nothing', (tester) async {
      await open(tester);
      await press(tester, 'Delete my account');

      await press(tester, 'Cancel');

      expect(find.text('Delete your account?'), findsNothing);
      expect(await elsewhere(), isNotEmpty);
    });

    testWidgets('without the password asks for it', (tester) async {
      await open(tester);
      await press(tester, 'Delete my account');

      await pressOn(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete my account'),
        ),
      );

      expect(find.text('Enter your password first.'), findsOneWidget);
      expect(await elsewhere(), isNotEmpty);
    });

    testWidgets('with the wrong password says so in the dialog, and deletes '
        'nothing', (tester) async {
      await open(tester);
      await press(tester, 'Delete my account');

      await typeInto(tester, 'Your password', 'not the password');
      await pressOn(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete my account'),
        ),
      );

      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Wrong password.'),
        ),
        findsOneWidget,
      );
      expect(await phone.read(StoreKey.token), isNotNull);
      expect(await elsewhere(), isNotEmpty);
    });

    testWidgets('with the password removes the account, and says so at the '
        'sign-in screen', (tester) async {
      await open(tester);
      await press(tester, 'Delete my account');

      await typeInto(tester, 'Your password', _password);
      await pressOn(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete my account'),
        ),
      );

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Your account has been deleted.'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(await phone.read(StoreKey.token), isNull);
      await expectLater(elsewhere(), throwsA(anything));
    });

    testWidgets('is not offered to someone who runs the server, and says '
        'why', (tester) async {
      hoard = FakeHoard(admins: {'keeper'});
      phone = signedInPhone(hoard, username: 'keeper');

      await open(tester);

      await expectShown(
        tester,
        'Your account helps run this server, so it cannot be deleted here: '
        "take it off the server's admin list first.",
      );
      expect(find.text('Delete my account'), findsNothing);
    });
  });

  group('running the server', () {
    testWidgets('is not shown to someone who does not', (tester) async {
      await open(tester);

      await expectNowhere(tester, find.text('Manage people'));
    });

    testWidgets('leads to the people on it', (tester) async {
      hoard = FakeHoard(admins: {'keeper'});
      phone = signedInPhone(hoard, username: 'keeper');
      await open(tester);

      await press(tester, 'Manage people');

      expect(find.text('People on this server'), findsOneWidget);
      expectOpenPlace(tester, 'Account');
    });
  });

  testWidgets('every part of the screen has a heading a screen reader can '
      'jump to', (tester) async {
    hoard = FakeHoard(admins: {'keeper'}, signup: Signup.invite);
    phone = signedInPhone(hoard, username: 'keeper');
    await open(tester);
    final handle = tester.ensureSemantics();

    for (final title in [
      'Signed in as keeper',
      'Running this server',
      _script,
      _tokens,
      _invites,
      'Change password',
      _data,
      'This app',
      'Delete account',
    ]) {
      final section = find.byWidgetPredicate(
        (widget) => widget is Section && widget.title == title,
      );
      await reveal(tester, section);
      expect(
        tester.getSemantics(
          find.descendant(of: section, matching: find.text(title)).first,
        ),
        isSemantics(isHeader: true),
        reason: title,
      );
    }
    handle.dispose();
  });
}

/// What is said to be wrong beside the box called [name]; null: nothing.
String? problemOf(WidgetTester tester, String name) => tester
    .widget<TextField>(find.widgetWithText(TextField, name))
    .decoration
    ?.errorText;
