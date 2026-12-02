// The API client against a real server: every call here goes over HTTP to
// the server in `apps/server`, started for the test.
//
// Run with:  flutter test test/contract

import 'package:fic_hoard/core/api/api_client.dart';
import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/hoard_server.dart';

const _password = 'correct horse battery';
const _fic = WorkRef.id(site: 'ao3', siteWorkId: '1234567');

void main() {
  late HoardServer server;
  late ApiClient api;

  setUp(() async {
    server = await HoardServer.start();
    api = ApiClient(server: server.address);
  });

  tearDown(() async {
    api.close();
    await server.stop();
  });

  Future<void> join(String username) async {
    final signedIn = await api.createAccount(
      username: username,
      password: _password,
    );
    api.token = signedIn.token;
  }

  test('a Fic Hoard server says that it is one', () async {
    final health = await api.health();

    expect(health.ok, isTrue);
    expect(health.signup, Signup.open);
  });

  test('an address with nothing behind it is unreachable', () async {
    final nowhere = ApiClient(server: Uri.parse('http://127.0.0.1:1'));
    addTearDown(nowhere.close);

    await expectLater(nowhere.health(), throwsA(isA<Unreachable>()));
  });

  test('an account is made, signed in to, and described', () async {
    final made = await api.createAccount(
      username: 'reader',
      password: _password,
    );
    expect(made.username, 'reader');

    final signedIn = await api.signIn(
      username: 'reader',
      password: _password,
      device: 'contract test',
    );
    api.token = signedIn.token;
    final account = await api.account();

    expect(account.username, 'reader');
    expect(account.admin, isFalse);
  });

  test('a wrong password is refused, and says so', () async {
    await join('reader');

    await expectLater(
      api.signIn(username: 'reader', password: 'not the password'),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 401)
            .having((e) => e.code, 'code', 'bad_credentials')
            .having((e) => e.signedOut, 'signedOut', isFalse),
      ),
    );
  });

  test('without a sign-in the hoard is closed', () async {
    await expectLater(
      api.library(),
      throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', isTrue)),
    );
  });

  test('signing out ends the sign-in', () async {
    await join('reader');
    await api.signOut();

    await expectLater(
      api.account(),
      throwsA(isA<ApiError>().having((e) => e.signedOut, 'signedOut', isTrue)),
    );
  });

  test('a fic is hoarded by its address, found, moved and unhoarded', () async {
    await join('reader');
    expect(await api.library(), isEmpty);

    final added = await api.hoard(
      const WorkRef.url(
        'https://archiveofourown.org/works/1234567/chapters/333',
      ),
    );
    expect(added.work.site, 'ao3');
    expect(added.work.siteWorkId, '1234567');
    expect(added.status, Shelf.toRead);
    expect(added.lastChapter, 0);
    expect(added.place, isNull);

    final moved = await api.hoard(_fic, shelf: Shelf.waiting);
    expect(moved.status, Shelf.waiting);
    expect(await api.library(shelf: Shelf.waiting), hasLength(1));
    expect(await api.library(shelf: Shelf.toRead), isEmpty);
    expect((await api.entry(_fic as WorkId)).status, Shelf.waiting);

    await api.unhoard(_fic as WorkId);
    expect(await api.library(), isEmpty);
    await expectLater(
      api.entry(_fic as WorkId),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
    );
  });
}
