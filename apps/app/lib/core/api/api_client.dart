import 'dart:convert';

import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/models.dart';
import 'package:http/http.dart' as http;

/// The Fic Hoard server's HTTP API (`docs/API.md`), and nothing else.
///
/// Every method is a `Future` that completes when the server has answered:
/// whoever calls it (a screen, a test) waits on that, never on a clock.
class ApiClient {
  new({required Uri server, http.Client? client, this.token})
    : _base = _baseOf(server),
      _http = client ?? http.Client();

  /// The sign-in (or device) token sent with every request that needs one.
  String? token;

  final Uri _base;
  final http.Client _http;

  /// The address of the server, as the reader gave it.
  Uri get server => _base.replace(path: _trim(_base.path, '/v1'));

  static String _trim(String path, String suffix) => path.endsWith(suffix)
      ? path.substring(0, path.length - suffix.length)
      : path;

  static Uri _baseOf(Uri server) {
    final path = server.path.endsWith('/')
        ? server.path.substring(0, server.path.length - 1)
        : server.path;
    return Uri(
      scheme: server.scheme,
      host: server.host,
      port: server.hasPort ? server.port : null,
      path: '$path/v1',
    );
  }

  /// Is a Fic Hoard server at this address, and how does it let people in?
  Future<Health> health() async =>
      Health.fromJson(await _object('GET', '/health', auth: false));

  Future<SignedIn> signIn({
    required String username,
    required String password,
    String? device,
  }) async => SignedIn.fromJson(
    await _object(
      'POST',
      '/sessions',
      auth: false,
      body: {'username': username, 'password': password, 'device': ?device},
    ),
  );

  Future<SignedIn> createAccount({
    required String username,
    required String password,
    String? invite,
  }) async => SignedIn.fromJson(
    await _object(
      'POST',
      '/accounts',
      auth: false,
      body: {'username': username, 'password': password, 'invite': ?invite},
    ),
  );

  /// Ends the sign-in this client holds.
  Future<void> signOut() => _send('DELETE', '/sessions/current');

  Future<Account> account() async =>
      Account.fromJson(await _object('GET', '/account'));

  /// The reader's hoard, or one shelf of it.
  Future<List<Entry>> library({Shelf? shelf}) async {
    final answer = await _object(
      'GET',
      '/library',
      query: {'status': ?_shelfName(shelf)},
    );
    return [
      for (final e in answer['entries'] as List<dynamic>)
        Entry.fromJson(e as Map<String, dynamic>),
    ];
  }

  /// Adds a fic to the hoard, or moves it to another shelf.
  Future<Entry> hoard(WorkRef work, {Shelf? shelf}) async => Entry.fromJson(
    await _object(
      'PUT',
      '/library',
      body: {'work': work.toJson(), 'status': ?_shelfName(shelf)},
    ),
  );

  Future<Entry> entry(WorkId work) async =>
      Entry.fromJson(await _object('GET', _entryPath(work)));

  /// Removes the fic from the hoard, with its reading log.
  Future<void> unhoard(WorkId work) => _send('DELETE', _entryPath(work));

  /// Lets go of the connection underneath. The client is not used after.
  void close() => _http.close();

  static String _entryPath(WorkId work) =>
      '/library/${work.site}/${Uri.encodeComponent(work.siteWorkId)}';

  static String? _shelfName(Shelf? shelf) => switch (shelf) {
    null => null,
    Shelf.toRead => 'to_read',
    _ => shelf.name,
  };

  Future<Map<String, dynamic>> _object(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    final answer = await _send(
      method,
      path,
      query: query,
      body: body,
      auth: auth,
    );
    if (answer is Map<String, dynamic>) return answer;
    throw Unreachable('not an answer from a Fic Hoard server: $answer');
  }

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    final uri = _base.replace(
      path: '${_base.path}$path',
      queryParameters: (query?.isEmpty ?? true) ? null : query,
    );
    final request = http.Request(method, uri);
    final token = this.token;
    if (auth && token != null) {
      request.headers['authorization'] = 'Bearer $token';
    }
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request));
    } on Exception catch (e) {
      throw Unreachable(e);
    }
    Object? answer;
    if (response.bodyBytes.isNotEmpty) {
      try {
        answer = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException catch (e) {
        // A page that is not JSON: something else lives at this address.
        throw Unreachable(e);
      }
    }
    if (response.statusCode >= 400) {
      final error = answer is Map<String, dynamic> ? answer['error'] : null;
      if (error is Map<String, dynamic>) {
        throw ApiError(
          status: response.statusCode,
          code: '${error['code']}',
          message: '${error['message']}',
        );
      }
      throw Unreachable('HTTP ${response.statusCode} from $uri');
    }
    return answer;
  }
}
