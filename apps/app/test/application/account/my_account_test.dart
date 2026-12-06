// The reader's own account, and everyone's for the people who run a
// server: what is fetched, what each change leaves behind, and what
// happens when the server refuses.

import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/account/my_account.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/pump_app.dart';

const _password = 'correct horse battery';

/// A connection code read the way the browser script reads one
/// (`parseConnectionCode` in `packages/content/src/platform.ts`).
({String server, String token})? _read(String code) {
  const prefix = 'fichoard1.';
  if (!code.startsWith(prefix)) return null;
  final letters = code.substring(prefix.length);
  if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(letters)) return null;
  final json = jsonDecode(
    utf8.decode(base64Url.decode(base64Url.normalize(letters))),
  ) as Map<String, dynamic>;
  final server = json['s'];
  final token = json['t'];
  if (server is! String || token is! String) return null;
  if (!RegExp(r'^https?://[^/]+$').hasMatch(server)) return null;
  if (!token.startsWith('fh_')) return null;
  return (server: server, token: token);
}

void main() {
  late FakeHoard hoard;
  late MemoryStore phone;
  late Session session;

  Future<Session> signedIn(MemoryStore store) async {
    final session = Session(
      store: store,
      connect: (address) => hoard.client(server: address),
    );
    await session.start();
    addTearDown(session.dispose);
    return session;
  }

  /// Signs "reader" in somewhere else.
  Future<String> elsewhere({String username = 'reader'}) async =>
      (await hoard.client().signIn(
        username: username,
        password: _password,
      )).token;

  Matcher refusal(String message) =>
      throwsA(isA<ApiError>().having((e) => e.message, 'message', message));

  group('a connection code', () {
    test('is read by the browser script as the server and the token', () {
      final code = connectionCode(
        Uri.parse('https://hoard.example/some/page?x=1'),
        'fh_0123456789abcdef~?>',
      );

      expect(_read(code), (
        server: 'https://hoard.example',
        token: 'fh_0123456789abcdef~?>',
      ));
    });

    test('keeps a port, and plain http for a server at home', () {
      final code = connectionCode(
        Uri.parse('http://192.168.0.15:8880/'),
        'fh_abc',
      );

      expect(_read(code)!.server, 'http://192.168.0.15:8880');
    });

    test('has no padding, whatever the length', () {
      for (var extra = 0; extra < 4; extra++) {
        final code = connectionCode(
          Uri.parse('https://hoard.example'),
          'fh_${'x' * extra}',
        );
        expect(code, isNot(contains('=')));
        expect(_read(code)!.token, 'fh_${'x' * extra}');
      }
    });
  });

  group('the reader', () {
    late MyAccount mine;

    setUp(() async {
      hoard = FakeHoard(invitesPerUser: 2, signup: Signup.invite);
      phone = signedInPhone(hoard);
      session = await signedIn(phone);
      mine = MyAccount(
        account: session.api!,
        server: session.api!.server,
        session: session,
      );
      addTearDown(mine.dispose);
    });

    test('knows nothing until the server has answered', () async {
      expect(mine.access, isNull);
      expect(mine.invites, isNull);
      expect(mine.elsewhere, 0);

      final loading = mine.load();
      expect(mine.loading, isTrue);
      await loading;

      expect(mine.loading, isFalse);
      expect(mine.problem, isNull);
      expect(mine.access!.tokens, isEmpty);
      expect(mine.access!.sessions.single.current, isTrue);
      expect(mine.invites, isEmpty);
    });

    test('is told how many other places are signed in', () async {
      await elsewhere();
      await elsewhere();

      await mine.load();

      expect(mine.elsewhere, 2);
    });

    test('is told why when the server cannot be reached', () async {
      hoard.unreachable = true;

      await mine.load();

      expect(mine.access, isNull);
      expect(mine.problem, isA<Unreachable>());

      hoard.unreachable = false;
      await mine.load();

      expect(mine.problem, isNull);
      expect(mine.access, isNotNull);
    });

    test('keeps what was known when a later look fails', () async {
      await mine.load();
      hoard.unreachable = true;

      await mine.load();

      expect(mine.problem, isNull);
      expect(mine.access, isNotNull);
    });

    test('is signed out here when the sign-in was ended elsewhere', () async {
      hoard.endSignIns();

      await mine.load();

      expect(session.stage, SessionStage.signedOut);
      expect(await phone.read(StoreKey.token), isNull);
    });

    test('does not ask twice at once', () async {
      var told = 0;
      mine.addListener(() => told++);

      await Future.wait([mine.load(), mine.load()]);

      // Once for "looking", once for the answer.
      expect(told, 2);
    });

    test('one change at a time: a second press while the first is on its '
        'way is not a second request', () async {
      await mine.load();
      final before = mine.access!.tokens.length;
      final answer = hoard.holding = Completer<void>();

      final first = mine.createToken('E-reader');
      final second = mine.createToken('E-reader');
      final other = mine.signOutElsewhere();
      expect(mine.changing, isTrue);
      expect(await second, isFalse);
      expect(await other, isNull);
      hoard.holding = null;
      answer.complete();

      expect(await first, isTrue);
      expect(mine.changing, isFalse);
      expect(mine.access!.tokens.length, before + 1);
      // And the next one is made as usual.
      expect(await mine.createToken('Another'), isTrue);
      expect(mine.access!.tokens.length, before + 2);
    });

    test('a change that is refused does not stand in the way of the '
        'next', () async {
      await mine.load();
      hoard.unreachable = true;
      await expectLater(mine.createCode(), throwsA(isA<Unreachable>()));
      hoard.unreachable = false;

      expect(mine.changing, isFalse);
      expect(await mine.createCode(), isTrue);
    });

    group('making a connection code', () {
      test('makes a token that works, called Browser script', () async {
        await mine.load();

        await mine.createCode();

        final read = _read(mine.newCode!)!;
        expect(read.server, phoneServer);
        expect(mine.access!.tokens.single.name, 'Browser script');
        // The token in the code opens the hoard.
        expect(await hoard.client(token: read.token).library(), isEmpty);
      });

      test('again makes another, and shows the newest', () async {
        await mine.createCode();
        final first = mine.newCode;

        await mine.createCode();

        expect(mine.newCode, isNot(first));
        expect(mine.access!.tokens, hasLength(2));
      });
    });

    group('device tokens', () {
      test('one made is shown once, and listed', () async {
        await mine.createToken('Kobo bridge');

        expect(mine.newToken!.name, 'Kobo bridge');
        expect(mine.newToken!.token, startsWith('fh_'));
        expect(mine.access!.tokens.single.name, 'Kobo bridge');
        expect(mine.access!.tokens.single.lastUsedAt, isNull);
      });

      test('a name the server will not take is refused', () async {
        await expectLater(
          mine.createToken('x' * 101),
          throwsA(isA<ApiError>()),
        );

        expect(mine.newToken, isNull);
      });

      test('one removed stops working, and is no longer shown', () async {
        await mine.createToken('Kobo bridge');
        final made = mine.newToken!;

        await mine.removeToken(mine.access!.tokens.single);

        expect(mine.access!.tokens, isEmpty);
        expect(mine.newToken, isNull);
        await expectLater(
          hoard.client(token: made.token).library(),
          throwsA(isA<ApiError>().having((e) => e.signedOut, 'out', isTrue)),
        );
      });

      test('removing one leaves another just made on the screen', () async {
        await mine.createToken('Old bridge');
        final old = mine.access!.tokens.single;
        await mine.createToken('New bridge');

        await mine.removeToken(old);

        expect(mine.newToken!.name, 'New bridge');
        expect(mine.access!.tokens.single.name, 'New bridge');
      });

      test('removing one already gone is refused', () async {
        await mine.createToken('Kobo bridge');
        final token = mine.access!.tokens.single;
        await mine.removeToken(token);

        await expectLater(mine.removeToken(token), refusal('No such token.'));
      });
    });

    group('signing out everywhere else', () {
      test('ends the other sign-ins and says how many', () async {
        final other = await elsewhere();
        await elsewhere();
        await mine.load();

        expect(await mine.signOutElsewhere(), 2);

        expect(mine.elsewhere, 0);
        expect(session.stage, SessionStage.signedIn);
        await expectLater(
          hoard.client(token: other).library(),
          throwsA(isA<ApiError>()),
        );
      });

      test('leaves device tokens working', () async {
        await mine.createToken('Kobo bridge');
        final bridge = mine.newToken!.token;

        expect(await mine.signOutElsewhere(), 0);

        expect(await hoard.client(token: bridge).library(), isEmpty);
      });
    });

    group('changing the password', () {
      test('takes the new one, and ends the other sign-ins', () async {
        await elsewhere();

        final done = await mine.changePassword(
          current: _password,
          password: 'a much newer password',
          withdrawTokens: false,
        );

        expect(done, (ended: 1, withdrawn: 0));
        expect(mine.elsewhere, 0);
        expect(session.stage, SessionStage.signedIn);
        await expectLater(elsewhere(), throwsA(isA<ApiError>()));
        final again = await hoard.client().signIn(
          username: 'reader',
          password: 'a much newer password',
        );
        expect(again.username, 'reader');
      });

      test('with the wrong current one changes nothing', () async {
        await expectLater(
          mine.changePassword(
            current: 'not it',
            password: 'a newer password',
            withdrawTokens: true,
          ),
          refusal('Wrong password.'),
        );

        // Still signed in, and the old password still works.
        expect(session.stage, SessionStage.signedIn);
        expect(await elsewhere(), isNotEmpty);
      });
    });

    group('invites', () {
      test('one made is shown once, with its link, and counted', () async {
        expect(session.account!.invitesLeft, 2);

        await mine.createInvite('  For Wren ');

        final made = mine.newInvite!;
        expect(made.note, 'For Wren');
        expect('${mine.inviteLink(made)}', '$phoneServer/?invite=${made.code}');
        expect(mine.invites!.single.note, 'For Wren');
        expect(mine.invites!.single.used, isFalse);
        expect(session.account!.invitesLeft, 1);
      });

      test('a note left empty is no note', () async {
        await mine.createInvite('   ');

        expect(mine.newInvite!.note, isNull);
        expect(mine.invites!.single.note, isNull);
      });

      test('no more can be made than the server allows', () async {
        await mine.createInvite('one');
        await mine.createInvite('two');

        await expectLater(
          mine.createInvite('three'),
          refusal('You have used all your invites.'),
        );
        expect(mine.invites, hasLength(2));
        expect(session.account!.invitesLeft, 0);
      });

      test('one withdrawn stops working, and is given back', () async {
        await mine.createInvite('For Wren');
        final code = mine.newInvite!.code;

        await mine.withdrawInvite(mine.invites!.single);

        expect(mine.invites, isEmpty);
        expect(session.account!.invitesLeft, 2);
        await expectLater(
          hoard.client().createAccount(
            username: 'wren',
            password: _password,
            invite: code,
          ),
          throwsA(isA<ApiError>()),
        );
      });

      test('one taken up says by whom, and cannot be withdrawn', () async {
        await mine.createInvite('For Wren');
        await hoard.client().createAccount(
          username: 'wren',
          password: _password,
          invite: mine.newInvite!.code,
        );

        await mine.load();

        final taken = mine.invites!.single;
        expect(taken.used, isTrue);
        expect(taken.usedBy, 'wren');
        await expectLater(
          mine.withdrawInvite(taken),
          refusal('No unused invite with that id.'),
        );
      });
    });

    test('everything held about them comes as text to keep', () async {
      await mine.createToken('Kobo bridge');

      final text = await mine.export();

      final data = jsonDecode(text) as Map<String, dynamic>;
      expect((data['user'] as Map)['username'], 'reader');
      expect(data.keys, containsAll(['tokens', 'invites', 'library']));
      // Set out for a person to read.
      expect(text, contains('\n  "user"'));
      // Never what would let someone act as them.
      expect(text, isNot(contains(mine.newToken!.token)));
      expect(text, isNot(contains(_password)));
    });

    group('deleting the account', () {
      test('with the wrong password deletes nothing', () async {
        await expectLater(mine.delete('not it'), refusal('Wrong password.'));

        expect(session.stage, SessionStage.signedIn);
        expect(await phone.read(StoreKey.token), isNotNull);
      });

      test('removes it, and the sign-in on this device', () async {
        await mine.delete(_password);

        expect(session.stage, SessionStage.signedOut);
        expect(session.account, isNull);
        expect(await phone.read(StoreKey.token), isNull);
        // The server is still the one this device uses.
        expect(await phone.read(StoreKey.server), phoneServer);
        await expectLater(elsewhere(), throwsA(isA<ApiError>()));
      });
    });

    test('a change refused because the sign-in ended signs out here', () async {
      await mine.load();
      hoard.endSignIns();

      await expectLater(
        mine.createToken('Kobo bridge'),
        throwsA(isA<ApiError>().having((e) => e.signedOut, 'out', isTrue)),
      );

      expect(session.stage, SessionStage.signedOut);
    });

    test('a look that works after one that failed shows what changed '
        'meanwhile', () async {
      await mine.load();
      final made = await session.api!.createToken('Kobo bridge');
      hoard.unreachable = true;
      await mine.load();
      expect(mine.access!.tokens, isEmpty);
      hoard.unreachable = false;

      await mine.load();

      expect(mine.access!.tokens.single.id, made.id);
    });
  });

  group('someone who runs the server', () {
    late People people;

    setUp(() async {
      hoard = FakeHoard(
        admins: {'keeper'},
        invitesPerUser: 2,
        signup: Signup.invite,
      );
      phone = signedInPhone(hoard, username: 'keeper');
      session = await signedIn(phone);
      people = People(people: session.api!, session: session);
      addTearDown(people.dispose);
    });

    /// Lets [name] in on an invite made by [by].
    Future<String> letIn(String name, {required String by}) async {
      final host = hoard.client(
        token: (await hoard.client().signIn(
          username: by,
          password: _password,
        )).token,
      );
      final invite = await host.createInvite(note: 'for $name');
      return (await hoard.client().createAccount(
        username: name,
        password: _password,
        invite: invite.code,
      )).token;
    }

    Person called(String name) =>
        people.everyone!.singleWhere((each) => each.username == name);

    test('has no invite allowance: theirs are not counted', () async {
      expect(session.account!.admin, isTrue);
      expect(session.account!.invitesLeft, isNull);
    });

    test('sees everyone, who let them in, and how many they let in', () async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');

      await people.load();

      expect(people.everyone!.map((each) => each.username), [
        'keeper',
        'wren',
        'ash',
      ]);
      expect(called('keeper').admin, isTrue);
      expect(called('keeper').invited, 2);
      expect(called('wren').invitedBy, 'keeper');
      expect(called('wren').invited, 1);
      expect(called('ash').invitedBy, 'wren');
      expect(called('ash').invited, 0);
    });

    test('is told why when the list cannot be fetched', () async {
      hoard.unreachable = true;

      await people.load();

      expect(people.everyone, isNull);
      expect(people.problem, isA<Unreachable>());
    });

    test('signing someone out ends their sign-ins and tokens', () async {
      final theirs = await letIn('wren', by: 'keeper');
      await hoard.client(token: theirs).createToken('Kobo bridge');
      await people.load();

      // The sign-in from joining, and the device token.
      expect(await people.signOut(called('wren')), 2);

      await expectLater(
        hoard.client(token: theirs).library(),
        throwsA(isA<ApiError>()),
      );
      // They can come back with their password.
      expect(await elsewhere(username: 'wren'), isNotEmpty);
    });

    test('a suspension keeps someone out until it is lifted', () async {
      await letIn('wren', by: 'keeper');
      await people.load();

      await people.suspend(called('wren'), suspended: true);

      expect(called('wren').suspended, isTrue);
      await expectLater(
        elsewhere(username: 'wren'),
        throwsA(isA<ApiError>().having((e) => e.code, 'code', 'suspended')),
      );

      await people.suspend(called('wren'), suspended: false);

      expect(called('wren').suspended, isFalse);
      expect(await elsewhere(username: 'wren'), isNotEmpty);
    });

    test('deleting someone leaves those they let in', () async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');
      await people.load();

      expect(await people.delete(called('wren')), ['wren']);

      expect(people.everyone!.map((each) => each.username), ['keeper', 'ash']);
      // Whoever let wren in now answers for ash.
      expect(called('ash').invitedBy, 'keeper');
    });

    test('deleting someone with everyone they let in says who went', () async {
      await letIn('wren', by: 'keeper');
      await letIn('ash', by: 'wren');
      await letIn('birch', by: 'ash');
      await people.load();

      expect(
        await people.delete(called('wren'), invited: true),
        unorderedEquals(['wren', 'ash', 'birch']),
      );

      expect(people.everyone!.map((each) => each.username), ['keeper']);
    });

    test('cannot act on someone who runs the server', () async {
      await people.load();

      await expectLater(
        people.delete(called('keeper')),
        throwsA(isA<ApiError>()),
      );

      expect(people.everyone, hasLength(1));
      expect(session.stage, SessionStage.signedIn);
    });

    test('someone who does not run it is refused the list', () async {
      final theirs = await letIn('wren', by: 'keeper');
      final other = await signedIn(
        MemoryStore({StoreKey.server: phoneServer, StoreKey.token: theirs}),
      );
      final list = People(people: other.api!, session: other);
      addTearDown(list.dispose);

      await list.load();

      expect(list.everyone, isNull);
      expect(
        list.problem,
        isA<ApiError>().having((e) => e.status, 'status', 403),
      );
      expect(other.stage, SessionStage.signedIn);
    });
  });
}
