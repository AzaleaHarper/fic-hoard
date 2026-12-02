// A phone that still has the Android app before this one shows this app
// as a page inside it. That app's reader keeps the reader's place, and
// for that has to know who is signed in.

import 'package:fic_hoard/application/account/old_shell.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/infrastructure/memory_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_hoard.dart';
import '../../helpers/fake_shell.dart';
import '../../helpers/pump_app.dart';

const _password = 'correct horse battery';

void main() {
  late FakeHoard hoard;

  setUp(() => hoard = FakeHoard());

  Session session(MemoryStore store) => Session(
    store: store,
    connect: (address) => hoard.client(server: address),
    home: Uri.parse(phoneServer),
  );

  test('it is told nobody is signed in, then who is as soon as somebody '
      'is, and nobody again when they sign out: each once', () async {
    hoard.join('reader');
    final shell = FakeShell();
    final s = session(MemoryStore());
    tellOldShell(s, shell);
    expect(shell.told, [null]);

    await s.start();
    expect(shell.told, [null]);

    await s.signIn(username: 'reader', password: _password);
    expect(shell.told, [null, s.api!.token]);
    expect(shell.told.last, startsWith('fh_'));

    await s.refreshAccount();
    expect(shell.told, hasLength(2));

    await s.signOut();
    expect(shell.told, [null, isNotNull, null]);
  });

  test('a sign-in kept from before is told once the server has said whose '
      'it is, not before', () async {
    final store = signedInPhone(hoard);
    final shell = FakeShell();
    final s = session(store);
    tellOldShell(s, shell);
    expect(shell.told, [null]);

    await s.start();

    expect(s.stage, SessionStage.signedIn);
    expect(shell.told, [null, s.api!.token]);
  });

  test('what is returned stops the telling', () async {
    hoard.join('reader');
    final shell = FakeShell();
    final s = session(MemoryStore());
    final stop = tellOldShell(s, shell);
    await s.start();
    stop();

    await s.signIn(username: 'reader', password: _password);

    expect(shell.told, [null]);
  });

  test('one that will not be told does not stop anybody signing in', () async {
    hoard.join('reader');
    final s = session(MemoryStore());
    tellOldShell(s, FakeShell(refuses: true));
    await s.start();

    await s.signIn(username: 'reader', password: _password);

    expect(s.stage, SessionStage.signedIn);
  });
}
