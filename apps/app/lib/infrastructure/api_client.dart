import 'dart:convert';

import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:http/http.dart' as http;

/// A Fic Hoard server, asked over HTTP.
class ApiClient implements HoardApi {
  new({
    required Uri server,
    http.Client? client,
    this.token,
    this.readingIn = 'app',
  }) : _base = _baseOf(server),
       _http = client ?? http.Client();

  @override
  String? token;

  /// What the reader reads in, kept with each chapter marked read: 'app',
  /// or 'web' for the app in a browser.
  final String readingIn;

  final Uri _base;
  final http.Client _http;

  @override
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

  @override
  Future<Health> health() async =>
      Health.fromJson(await _object('GET', '/health', auth: false));

  @override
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

  @override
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

  @override
  Future<void> signOut() => _send('DELETE', '/sessions/current');

  @override
  Future<Account> account() async =>
      Account.fromJson(await _object('GET', '/account'));

  @override
  Future<Access> access() async =>
      Access.fromJson(await _object('GET', '/tokens'));

  @override
  Future<NewToken> createToken(String name) async =>
      NewToken.fromJson(await _object('POST', '/tokens', body: {'name': name}));

  @override
  Future<void> removeToken(int id) => _send('DELETE', '/tokens/$id');

  @override
  Future<int> signOutElsewhere() async =>
      (await _object('DELETE', '/sessions/others'))['ended'] as int;

  @override
  Future<int> changePassword({
    required String current,
    required String password,
  }) async =>
      (await _object(
            'POST',
            '/account/password',
            body: {'current': current, 'password': password},
          ))['ended']
          as int;

  @override
  Future<List<Invite>> invites() async => [
    for (final invite
        in (await _object('GET', '/invites'))['invites'] as List<dynamic>)
      Invite.fromJson(invite as Map<String, dynamic>),
  ];

  @override
  Future<NewInvite> createInvite({String? note}) async => NewInvite.fromJson(
    await _object('POST', '/invites', body: {'note': ?note}),
  );

  @override
  Future<void> withdrawInvite(int id) => _send('DELETE', '/invites/$id');

  @override
  Future<Map<String, dynamic>> exportData() =>
      _object('GET', '/account/export');

  @override
  Future<void> deleteAccount(String password) =>
      _send('DELETE', '/account', body: {'password': password});

  @override
  Future<List<Person>> people() async => [
    for (final person
        in (await _object('GET', '/admin/people'))['people'] as List<dynamic>)
      Person.fromJson(person as Map<String, dynamic>),
  ];

  static String _person(String username) =>
      '/admin/people/${Uri.encodeComponent(username)}';

  @override
  Future<void> suspend(String username, {required bool suspended}) => _send(
    'POST',
    '${_person(username)}/suspend',
    body: {'suspended': suspended},
  );

  @override
  Future<int> signOutPerson(String username) async =>
      (await _object('POST', '${_person(username)}/sign-out'))['ended'] as int;

  @override
  Future<List<String>> deletePerson(
    String username, {
    bool invited = false,
  }) async => [
    for (final name
        in (await _object(
              'DELETE',
              _person(username),
              query: {if (invited) 'invited': '1'},
            ))['deleted']
            as List<dynamic>)
      name as String,
  ];

  @override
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

  @override
  Future<Entry> hoard(
    WorkRef work, {
    Shelf? shelf,
    Map<String, dynamic>? meta,
  }) async => Entry.fromJson(
    await _object(
      'PUT',
      '/library',
      body: {
        'work': work.toJson(),
        'status': ?_shelfName(shelf),
        'meta': ?meta,
      },
    ),
  );

  @override
  Future<List<Entry>> lookup(List<WorkId> works) async {
    final answer = await _object(
      'POST',
      '/library/lookup',
      body: {'works': works.map((work) => work.toJson()).toList()},
    );
    return [
      for (final entry in answer['entries'] as List<dynamic>)
        Entry.fromJson(entry as Map<String, dynamic>),
    ];
  }

  @override
  Future<Entry> keepPlace(
    WorkId work, {
    required int chapter,
    required double fraction,
  }) async => Entry.fromJson(
    await _object(
      'PUT',
      '${_entryPath(work)}/place',
      body: {'chapter': chapter, 'fraction': fraction},
    ),
  );

  @override
  Future<Entry> entry(WorkId work) async =>
      Entry.fromJson(await _object('GET', _entryPath(work)));

  @override
  Future<void> unhoard(WorkId work) => _send('DELETE', _entryPath(work));

  @override
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
    Map<String, dynamic>? meta,
  }) async => Entry.fromJson(
    await _object(
      'POST',
      '/progress',
      body: {
        'work': work.toJson(),
        'chapter': chapter,
        'reread': reread,
        'client': readingIn,
        'meta': ?meta,
      },
    ),
  );

  @override
  Future<Entry> move(WorkId work, Shelf shelf) =>
      _change(work, {'status': _shelfName(shelf)});

  @override
  Future<Entry> rate(WorkId work, int? rating) =>
      _change(work, {'rating': rating});

  @override
  Future<Entry> annotate(WorkId work, String? note) =>
      _change(work, {'note': note});

  Future<Entry> _change(WorkId work, Map<String, Object?> change) async =>
      Entry.fromJson(await _object('PATCH', _entryPath(work), body: change));

  @override
  Future<void> markSeen({List<WorkId>? works}) => _send(
    'POST',
    '/updates/seen',
    body: {'works': ?works?.map((work) => work.toJson()).toList()},
  );

  @override
  Future<Steering> steer(WorkId work, Steer? signal) =>
      _steer(work, {'signal': signal?.name});

  @override
  Future<Steering> steerBy(WorkId work, List<String> aspects) =>
      _steer(work, {'aspects': aspects});

  Future<Steering> _steer(WorkId work, Map<String, Object?> change) async =>
      Steering.fromJson(await _object('PUT', _signalPath(work), body: change));

  static String _signalPath(WorkId work) =>
      '/signals/${work.site}/${Uri.encodeComponent(work.siteWorkId)}';

  @override
  Future<Found> hide(WorkId work) async => Found.fromJson(
    await _object('PUT', _signalPath(work), body: {'hidden': true}),
  );

  @override
  Future<List<Found>> signals() async => [
    for (final found
        in (await _object('GET', '/signals'))['signals'] as List<dynamic>)
      Found.fromJson(found as Map<String, dynamic>),
  ];

  @override
  Future<void> clearSignal(WorkId work) => _send('DELETE', _signalPath(work));

  @override
  Future<List<String>> exclusions() async =>
      _tags(await _object('GET', '/exclusions'));

  @override
  Future<List<String>> exclude(List<String> tags) async =>
      _tags(await _object('PUT', '/exclusions', body: {'tags': tags}));

  static List<String> _tags(Map<String, dynamic> answer) => [
    for (final tag in answer['tags'] as List<dynamic>) tag as String,
  ];

  @override
  Future<Suggestions> suggestions({int limit = 20, int offset = 0}) async =>
      Suggestions.fromJson(
        await _object(
          'GET',
          '/discover/recommendations',
          query: {'limit': '$limit', 'offset': '$offset'},
        ),
      );

  @override
  Future<SearchPage> search(
    BrowseQuery query, {
    int limit = 20,
    int offset = 0,
  }) async => SearchPage.fromJson(
    await _object(
      'GET',
      '/discover/search',
      query: {
        'limit': '$limit',
        'offset': '$offset',
        'sort': query.sort.name,
        if (query.q.trim().isNotEmpty) 'q': query.q.trim(),
        'fandom': ?query.fandom,
        if (query.complete) 'complete': '1',
        // What is in the hoard is counted, not listed: Browse is for
        // finding what the reader does not have.
        'hideMine': '1',
      },
    ),
  );

  @override
  Future<List<Fandom>> fandoms() async => [
    for (final fandom
        in (await _object('GET', '/discover/fandoms'))['fandoms']
            as List<dynamic>)
      Fandom.fromJson(fandom as Map<String, dynamic>),
  ];

  @override
  Future<void> observe(List<Map<String, dynamic>> works) =>
      _send('POST', '/observations', body: {'works': works});

  @override
  Future<ImportPreview> previewImport(List<ImportWork> works) async =>
      ImportPreview.fromJson(
        await _object(
          'POST',
          '/library/import',
          body: {'works': works.map(_importJson).toList(), 'dryRun': true},
        ),
      );

  @override
  Future<ImportDone> importWorks(
    List<ImportWork> works, {
    Shelf? shelf,
  }) async => ImportDone.fromJson(
    await _object(
      'POST',
      '/library/import',
      body: {
        'works': works.map(_importJson).toList(),
        'status': ?_shelfName(shelf),
      },
    ),
  );

  static Map<String, Object?> _importJson(ImportWork item) => {
    'work': item.work.toJson(),
    'status': ?_shelfName(item.status),
    'chapter': ?item.chapter,
    'rating': ?item.rating,
    'note': ?item.note,
    'meta': ?item.meta,
  };

  @override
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
        // A page that is not JSON: something else lives at this address,
        // or stands in front of the server and says it has a problem.
        throw Unreachable(
          e,
          status: response.statusCode >= 400 ? response.statusCode : null,
        );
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
      throw Unreachable(
        'HTTP ${response.statusCode} from $uri',
        status: response.statusCode,
      );
    }
    return answer;
  }
}
