import 'dart:async';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';

const _password = 'correct horse battery';

void main() {
  late FakeHoard hoard;
  late MemoryStore store;

  Session session({Uri? home}) => Session(
    store: store,
    connect: (address) => hoard.client(server: address),
    home: home,
  );

  setUp(() {
    hoard = FakeHoard();
    store = MemoryStore();
  });

  group('the address a reader types', () {
    const cases = {
      'hoard.example': 'https://hoard.example',
      '  hoard.example  ': 'https://hoard.example',
      'https://hoard.example/': 'https://hoard.example',
      'HTTPS://Hoard.Example/hoard?x=1': 'https://hoard.example',
      'http://192.168.0.15:8880': 'http://192.168.0.15:8880',
      'hoard.example:8443/': 'https://hoard.example:8443',
    };
    for (final MapEntry(key: typed, value: used) in cases.entries) {
      test('"$typed" is $used', () {
        expect('${serverAddress(typed)}', used);
      });
    }

    for (final typed in ['', '   ', 'https://', 'http:///nowhere']) {
      test('"$typed" is no address', () {
        expect(serverAddress(typed), isNull);
      });
    }
  });

  test('a first start asks for a server', () async {
    final s = session();
    expect(s.stage, SessionStage.starting);

    await s.start();

    expect(s.stage, SessionStage.needsServer);
    expect(s.busy, isFalse);
  });

  test('a server is taken only if a Fic Hoard server answers there', () async {
    final s = session();
    await s.start();

    await expectLater(s.chooseServer('  '), throwsFormatException);
    hoard.unreachable = true;
    await expectLater(
      s.chooseServer('hoard.example'),
      throwsA(isA<Unreachable>()),
    );
    expect(s.stage, SessionStage.needsServer);
    expect(await store.read(StoreKey.server), isNull);

    hoard.unreachable = false;
    await s.chooseServer('hoard.example');

    expect(s.stage, SessionStage.signedOut);
    expect('${s.api!.server}', 'https://hoard.example');
    expect(await store.read(StoreKey.server), 'https://hoard.example');
  });

  test('a sign-in is kept, and found again at the next start', () async {
    hoard.join('reader');
    final first = session();
    await first.start();
    await first.chooseServer('hoard.example');

    await first.signIn(username: 'reader', password: _password);

    expect(first.stage, SessionStage.signedIn);
    expect(first.account!.username, 'reader');
    expect(await store.read(StoreKey.token), isNotNull);

    final second = session();
    await second.start();

    expect(second.stage, SessionStage.signedIn);
    expect(second.account!.username, 'reader');
  });

  test('a refused sign-in changes nothing and says why', () async {
    hoard.join('reader');
    final s = session();
    await s.start();
    await s.chooseServer('hoard.example');

    await expectLater(
      s.signIn(username: 'reader', password: 'not the password'),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'bad_credentials')),
    );

    expect(s.stage, SessionStage.signedOut);
    expect(s.busy, isFalse);
    expect(await store.read(StoreKey.token), isNull);
  });

  test('a new account is signed in at once', () async {
    final s = session();
    await s.start();
    await s.chooseServer('hoard.example');

    await s.createAccount(username: 'newcomer', password: _password);

    expect(s.stage, SessionStage.signedIn);
    expect(s.account!.username, 'newcomer');
  });

  test('a sign-in ended elsewhere is forgotten here', () async {
    final token = hoard.join('reader');
    await store.write(StoreKey.server, 'https://hoard.example');
    await store.write(StoreKey.token, token);
    hoard.endSignIns();

    final s = session();
    await s.start();

    expect(s.stage, SessionStage.signedOut);
    expect(await store.read(StoreKey.token), isNull);
  });

  test('a server that does not answer is not a sign-out', () async {
    final token = hoard.join('reader');
    await store.write(StoreKey.server, 'https://hoard.example');
    await store.write(StoreKey.token, token);
    hoard.unreachable = true;

    final s = session();
    await s.start();

    expect(s.stage, SessionStage.unreachable);
    expect(await store.read(StoreKey.token), token);

    hoard.unreachable = false;
    await s.retry();

    expect(s.stage, SessionStage.signedIn);
  });

  test(
    'signing out forgets the sign-in, even with no server to tell',
    () async {
      final token = hoard.join('reader');
      await store.write(StoreKey.server, 'https://hoard.example');
      await store.write(StoreKey.token, token);
      final s = session();
      await s.start();
      hoard.unreachable = true;

      await s.signOut();

      expect(s.stage, SessionStage.signedOut);
      expect(await store.read(StoreKey.token), isNull);
      expect(await store.read(StoreKey.server), 'https://hoard.example');
    },
  );

  test('another server can be chosen: the first is forgotten', () async {
    final s = session();
    await s.start();
    await s.chooseServer('hoard.example');

    await s.forgetServer();

    expect(s.stage, SessionStage.needsServer);
    expect(await store.read(StoreKey.server), isNull);
  });

  test('in a browser the server is the one the page came from', () async {
    final s = session(home: Uri.parse('https://hoard.example'));

    await s.start();

    expect(s.choosesServer, isFalse);
    expect(s.stage, SessionStage.signedOut);
    expect('${s.api!.server}', 'https://hoard.example');
  });

  test('busy is true exactly while a question is unanswered', () async {
    final s = session();
    final seen = <bool>[];
    s.addListener(() => seen.add(s.busy));

    final asking = s.start();
    expect(s.busy, isTrue);
    await asking;

    expect(s.busy, isFalse);
    expect(seen.first, isTrue);
    expect(seen.last, isFalse);
  });

  group('what the account may do', () {
    late Session s;

    setUp(() async {
      hoard = FakeHoard(invitesPerUser: 2, signup: Signup.invite);
      store = MemoryStore({
        StoreKey.server: 'https://hoard.example',
        StoreKey.token: hoard.join('reader'),
      });
      s = session();
      await s.start();
    });

    test('is asked for again, and whoever is watching is told', () async {
      expect(s.account!.invitesLeft, 2);
      await s.api!.createInvite();
      var told = 0;
      s.addListener(() => told++);

      await s.refreshAccount();

      expect(s.account!.invitesLeft, 1);
      expect(told, 1);
    });

    test('stays as it was known when the server does not answer', () async {
      await s.api!.createInvite();
      hoard.unreachable = true;

      await s.refreshAccount();

      expect(s.stage, SessionStage.signedIn);
      expect(s.account!.invitesLeft, 2);
    });

    test('is nothing once the sign-in has been ended elsewhere', () async {
      hoard.endSignIns();

      await s.refreshAccount();

      expect(s.stage, SessionStage.signedOut);
      expect(s.account, isNull);
      expect(await store.read(StoreKey.token), isNull);
    });

    test('an account that has been deleted leaves nothing of it here, and '
        'keeps the server', () async {
      await s.accountGone();

      expect(s.stage, SessionStage.signedOut);
      expect(s.account, isNull);
      expect(await store.read(StoreKey.token), isNull);
      expect(await store.read(StoreKey.server), 'https://hoard.example');
    });
  });

  group('leaving, and what the way in says afterwards', () {
    final home = Uri.parse('https://hoard.example');

    Future<Session> signedIn({bool inBrowser = true}) async {
      hoard.join('reader');
      if (!inBrowser) await store.write(StoreKey.server, '$home');
      final s = session(home: inBrowser ? home : null);
      await s.start();
      await s.signIn(username: 'reader', password: _password);
      expect(s.stage, SessionStage.signedIn);
      expect(s.notice, isNull);
      return s;
    }

    test('signing out ends the sign-in on the server, and says so', () async {
      final s = await signedIn();
      final token = await store.read(StoreKey.token);

      await s.signOut();

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.signedOut);
      expect(s.holdsSignIn, isFalse);
      await expectLater(
        hoard.client(token: token).account(),
        throwsA(isA<ApiError>()),
      );
    });

    test('signing out while the server does not answer still signs out '
        'here, and says the server was not told', () async {
      final s = await signedIn();
      hoard.unreachable = true;

      await s.signOut();

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.signedOutUntold);
      expect(await store.read(StoreKey.token), isNull);
    });

    test('a server that never answers is not waited for', () async {
      final s = await signedIn();
      hoard.holding = Completer<void>();

      await s.signOut(patience: const Duration(milliseconds: 20));

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.signedOutUntold);
      expect(await store.read(StoreKey.token), isNull);
    });

    test('a sign-in that had ended already is simply signed out', () async {
      final s = await signedIn();
      hoard.endSignIns();

      await s.signOut();

      expect(s.notice, SessionNotice.signedOut);
    });

    test('the sign-in can be put down without the server', () async {
      final s = await signedIn();
      hoard.unreachable = true;
      await s.retry();
      expect(s.stage, SessionStage.unreachable);
      expect(s.holdsSignIn, isTrue);

      await s.signOutHere();

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.signedOutUntold);
      expect(s.holdsSignIn, isFalse);
      expect(await store.read(StoreKey.token), isNull);
    });

    test('a sign-in the server ended while the app was closed is said at '
        'the start', () async {
      await signedIn();
      hoard.endSignIns();

      final next = session(home: home);
      await next.start();

      expect(next.stage, SessionStage.signedOut);
      expect(next.notice, SessionNotice.wasSignedOut);
    });

    test('someone who was never signed in is told nothing', () async {
      final s = session(home: home);
      await s.start();

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, isNull);
    });

    test('what was said goes at the next attempt to sign in, good or '
        'not', () async {
      final s = await signedIn();
      await s.signOut();

      await expectLater(
        s.signIn(username: 'reader', password: 'not the password'),
        throwsA(isA<ApiError>()),
      );

      expect(s.notice, isNull);
    });

    for (final (inBrowser, name) in [
      (true, 'Fic Hoard in a browser'),
      (false, 'Fic Hoard app'),
    ]) {
      test('the sign-in is named for where it was made: $name', () async {
        final s = await signedIn(inBrowser: inBrowser);

        final access = await s.api!.access();

        // With the sign-in that `join` made ("sign-up").
        expect(access.sessions.map((each) => each.name), contains(name));
      });
    }
  });
}
