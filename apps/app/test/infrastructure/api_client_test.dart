import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/api_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  ApiClient clientAnswering(
    http.Response Function(http.Request request) answer, {
    String server = 'https://hoard.example',
    String? token,
  }) => ApiClient(
    server: Uri.parse(server),
    token: token,
    client: MockClient((request) async => answer(request)),
  );

  test('requests go under /v1 of the address given, slash or not', () async {
    final asked = <Uri>[];
    http.Response answer(http.Request request) {
      asked.add(request.url);
      return http.Response('{"ok":true,"signup":"invite"}', 200);
    }

    await clientAnswering(answer).health();
    await clientAnswering(answer, server: 'https://hoard.example/').health();
    await clientAnswering(answer, server: 'https://example.org/fics/').health();

    expect(asked.map((u) => '$u'), [
      'https://hoard.example/v1/health',
      'https://hoard.example/v1/health',
      'https://example.org/fics/v1/health',
    ]);
  });

  test('the reading log is given the names it has always had for where '
      'a chapter was read', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final names = {
      for (final device in [TargetPlatform.android, TargetPlatform.iOS])
        device: (() {
          debugDefaultTargetPlatformOverride = device;
          return readingInHere();
        })(),
    };
    debugDefaultTargetPlatformOverride = null;

    expect(names, {
      TargetPlatform.android: 'android',
      TargetPlatform.iOS: 'ios',
    });
  }, testOn: 'vm');

  test('in a browser the reading log is given "web"', () {
    expect(readingInHere(), 'web');
  }, testOn: 'browser');

  for (final readingIn in ['android', 'web']) {
    test(
      'a chapter marked read says what it was read in ($readingIn)',
      () async {
        Object? sent;
        final api = ApiClient(
          server: Uri.parse('https://hoard.example'),
          readingIn: readingIn,
          client: MockClient((request) async {
            sent = jsonDecode(request.body);
            return http.Response('{"error":"not_found"}', 404);
          }),
        );

        await expectLater(
          api.progress(const WorkId(site: 'ao3', siteWorkId: '7'), chapter: 3),
          throwsA(isA<ApiFailure>()),
        );

        expect(sent, {
          'work': {'site': 'ao3', 'siteWorkId': '7'},
          'chapter': 3,
          'reread': false,
          'client': readingIn,
        });
      },
    );
  }

  test('an app that is not told otherwise reads in the app', () {
    expect(
      ApiClient(server: Uri.parse('https://hoard.example')).readingIn,
      'app',
    );
  });

  test('the address given can be read back', () {
    final api = clientAnswering(
      (_) => http.Response('', 204),
      server: 'https://example.org/fics/',
    );

    expect('${api.server}', 'https://example.org/fics');
  });

  test('the token is sent where a sign-in is needed, and only there', () async {
    final sent = <String, String?>{};
    final api = clientAnswering((request) {
      sent[request.url.path] = request.headers['authorization'];
      return http.Response(
        request.url.path.endsWith('/health')
            ? '{"ok":true,"signup":"open"}'
            : '{"username":"reader","admin":false}',
        200,
      );
    }, token: 'secret');

    await api.health();
    await api.account();

    expect(sent, {'/v1/health': null, '/v1/account': 'Bearer secret'});
  });

  test("the server's refusal is passed on in its own words", () async {
    final api = clientAnswering(
      (_) => http.Response(
        jsonEncode({
          'error': {'code': 'unauthorized', 'message': 'Sign in again.'},
        }),
        401,
      ),
    );

    await expectLater(
      api.account(),
      throwsA(
        isA<ApiError>()
            .having((e) => e.code, 'code', 'unauthorized')
            .having((e) => e.message, 'message', 'Sign in again.')
            .having((e) => e.signedOut, 'signedOut', isTrue),
      ),
    );
  });

  test(
    'a refusal that comes when another sign-in is held is of the one it '
    'was asked with: it does not say the one held now is no longer good',
    () async {
      final refused = Completer<void>();
      final api = ApiClient(
        server: Uri.parse('https://hoard.example'),
        token: 'ended elsewhere',
        client: MockClient((request) async {
          await refused.future;
          return http.Response(
            jsonEncode({
              'error': {'code': 'unauthorized', 'message': 'Sign in again.'},
            }),
            401,
          );
        }),
      );

      final asked = api.account();
      // (The reader has signed in again before it is heard from.)
      api.token = 'new';
      refused.complete();

      await expectLater(
        asked,
        throwsA(
          isA<ApiError>()
              .having((e) => e.overtaken, 'overtaken', isTrue)
              .having((e) => e.signedOut, 'signedOut', isFalse),
        ),
      );
    },
  );

  test('a page that is not a Fic Hoard answer counts as unreachable', () async {
    final html = clientAnswering(
      (_) => http.Response('<html>Welcome to nginx</html>', 200),
    );
    final gateway = clientAnswering((_) => http.Response('Bad Gateway', 502));
    final list = clientAnswering((_) => http.Response('[1,2]', 200));

    await expectLater(html.health(), throwsA(isA<Unreachable>()));
    await expectLater(gateway.health(), throwsA(isA<Unreachable>()));
    await expectLater(list.health(), throwsA(isA<Unreachable>()));
  });

  test('an answer that does not come is not waited for for ever: the '
      'server did not answer', () async {
    final never = Completer<http.Response>();
    final api = ApiClient(
      server: Uri.parse('https://hoard.example'),
      patience: const Duration(milliseconds: 20),
      client: MockClient((_) => never.future),
    );

    await expectLater(
      api.health(),
      throwsA(isA<Unreachable>().having((e) => e.status, 'status', isNull)),
    );
    await expectLater(api.account(), throwsA(isA<Unreachable>()));
  });

  test('an app that is not told otherwise waits twenty seconds', () {
    expect(
      ApiClient(server: Uri.parse('https://hoard.example')).patience,
      const Duration(seconds: 20),
    );
  });

  test('something that answers as JSON and is not a Fic Hoard server, or '
      'says it is not well, is not taken for one', () async {
    for (final body in [
      '{}',
      '{"ok":true}',
      '{"ok":"yes","signup":"open"}',
      '{"ok":true,"signup":null}',
      '{"ok":false,"signup":"open"}',
      '{"status":"UP"}',
    ]) {
      await expectLater(
        clientAnswering((_) => http.Response(body, 200)).health(),
        throwsA(isA<Unreachable>()),
        reason: body,
      );
    }
  });

  test('an answer of another shape than the one asked for is no answer '
      'to use, whatever was asked', () async {
    final api = clientAnswering((_) => http.Response('{"ok":true}', 200));

    for (final ask in <Future<Object?> Function()>[
      () => api.signIn(username: 'reader', password: 'p'),
      api.account,
      api.invites,
      api.signOutElsewhere,
      api.library,
      () => api.entry(const WorkId(site: 'ao3', siteWorkId: '7')),
      api.suggestions,
      api.fandoms,
      api.exclusions,
    ]) {
      await expectLater(ask(), throwsA(isA<Unreachable>()));
    }
  });

  test('a value that a newer server has and this app does not know does '
      'not stop it: a shelf is read as To read, a way in as closed; a '
      'value it cannot do without is no answer to use', () async {
    final entry = {
      'work': {
        'site': 'ao3',
        'siteWorkId': '7',
        'url': 'https://archiveofourown.org/works/7',
        'readUrl': 'https://archiveofourown.org/works/7',
        'title': 'A',
        'complete': false,
        'meta': <String, Object?>{},
      },
      'status': 'paused',
      'lastChapter': 0,
      'unreadChapters': 0,
      'newChapters': 0,
      'newlyComplete': false,
      'addedAt': '2026-01-01T00:00:00Z',
    };
    final hoard = await clientAnswering(
      (_) => http.Response(
        jsonEncode({
          'entries': [
            entry,
            {...entry, 'status': 'finished'},
          ],
        }),
        200,
      ),
    ).library();
    expect(hoard.map((e) => e.status), [Shelf.toRead, Shelf.finished]);

    final health = await clientAnswering(
      (_) => http.Response('{"ok":true,"signup":"waitlist"}', 200),
    ).health();
    expect(health.signup, Signup.closed);

    // With no shelf at all, it is not a hoard of this server's.
    await expectLater(
      clientAnswering(
        (_) => http.Response(
          jsonEncode({
            'entries': [
              {...entry}..remove('status'),
            ],
          }),
          200,
        ),
      ).library(),
      throwsA(isA<Unreachable>()),
    );
  });

  group('a server asked at http that answers from https', () {
    ApiClient moving(
      List<String> asked, {
      String to = 'https://hoard.example',
    }) => ApiClient(
      server: Uri.parse('http://hoard.example'),
      client: _Client((request) {
        asked.add('${request.method} ${request.url}');
        final from = request.url.path.endsWith('/health')
            ? Uri.parse('$to/v1/health')
            : request.url;
        return _Answer(
          request.url.path.endsWith('/health')
              ? '{"ok":true,"signup":"open"}'
              : '{"username":"reader","token":"fh_t"}',
          from,
        );
      }),
    );

    test('is asked there from then on: a sign-in is not sent to the old '
        'address, which would not pass it on', () async {
      final asked = <String>[];
      final api = moving(asked);
      expect(api.server, Uri.parse('http://hoard.example'));

      await api.health();

      expect(api.server, Uri.parse('https://hoard.example'));
      await api.signIn(username: 'reader', password: 'p');
      expect(asked, [
        'GET http://hoard.example/v1/health',
        'POST https://hoard.example/v1/sessions',
      ]);
    });

    test('keeps the port it answers at', () async {
      final api = moving([], to: 'https://hoard.example:8443');

      await api.health();

      expect(api.server, Uri.parse('https://hoard.example:8443'));
    });

    test('is not followed to another host, or from https to http', () async {
      final elsewhere = moving([], to: 'https://other.example');
      await elsewhere.health();
      expect(elsewhere.server, Uri.parse('http://hoard.example'));

      final down = ApiClient(
        server: Uri.parse('https://hoard.example'),
        client: _Client(
          (request) => _Answer(
            '{"ok":true,"signup":"open"}',
            Uri.parse('http://hoard.example/v1/health'),
          ),
        ),
      );
      await down.health();
      expect(down.server, Uri.parse('https://hoard.example'));
    });
  });

  test('a connection that fails counts as unreachable', () async {
    final api = ApiClient(
      server: Uri.parse('https://hoard.example'),
      client: MockClient(
        (_) async => throw http.ClientException('no route to host'),
      ),
    );

    await expectLater(api.health(), throwsA(isA<Unreachable>()));
  });

  test("an error that is not the server's own (a proxy in front of it) is "
      'told apart from no answer at all', () async {
    final proxy = clientAnswering(
      (_) => http.Response('<html>502 Bad Gateway</html>', 502),
    );
    final bare = clientAnswering((_) => http.Response('', 503));
    final gone = ApiClient(
      server: Uri.parse('https://hoard.example'),
      client: MockClient((_) async => throw http.ClientException('no route')),
    );

    await expectLater(
      proxy.health(),
      throwsA(isA<Unreachable>().having((e) => e.status, 'status', 502)),
    );
    await expectLater(
      bare.health(),
      throwsA(isA<Unreachable>().having((e) => e.status, 'status', 503)),
    );
    await expectLater(
      gone.health(),
      throwsA(isA<Unreachable>().having((e) => e.status, 'status', isNull)),
    );
  });
}

/// A connection that says where each answer came from, as a phone's and
/// a browser's do.
class _Client extends http.BaseClient {
  new(this._answer);

  final _Answer Function(http.BaseRequest request) _answer;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      _answer(request);
}

class _Answer extends http.StreamedResponse
    implements http.BaseResponseWithUrl {
  new(String body, this.url) : super(Stream.value(utf8.encode(body)), 200);

  @override
  final Uri url;
}
