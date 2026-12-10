// What a test of the app on a device asks the server of its hoard, from
// outside the app, as the environment's reader.
//
// Tried against the real server in test/device_asking_test.dart: the tests
// on a device run only on one, and what they ask with has to be right
// before a device is started for it.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The reader, asking their server from outside the app.
class Outside {
  const new({
    required this.server,
    required this.username,
    required this.password,
  });

  /// Where the server is ("http://10.0.2.2:8787").
  final String server;
  final String username;
  final String password;

  /// Signs in, has [asking] ask what it will, and signs out again: ONE
  /// sign-in, however much is asked.
  ///
  /// The server lets a name sign in from one place only so often (ten times
  /// in a quarter of an hour) and refuses the next. What is asked again and
  /// again until it is so is asked inside one of these: a sign-in for each
  /// asking is as many sign-ins as the wait is long, and failed a run
  /// whenever the server took a few seconds longer.
  Future<T> _signedIn<T>(Future<T> Function(_Ask ask) asking) async {
    final client = HttpClient();
    try {
      Future<Object?> send(
        String method,
        String path, {
        Object? body,
        String? token,
      }) async {
        final request = await client.openUrl(
          method,
          Uri.parse('$server/v1$path'),
        );
        request.headers.contentType = ContentType.json;
        if (token != null) {
          request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        }
        if (body != null) request.write(jsonEncode(body));
        final answer = await request.close();
        final text = await utf8.decodeStream(answer);
        if (answer.statusCode >= 400) {
          fail('$method $path: ${answer.statusCode} $text');
        }
        return text.isEmpty ? null : jsonDecode(text);
      }

      final session =
          (await send(
                'POST',
                '/sessions',
                body: {'username': username, 'password': password},
              ))!
              as Map<String, dynamic>;
      final token = session['token'] as String;
      try {
        return await asking((method, path) => send(method, path, token: token));
      } finally {
        await send('DELETE', '/sessions/current', token: token);
      }
    } finally {
      client.close(force: true);
    }
  }

  /// What the server holds of the fic its site numbers [fic] in the
  /// reader's hoard. Null: it is not in the hoard.
  Future<Map<String, dynamic>?> held(String fic) =>
      _signedIn((ask) => _held(ask, fic));

  /// The shelf the server holds each of [fics] on, in their order (null:
  /// not in the hoard): asked with one sign-in for all of them.
  Future<List<String?>> shelves(List<String> fics) => _signedIn(
    (ask) async => [
      for (final fic in fics) (await _held(ask, fic))?['status'] as String?,
    ],
  );

  /// Waits until the server holds [chapter] as the last one read of [fic]:
  /// asked again after each [wait].
  Future<void> holds(
    String fic,
    int chapter, {
    required Future<void> Function() wait,
    Duration atMost = const Duration(seconds: 60),
  }) => _signedIn((ask) async {
    final end = DateTime.now().add(atMost);
    while (true) {
      final last = (await _held(ask, fic))?['lastChapter'];
      if (last == chapter) return;
      if (DateTime.now().isAfter(end)) {
        fail('The server holds chapter $last as the last read, not $chapter.');
      }
      await wait();
    }
  });
}

/// Asks the server one thing, as the reader signed in.
typedef _Ask = Future<Object?> Function(String method, String path);

Future<Map<String, dynamic>?> _held(_Ask ask, String fic) async {
  final library = (await ask('GET', '/library'))! as Map<String, dynamic>;
  return (library['entries'] as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .where(
        (entry) => (entry['work'] as Map<String, dynamic>)['siteWorkId'] == fic,
      )
      .singleOrNull;
}
