import 'dart:convert';

import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:fic_hoard/infrastructure/api_client.dart';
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

  for (final readingIn in ['app', 'web']) {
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
