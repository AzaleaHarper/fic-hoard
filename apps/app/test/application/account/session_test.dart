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

  test("what else is the reader's goes with a sign-in ended elsewhere, "
      'found out at a cold start', () async {
    final token = hoard.join('reader');
    await store.write(StoreKey.server, 'https://hoard.example');
    await store.write(StoreKey.token, token);
    hoard.endSignIns();
    var gone = 0;
    final s = session()..alsoForget(({required byServer}) async => gone++);

    await s.start();

    expect(s.stage, SessionStage.signedOut);
    expect(gone, 1);
  });

  test("what else is the reader's goes at a sign-out here, and not with a "
      'server that does not answer', () async {
    hoard.join('reader');
    var gone = 0;
    final s = session()..alsoForget(({required byServer}) async => gone++);
    await s.start();
    await s.chooseServer('hoard.example');
    await s.signIn(username: 'reader', password: _password);
    expect(gone, 0);

    hoard.unreachable = true;
    await s.retry();
    expect(s.stage, SessionStage.unreachable);
    expect(gone, 0, reason: 'a server not answering signs nobody out');

    await s.signOutHere();
    expect(gone, 1);
  });

  test("what else is the reader's goes when the device is disconnected "
      'from their server too', () async {
    hoard.join('reader');
    var gone = 0;
    final s = session()..alsoForget(({required byServer}) async => gone++);
    await s.start();
    await s.chooseServer('hoard.example');
    await s.signIn(username: 'reader', password: _password);

    await s.forgetServer();

    expect(s.stage, SessionStage.needsServer);
    expect(gone, 1);
  });

  test("connecting back to a server says its reader's things are back, "
      'for what holds a copy of them to read again', () async {
    hoard.join('reader');
    var reread = 0;
    final s = session()..alsoReread(() => reread++);
    await s.start();
    await s.chooseServer('hoard.example');
    await s.signIn(username: 'reader', password: _password);
    await s.forgetServer();

    await s.chooseServer('hoard.example');

    expect(s.stage, SessionStage.signedIn);
    expect(reread, 2, reason: 'once per server chosen');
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
    expect(await store.read(StoreKey.signIns), isNull);
  });

  group('what is the reader’s and what is the device’s', () {
    const look = '{"font":"lora"}';
    const view = '{"shelf":"reading"}';
    const asked = '["ao3:7"]';
    const saved = '[{"name":"Long WIPs","filters":"words>100k"}]';

    Future<Session> signedIn() async {
      hoard.join('reader');
      final s = session();
      await s.start();
      await s.chooseServer('hoard.example');
      await s.signIn(username: 'reader', password: _password);
      await store.write(StoreKey.hoardView, view);
      await store.write(StoreKey.asked, asked);
      await store.write(StoreKey.savedSearches, saved);
      await store.write(StoreKey.ao3Name, 'reader_on_ao3');
      await store.write(StoreKey.readerLook, look);
      await store.write(StoreKey.readerView, 'site');
      return s;
    }

    Future<void> expectDeviceKept() async {
      expect(await store.read(StoreKey.readerLook), look);
      expect(await store.read(StoreKey.readerView), 'site');
      expect(await store.read(StoreKey.ao3Name), 'reader_on_ao3');
    }

    Future<void> expectReaderGone() async {
      for (final key in [
        StoreKey.token,
        StoreKey.hoardView,
        StoreKey.asked,
        StoreKey.savedSearches,
      ]) {
        expect(await store.read(key), isNull, reason: key.name);
      }
    }

    test('signing out forgets the reader, and keeps how the reader view’s '
        'text is set and the name typed for Import', () async {
      final s = await signedIn();

      await s.signOut();

      await expectReaderGone();
      await expectDeviceKept();
      expect(await store.read(StoreKey.server), 'https://hoard.example');
      expect(await store.read(StoreKey.signIns), isNull);
    });

    test('so does a sign-in ended elsewhere, and an account deleted', () async {
      final ended = await signedIn();
      await ended.signedOutElsewhere();
      await expectReaderGone();
      await expectDeviceKept();

      store = MemoryStore();
      hoard = FakeHoard();
      final deleted = await signedIn();
      await deleted.accountGone();
      await expectReaderGone();
      await expectDeviceKept();
    });

    group('what was read with no connection and is not yet told the '
        'server', () {
      // As the phone keeps it: whose it is, what they read, and what the
      // hoard said of the fic they had downloaded.
      const read =
          '"reached":[{"site":"ao3","id":"7","chapter":4,"reread":false,'
          '"at":"2026-06-01T10:00:00.000Z"}],"places":[]';
      const held = '{"reader":"reader",$read,"known":[{"of":"the fic"}]}';
      const untold = '{"reader":"reader",$read}';

      test('stays on the device when the server ends the sign-in: the '
          'reader did not choose to leave, and tells it when they are '
          'back. What else is theirs goes', () async {
        final s = await signedIn();
        await store.write(StoreKey.outbox, held);
        final told = <bool>[];
        s.alsoForget(({required byServer}) async => told.add(byServer));

        await s.signedOutElsewhere();

        expect(s.notice, SessionNotice.wasSignedOut);
        expect(await store.read(StoreKey.outbox), untold);
        expect(told, [true]);
        await expectReaderGone();
        await expectDeviceKept();
      });

      test('the same when it is found out as the app starts', () async {
        final token = hoard.join('reader');
        await store.write(StoreKey.server, 'https://hoard.example');
        await store.write(StoreKey.token, token);
        await store.write(StoreKey.outbox, held);
        hoard.endSignIns();

        await session().start();

        expect(await store.read(StoreKey.token), isNull);
        expect(await store.read(StoreKey.outbox), untold);
      });

      test('goes with a reader who signs out, with or without the server, '
          'or deletes their account', () async {
        for (final leave in <Future<void> Function(Session)>[
          (s) => s.signOut(),
          (s) => s.signOutHere(),
          (s) => s.accountGone(),
        ]) {
          store = MemoryStore();
          hoard = FakeHoard();
          final s = await signedIn();
          await store.write(StoreKey.outbox, held);
          final told = <bool>[];
          s.alsoForget(({required byServer}) async => told.add(byServer));

          await leave(s);

          expect(await store.read(StoreKey.outbox), isNull);
          expect(told, [false]);
        }
      });

      test('with nothing untold, nothing stays when the server ends the '
          'sign-in', () async {
        final s = await signedIn();
        await store.write(
          StoreKey.outbox,
          '{"reader":"reader","reached":[],"places":[],'
          '"known":[{"of":"the fic"}]}',
        );

        await s.signedOutElsewhere();

        expect(await store.read(StoreKey.outbox), isNull);
      });

      test('stays with its server when the device is disconnected from '
          'it afterwards, and is back when that server is chosen '
          'again', () async {
        final s = await signedIn();
        await store.write(StoreKey.outbox, held);
        await s.signedOutElsewhere();
        var reread = 0;
        s.alsoReread(() => reread++);

        await s.forgetServer();
        expect(await store.read(StoreKey.outbox), isNull);
        await s.chooseServer('other.example');
        expect(await store.read(StoreKey.outbox), isNull);
        await s.forgetServer();

        await s.chooseServer('hoard.example');

        expect(s.stage, SessionStage.signedOut);
        expect(await store.read(StoreKey.outbox), untold);
        expect(await store.read(StoreKey.signIns), isNull);
        expect(reread, 2, reason: 'said each time a server was chosen');
      });
    });

    test('disconnecting from a server keeps the sign-in with it: the same '
        'server, chosen again, is signed in as it was', () async {
      final s = await signedIn();
      final token = await store.read(StoreKey.token);

      await s.forgetServer();

      expect(s.stage, SessionStage.needsServer);
      expect(s.holdsSignIn, isFalse);
      expect(await store.read(StoreKey.server), isNull);
      await expectReaderGone();
      await expectDeviceKept();
      // Nothing changed on the server: the sign-in is still good there.
      expect((await hoard.client(token: token).account()).username, 'reader');

      await s.chooseServer('https://hoard.example');

      expect(s.stage, SessionStage.signedIn);
      expect(s.account?.username, 'reader');
      expect(await store.read(StoreKey.token), token);
      expect(await store.read(StoreKey.hoardView), view);
      expect(await store.read(StoreKey.asked), asked);
      expect(await store.read(StoreKey.savedSearches), saved);
      expect(await store.read(StoreKey.ao3Name), 'reader_on_ao3');
      // Taken back, it is not kept a second time.
      expect(await store.read(StoreKey.signIns), isNull);
      await expectDeviceKept();
    });

    test('another server is not signed in with it, and the first still is '
        'afterwards', () async {
      final s = await signedIn();
      final token = await store.read(StoreKey.token);
      await s.forgetServer();

      await s.chooseServer('other.example');

      expect(s.stage, SessionStage.signedOut);
      await expectReaderGone();

      await s.forgetServer();
      await s.chooseServer('hoard.example');

      expect(s.stage, SessionStage.signedIn);
      expect(await store.read(StoreKey.token), token);
    });

    test('a sign-in kept for a server that has ended it meanwhile is '
        'forgotten, and said', () async {
      final s = await signedIn();
      await s.forgetServer();
      hoard.endSignIns();

      await s.chooseServer('hoard.example');

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.wasSignedOut);
      await expectReaderGone();
      expect(await store.read(StoreKey.signIns), isNull);
    });

    test('someone signed out when the device is disconnected leaves '
        'nothing with the server', () async {
      final s = await signedIn();
      await s.signOut();

      await s.forgetServer();

      expect(await store.read(StoreKey.signIns), isNull);
    });

    test('what is kept for servers that this app did not write is as if '
        'nothing were kept', () async {
      final s = session();
      await s.start();
      for (final damaged in [
        'not json',
        '[1]',
        '{"https://hoard.example":7}',
      ]) {
        await store.write(StoreKey.signIns, damaged);

        await s.chooseServer('hoard.example');

        expect(s.stage, SessionStage.signedOut, reason: damaged);
        await s.forgetServer();
      }
    });
  });

  group('a server that has moved from http to https', () {
    test('is remembered where it lives now, and the sign-in stays with '
        'it', () async {
      final token = hoard.join('reader');
      await store.write(StoreKey.server, 'http://hoard.example');
      await store.write(StoreKey.token, token);
      hoard.movedTo = Uri.parse('https://hoard.example');

      final s = session();
      await s.start();

      expect(s.stage, SessionStage.signedIn);
      expect(await store.read(StoreKey.server), 'https://hoard.example');
      expect(await store.read(StoreKey.token), token);
      expect(s.api?.server, Uri.parse('https://hoard.example'));
    });

    test('is taken at its new address when first chosen', () async {
      hoard.movedTo = Uri.parse('https://hoard.example');
      final s = session();
      await s.start();

      await s.chooseServer('http://hoard.example');

      expect(await store.read(StoreKey.server), 'https://hoard.example');
    });

    test('in a browser nothing is written: the server is the page’s', () async {
      hoard.movedTo = Uri.parse('https://hoard.example');
      final s = session(home: Uri.parse('http://hoard.example'));

      await s.start();

      expect(await store.read(StoreKey.server), isNull);
    });
  });

  test('why the server could not be asked is known while it cannot be, '
      'and not after', () async {
    await store.write(StoreKey.server, 'https://hoard.example');
    await store.write(StoreKey.token, hoard.join('reader'));
    hoard.unreachable = true;
    final s = session();

    await s.start();

    expect(s.stage, SessionStage.unreachable);
    expect(s.unreachableWhy, isA<Unreachable>());

    hoard.unreachable = false;
    await s.retry();

    expect(s.stage, SessionStage.signedIn);
    expect(s.unreachableWhy, isNull);
  });

  test('with nobody signed in, a server that does not answer is no reason '
      'not to show the way in; signing in then asks it again', () async {
    await store.write(StoreKey.server, 'https://hoard.example');
    hoard
      ..join('reader')
      ..unreachable = true;
    final s = session();

    await s.start();

    expect(s.stage, SessionStage.signedOut);
    await expectLater(
      s.signIn(username: 'reader', password: _password),
      throwsA(isA<Unreachable>()),
    );
    expect(s.stage, SessionStage.signedOut);

    hoard.unreachable = false;
    await s.signIn(username: 'reader', password: _password);

    expect(s.stage, SessionStage.signedIn);
    expect(s.health, isNotNull);
  });

  test('a refusal for want of a sign-in says nothing to someone who was '
      'not signed in', () async {
    await store.write(StoreKey.server, 'https://hoard.example');
    final s = session();
    await s.start();
    var told = 0;
    s.addListener(() => told++);

    await s.signedOutElsewhere();

    expect(s.notice, isNull);
    expect(told, 0);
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

    test('asked with a sign-in that was ended, and answered only after the '
        'reader has signed in again: the reader stays signed in', () async {
      hoard.endSignIns();
      // (Two things asked as the app comes back, as it does: the first
      // refusal signs the reader out; the second is slow to come.)
      final slow = hoard.holding = Completer<void>();
      final late = s.refreshAccount();
      // (Asked, and on its way: what is asked from here on is not held.)
      await Future<void>.delayed(Duration.zero);
      hoard.holding = null;
      await s.signedOutElsewhere();
      expect(s.stage, SessionStage.signedOut);
      await s.signIn(username: 'reader', password: _password);
      final held = await store.read(StoreKey.token);

      slow.complete();
      await late;

      expect(s.stage, SessionStage.signedIn);
      expect(s.account!.username, 'reader');
      expect(await store.read(StoreKey.token), held);
      expect(held, isNotNull);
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
      await s.told;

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
      await s.told;

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.signedOutUntold);
      expect(await store.read(StoreKey.token), isNull);
    });

    test('a server that never answers is not waited for', () async {
      final s = await signedIn();
      hoard.holding = Completer<void>();

      await s.signOut(patience: const Duration(milliseconds: 20));
      await s.told;

      expect(s.stage, SessionStage.signedOut);
      expect(s.notice, SessionNotice.signedOutUntold);
      expect(await store.read(StoreKey.token), isNull);
    });

    test('signing out is at once: the device forgets the sign-in without '
        'waiting for the server, which is told behind it', () async {
      final s = await signedIn();
      final token = await store.read(StoreKey.token);
      final answer = hoard.holding = Completer<void>();

      await s.signOut();

      expect(s.stage, SessionStage.signedOut);
      expect(s.busy, isFalse);
      expect(s.notice, SessionNotice.signedOut);
      expect(await store.read(StoreKey.token), isNull);

      hoard.holding = null;
      answer.complete();
      await s.told;

      expect(s.notice, SessionNotice.signedOut);
      await expectLater(
        hoard.client(token: token).account(),
        throwsA(isA<ApiError>()),
      );
    });

    test('a server that could not be told is not said to someone who has '
        'signed in again meanwhile', () async {
      final s = await signedIn();
      final answer = hoard.holding = Completer<void>();
      await s.signOut(patience: const Duration(milliseconds: 20));
      hoard.holding = null;
      await s.signIn(username: 'reader', password: _password);
      expect(s.stage, SessionStage.signedIn);

      await s.told;
      answer.complete();

      expect(s.notice, isNull);
      expect(s.stage, SessionStage.signedIn);
    });

    test('nothing is said after the app has stopped', () async {
      final s = await signedIn();
      hoard.holding = Completer<void>();
      await s.signOut(patience: const Duration(milliseconds: 20));
      var heard = 0;
      s
        ..addListener(() => heard++)
        ..dispose();

      await s.told;
      expect(heard, 0);
      // (The server not answering in time is not told to an app that has
      // stopped.)
      expect(s.notice, SessionNotice.signedOut);
    });

    test('a sign-in that had ended already is simply signed out', () async {
      final s = await signedIn();
      hoard.endSignIns();

      await s.signOut();
      await s.told;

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
