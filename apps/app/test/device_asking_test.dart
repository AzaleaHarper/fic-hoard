// What the tests of the app on a device ask the server with, from outside
// the app (integration_test/asked.dart), tried here against the real
// server: those tests run only on a device, and what they ask with has to
// be right before one is started for it.
//
// Run with:  flutter test test/device_asking_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../integration_test/asked.dart';
import 'helpers/hoard_server.dart';

const _password = 'correct horse battery';
const _fic = WorkId(site: 'ao3', siteWorkId: '1234567');

void main() {
  late HoardServer server;
  late ApiClient reader;
  late Outside outside;

  setUp(() async {
    server = await HoardServer.start();
    reader = ApiClient(server: server.address);
    reader.token = (await reader.createAccount(
      username: 'reader',
      password: _password,
    )).token;
    await reader.hoard(
      const WorkRef.url('https://archiveofourown.org/works/1234567'),
    );
    await reader.progress(_fic, chapter: 2);
    outside = Outside(
      server: '${server.address}',
      username: 'reader',
      password: _password,
    );
  });
  tearDown(() async {
    reader.close();
    await server.stop();
  });

  /// How many sign-ins of the reader's are open: the one the test itself
  /// made the account with, and any that asking from outside left open.
  Future<int> open() async => (await reader.access()).sessions.length;

  /// How often the server lets one name sign in from one place before it
  /// refuses: found out with another name, so that the reader's own count
  /// is untouched.
  Future<int> letIn() async {
    final other = ApiClient(server: server.address);
    addTearDown(other.close);
    await other.createAccount(username: 'someone', password: _password);
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    for (var times = 0; times < 200; times++) {
      final request = await client.postUrl(
        Uri.parse('${server.address}/v1/sessions'),
      );
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'username': 'someone', 'password': _password}));
      final answer = await request.close();
      await answer.drain<void>();
      if (answer.statusCode == 429) return times;
      expect(answer.statusCode, 201);
    }
    fail(
      'The server let one name sign in 200 times: it no longer counts '
      'sign-ins, and what asks from outside need not mind how often it '
      'signs in.',
    );
  }

  test('what the server holds of a fic is asked as the reader, with a '
      'sign-in that is ended after', () async {
    final held = await outside.held('1234567');

    expect(held?['lastChapter'], 2);
    expect(held?['status'], 'reading');
    expect(await outside.held('7654321'), isNull);
    expect(await open(), 1);
  });

  test('waiting until the server holds a chapter is ONE sign-in, however '
      'often it has to ask: the server lets a name sign in only so often, '
      'and a wait is as long as it is', () async {
    final limit = await letIn();
    // The chapter is read only after the server has been asked more often
    // than it lets anyone sign in.
    var waits = 0;
    Future<void> wait() async {
      if (++waits == limit + 5) await reader.progress(_fic, chapter: 3);
    }

    await outside.holds('1234567', 3, wait: wait);

    expect(waits, limit + 5);
    expect(await open(), 1);
  });

  test('a wait that is never met says what the server holds instead, and '
      'its sign-in is ended', () async {
    await expectLater(
      outside.holds(
        '1234567',
        3,
        wait: () async {},
        atMost: const Duration(milliseconds: 300),
      ),
      throwsA(
        isA<TestFailure>().having(
          (failure) => failure.message,
          'what it says',
          'The server holds chapter 2 as the last read, not 3.',
        ),
      ),
    );
    expect(await open(), 1);
  });

  test('what the server refuses is said as the server said it', () async {
    const stranger = Outside(
      server: 'http://127.0.0.1:1',
      username: 'reader',
      password: _password,
    );
    final wrong = Outside(
      server: '${server.address}',
      username: 'reader',
      password: 'not the password',
    );

    await expectLater(
      stranger.held('1234567'),
      throwsA(isA<SocketException>()),
    );
    await expectLater(
      wrong.held('1234567'),
      throwsA(
        isA<TestFailure>().having(
          (failure) => failure.message,
          'what it says',
          allOf(contains('POST /sessions: 401'), contains('"error"')),
        ),
      ),
    );
  });
}
