// One set of questions, put to the real server (`apps/server`, started for
// each test and asked over HTTP) and to the stand-in the screen tests use.
// The same answers are expected of both: that is what lets a screen tested
// against the stand-in be trusted against the real thing.
//
// Run with:  flutter test test/contract

import 'package:fic_hoard/core/api/api_client.dart';
import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/hoard_api.dart';
import 'package:fic_hoard/core/api/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_hoard.dart';
import '../helpers/hoard_server.dart';

const _password = 'correct horse battery';
const _fic = WorkId(site: 'ao3', siteWorkId: '1234567');

void main() {
  group('the real server', () {
    late HoardServer server;

    setUp(() async => server = await HoardServer.start());
    tearDown(() => server.stop());

    _contract(() => ApiClient(server: server.address));

    test('an address with nothing behind it is unreachable', () async {
      final nowhere = ApiClient(server: Uri.parse('http://127.0.0.1:1'));
      addTearDown(nowhere.close);

      await expectLater(nowhere.health(), throwsA(isA<Unreachable>()));
    });
  });

  group('the stand-in for it', () {
    late FakeHoard server;

    setUp(() => server = FakeHoard());

    _contract(() => server.client());

    test('a server that cannot be reached says nothing', () async {
      final api = server.client();
      server.unreachable = true;

      await expectLater(api.health(), throwsA(isA<Unreachable>()));
    });
  });
}

/// What any Fic Hoard server answers, asked through [connect].
void _contract(HoardApi Function() connect) {
  late HoardApi api;

  setUp(() => api = connect());
  tearDown(() => api.close());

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
    expect((await api.entry(_fic)).status, Shelf.waiting);

    await api.unhoard(_fic);
    expect(await api.library(), isEmpty);
    await expectLater(
      api.entry(_fic),
      throwsA(isA<ApiError>().having((e) => e.status, 'status', 404)),
    );
  });

  test('a taken name and a short password are refused', () async {
    await join('reader');

    await expectLater(
      api.createAccount(username: 'reader', password: _password),
      throwsA(
        isA<ApiError>()
            .having((e) => e.status, 'status', 409)
            .having((e) => e.code, 'code', 'username_taken'),
      ),
    );
    await expectLater(
      api.createAccount(username: 'another', password: 'short'),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'invalid')),
    );
  });

  test('an address that is not a fic is refused', () async {
    await join('reader');

    await expectLater(
      api.hoard(const WorkRef.url('https://example.org/a-page')),
      throwsA(isA<ApiError>().having((e) => e.code, 'code', 'invalid')),
    );
  });

  test('a fic nobody has opened is known only by where it is', () async {
    await join('reader');

    final phone = await api.hoard(
      const WorkRef.url('https://m.fanfiction.net/s/555/3/A-Title'),
    );

    expect(phone.work.site, 'ffn');
    expect(phone.work.siteWorkId, '555');
    expect(phone.work.title, isEmpty);
    expect(phone.work.url, 'https://www.fanfiction.net/s/555/1/');
    expect(phone.work.readUrl, phone.work.url);
    expect(phone.work.chaptersPosted, isNull);
    expect(phone.unreadChapters, 0);
  });
}
