import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// A Fic Hoard server, asked over HTTP.
class ApiClient implements HoardApi {
  new({
    required Uri server,
    http.Client? client,
    this.token,
    this.readingIn = 'app',
    this.patience = const Duration(seconds: 20),
  }) : _base = _baseOf(server),
       _http = client ?? http.Client();

  @override
  String? token;

  /// What the reader reads in, kept with each chapter marked read in the
  /// reading log (which is the reader's to take away): see [readingInHere].
  final String readingIn;

  /// How long an answer is waited for. After that the server "did not
  /// answer": nothing waits for ever on a connection that has gone quiet.
  final Duration patience;

  /// Where the server is asked. It changes once: when a server asked at
  /// `http://` answers from `https://` (see [health]).
  Uri _base;
  final http.Client _http;

  /// Where the last answer came from, when the connection says.
  Uri? _answeredFrom;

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

  /// Asks whether a Fic Hoard server is here. Anything else that answers
  /// (another program, a page, a server saying it is not well) is
  /// [Unreachable].
  ///
  /// A server asked at `http://` that sends the question on to `https://`
  /// has moved: from then on it is asked there. (A browser, or the phone,
  /// follows such a move for a question, and not for a sign-in or a
  /// change.)
  @override
  Future<Health> health() async {
    final answer = await _object(
      'GET',
      '/health',
      auth: false,
      within: _shorter(patience, const Duration(seconds: 10)),
    );
    final Health health;
    try {
      health = Health.fromJson(answer);
    } on Object catch (e) {
      throw Unreachable('not an answer from a Fic Hoard server: $e');
    }
    if (!health.ok) throw const Unreachable('the server says it is not well');
    final from = _answeredFrom;
    if (from != null &&
        _base.scheme == 'http' &&
        from.scheme == 'https' &&
        from.host == _base.host) {
      _base = Uri(
        scheme: 'https',
        host: from.host,
        port: from.hasPort ? from.port : null,
        path: _base.path,
      );
    }
    return health;
  }

  static Duration _shorter(Duration a, Duration b) => a < b ? a : b;

  /// An answer that is not of the shape asked for (a server much older or
  /// newer than this app, another program at the address) is no answer
  /// to use: it is said as one, not left as an error that nothing waits
  /// for.
  static Future<T> _shaped<T>(Future<T> Function() ask) async {
    try {
      return await ask();
      // What reading an answer of the wrong shape throws: here it is not
      // a mistake in the app, it is what the other end sent.
      // ignore: avoid_catching_errors
    } on TypeError catch (e) {
      throw Unreachable('not an answer from a Fic Hoard server: $e');
    } on FormatException catch (e) {
      throw Unreachable('not an answer from a Fic Hoard server: $e');
      // (A value of a kind the app does not know, where it must know it.)
      // ignore: avoid_catching_errors
    } on ArgumentError catch (e) {
      throw Unreachable('not an answer from a Fic Hoard server: $e');
    }
  }

  @override
  Future<SignedIn> signIn({
    required String username,
    required String password,
    String? device,
  }) => _shaped(
    () async => SignedIn.fromJson(
      await _object(
        'POST',
        '/sessions',
        auth: false,
        body: {'username': username, 'password': password, 'device': ?device},
      ),
    ),
  );

  @override
  Future<SignedIn> createAccount({
    required String username,
    required String password,
    String? invite,
  }) => _shaped(
    () async => SignedIn.fromJson(
      await _object(
        'POST',
        '/accounts',
        auth: false,
        body: {'username': username, 'password': password, 'invite': ?invite},
      ),
    ),
  );

  @override
  Future<void> signOut() => _send('DELETE', '/sessions/current');

  @override
  Future<Account> account() =>
      _shaped(() async => Account.fromJson(await _object('GET', '/account')));

  @override
  Future<Access> access() =>
      _shaped(() async => Access.fromJson(await _object('GET', '/tokens')));

  @override
  Future<NewToken> createToken(String name) => _shaped(
    () async => NewToken.fromJson(
      await _object('POST', '/tokens', body: {'name': name}),
    ),
  );

  @override
  Future<void> removeToken(int id) => _send('DELETE', '/tokens/$id');

  @override
  Future<int> signOutElsewhere() => _shaped(
    () async => (await _object('DELETE', '/sessions/others'))['ended'] as int,
  );

  @override
  Future<({int ended, int withdrawn})> changePassword({
    required String current,
    required String password,
    required bool withdrawTokens,
  }) => _shaped(() async {
    final answer = await _object(
      'POST',
      '/account/password',
      body: {
        'current': current,
        'password': password,
        'withdrawTokens': withdrawTokens,
      },
    );
    return (
      ended: answer['ended'] as int,
      // (A server from before tokens could be withdrawn withdrew none.)
      withdrawn: (answer['withdrawn'] as int?) ?? 0,
    );
  });

  @override
  Future<List<Invite>> invites() => _shaped(
    () async => [
      for (final invite
          in (await _object('GET', '/invites'))['invites'] as List<dynamic>)
        Invite.fromJson(invite as Map<String, dynamic>),
    ],
  );

  @override
  Future<NewInvite> createInvite({String? note}) => _shaped(
    () async => NewInvite.fromJson(
      await _object('POST', '/invites', body: {'note': ?note}),
    ),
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
  Future<List<Person>> people() => _shaped(
    () async => [
      for (final person
          in (await _object('GET', '/admin/people'))['people'] as List<dynamic>)
        Person.fromJson(person as Map<String, dynamic>),
    ],
  );

  static String _person(String username) =>
      '/admin/people/${Uri.encodeComponent(username)}';

  @override
  Future<void> suspend(String username, {required bool suspended}) => _send(
    'POST',
    '${_person(username)}/suspend',
    body: {'suspended': suspended},
  );

  @override
  Future<int> signOutPerson(String username) => _shaped(
    () async =>
        (await _object('POST', '${_person(username)}/sign-out'))['ended']
            as int,
  );

  @override
  Future<List<String>> deletePerson(String username, {bool invited = false}) =>
      _shaped(
        () async => [
          for (final name
              in (await _object(
                    'DELETE',
                    _person(username),
                    query: {if (invited) 'invited': '1'},
                  ))['deleted']
                  as List<dynamic>)
            name as String,
        ],
      );

  @override
  Future<List<Entry>> library({Shelf? shelf}) => _shaped(() async {
    final answer = await _object(
      'GET',
      '/library',
      query: {'status': ?_shelfName(shelf)},
    );
    return [
      for (final e in answer['entries'] as List<dynamic>)
        Entry.fromJson(e as Map<String, dynamic>),
    ];
  });

  @override
  Future<Entry> hoard(
    WorkRef work, {
    Shelf? shelf,
    Map<String, dynamic>? meta,
  }) => _shaped(
    () async => Entry.fromJson(
      await _object(
        'PUT',
        '/library',
        body: {
          'work': work.toJson(),
          'status': ?_shelfName(shelf),
          'meta': ?meta,
        },
      ),
    ),
  );

  @override
  Future<List<Entry>> lookup(List<WorkId> works) => _shaped(() async {
    final answer = await _object(
      'POST',
      '/library/lookup',
      body: {'works': works.map((work) => work.toJson()).toList()},
    );
    return [
      for (final entry in answer['entries'] as List<dynamic>)
        Entry.fromJson(entry as Map<String, dynamic>),
    ];
  });

  @override
  Future<Entry> keepPlace(
    WorkId work, {
    required int chapter,
    required double fraction,
    DateTime? at,
  }) => _shaped(
    () async => Entry.fromJson(
      await _object(
        'PUT',
        '${_entryPath(work)}/place',
        body: {
          'chapter': chapter,
          'fraction': fraction,
          if (at != null) 'at': _stamp(at),
        },
      ),
    ),
  );

  @override
  Future<ReadingLog> readingLog() =>
      _shaped(() async => ReadingLog.fromJson(await _object('GET', '/reads')));

  @override
  Future<Entry> entry(WorkId work) => _shaped(
    () async => Entry.fromJson(await _object('GET', _entryPath(work))),
  );

  @override
  Future<void> unhoard(WorkId work) => _send('DELETE', _entryPath(work));

  @override
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
    Map<String, dynamic>? meta,
    DateTime? at,
    bool onlyIfHoarded = false,
  }) => _shaped(
    () async => Entry.fromJson(
      await _object(
        'POST',
        '/progress',
        body: {
          'work': work.toJson(),
          'chapter': chapter,
          'reread': reread,
          'client': readingIn,
          'meta': ?meta,
          'at': ?at?.toUtc().toIso8601String(),
          if (onlyIfHoarded) 'ifHoarded': true,
        },
      ),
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

  Future<Entry> _change(WorkId work, Map<String, Object?> change) => _shaped(
    () async =>
        Entry.fromJson(await _object('PATCH', _entryPath(work), body: change)),
  );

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

  Future<Steering> _steer(WorkId work, Map<String, Object?> change) => _shaped(
    () async => Steering.fromJson(
      await _object('PUT', _signalPath(work), body: change),
    ),
  );

  static String _signalPath(WorkId work) =>
      '/signals/${work.site}/${Uri.encodeComponent(work.siteWorkId)}';

  @override
  Future<Found> hide(WorkId work) => _shaped(
    () async => Found.fromJson(
      await _object('PUT', _signalPath(work), body: {'hidden': true}),
    ),
  );

  @override
  Future<List<Found>> signals() => _shaped(
    () async => [
      for (final found
          in (await _object('GET', '/signals'))['signals'] as List<dynamic>)
        Found.fromJson(found as Map<String, dynamic>),
    ],
  );

  @override
  Future<void> clearSignal(WorkId work) => _send('DELETE', _signalPath(work));

  @override
  Future<List<String>> exclusions() =>
      _shaped(() async => _tags(await _object('GET', '/exclusions')));

  @override
  Future<List<String>> exclude(List<String> tags) => _shaped(
    () async =>
        _tags(await _object('PUT', '/exclusions', body: {'tags': tags})),
  );

  static List<String> _tags(Map<String, dynamic> answer) => [
    for (final tag in answer['tags'] as List<dynamic>) tag as String,
  ];

  @override
  Future<SavedSearches> savedSearches() =>
      _shaped(() async => _searches(await _object('GET', '/saved-searches')));

  // (The name goes in the body: a name can be anything, "/" and ".." too.)
  @override
  Future<SavedSearches> keepSearch(SavedSearch search) => _shaped(
    () async => _searches(
      await _object('POST', '/saved-searches', body: search.toJson()),
    ),
  );

  @override
  Future<SavedSearches> forgetSearch(String name) => _shaped(
    () async => _searches(
      await _object('DELETE', '/saved-searches', body: {'name': name}),
    ),
  );

  static SavedSearches _searches(Map<String, dynamic> answer) =>
      SavedSearches.fromJson(answer['searches'] as List<dynamic>);

  @override
  Future<FfnFandomFound> ffnFandom(String fandom, List<String> sections) =>
      _shaped(() async {
        final answer = await _object(
          'GET',
          '/names/ffn/fandom',
          query: {'name': fandom, 'sections': sections.join(',')},
        );
        return switch (answer) {
          // (Only a fandom's page on FanFiction.Net, and only a section
          // asked about: never anywhere else.)
          {'page': final String page} when _ffnPage.hasMatch(page) =>
            FfnFandomAt(
              Uri.parse('https://www.fanfiction.net$page'),
              choices: switch (answer['choices']) {
                null => null,
                final choices => ListChoices.fromJson(choices),
              },
            ),
          {'page': null, 'read': final String section}
              when sections.contains(section) =>
            FfnSectionToRead(section),
          {'page': null} when !answer.containsKey('read') =>
            const FfnFandomNowhere(),
          _ => throw const FormatException('not where a fandom is listed'),
        };
      });

  /// A fandom's page on FanFiction.Net, as the server keeps it: its path.
  static final _ffnPage = RegExp(
    r'^/(anime|book|cartoon|comic|game|misc|movie|play|tv)/[^/?#\s]{1,300}/$',
  );

  @override
  Future<void> ffnListed(
    String section,
    List<({String name, Uri address})> fandoms,
  ) async {
    // In parts the server takes at once (2000 fandoms, and well under its
    // 256 KB): the last says the list is whole. What the server would not
    // take is left out, as it would refuse the whole part with it: a name
    // of over 300 characters, or a page that is not a fandom's in the
    // section.
    final parts = <List<Map<String, String>>>[[]];
    var size = 0;
    for (final (:name, :address) in fandoms) {
      final one = {'name': name.trim(), 'page': address.path};
      if (one['name']!.isEmpty ||
          one['name']!.length > 300 ||
          !_ffnPage.hasMatch(address.path) ||
          !address.path.startsWith('/$section/')) {
        continue;
      }
      final more = utf8.encode(jsonEncode(one)).length + 1;
      if (parts.last.length == _mostListedAtOnce ||
          size + more > _mostSentAtOnce) {
        parts.add([]);
        size = 0;
      }
      parts.last.add(one);
      size += more;
    }
    for (final (n, part) in parts.indexed) {
      await _send(
        'POST',
        '/names/ffn/fandoms',
        body: {
          'section': section,
          'fandoms': part,
          'whole': n == parts.length - 1,
        },
      );
    }
  }

  static const _mostListedAtOnce = 2000;
  static const int _mostSentAtOnce = 200 * 1024;

  @override
  Future<void> ffnOffered(Uri page, ListChoices choices) => _send(
    'PUT',
    '/names/ffn/choices',
    body: {'page': page.path, ...choices.toJson()},
  );

  @override
  Future<Suggestions> suggestions({int limit = 20, int offset = 0}) => _shaped(
    () async => Suggestions.fromJson(
      await _object(
        'GET',
        '/discover/recommendations',
        query: {'limit': '$limit', 'offset': '$offset'},
      ),
    ),
  );

  @override
  Future<List<FoundPart>> nextParts() => _shaped(() async {
    final answer = await _object('GET', '/discover/next-parts');
    return [
      for (final part
          in (answer['parts'] as List<dynamic>).cast<Map<String, dynamic>>())
        (
          series: part['series'] as String,
          position: part['position'] as int,
          work: Found.fromJson(part['work'] as Map<String, dynamic>),
        ),
    ];
  });

  @override
  Future<SearchPage> search(
    BrowseQuery query, {
    int limit = 20,
    int offset = 0,
  }) => _shaped(
    () async => SearchPage.fromJson(
      await _object(
        'GET',
        '/discover/search',
        query: {
          'limit': '$limit',
          'offset': '$offset',
          'sort': query.sort.name,
          // The words and the filters, as one search.
          if (query.asked.isNotEmpty) 'q': query.asked,
          // What is in the hoard is counted, not listed: Browse is for
          // finding what the reader does not have.
          'hideMine': '1',
        },
      ),
    ),
  );

  @override
  Future<List<CatalogueName>> names(
    String kind, {
    String? fandom,
    String typed = '',
    int limit = 12,
  }) => _shaped(
    () async => [
      for (final name
          in (await _object(
                'GET',
                '/discover/names',
                query: {
                  'kind': kind,
                  'fandom': ?fandom,
                  if (typed.trim().isNotEmpty) 'q': typed.trim(),
                  'limit': '$limit',
                },
              ))['names']
              as List<dynamic>)
        CatalogueName.fromJson(name as Map<String, dynamic>),
    ],
  );

  @override
  Future<List<Fandom>> fandoms() => _shaped(
    () async => [
      for (final fandom
          in (await _object('GET', '/discover/fandoms'))['fandoms']
              as List<dynamic>)
        Fandom.fromJson(fandom as Map<String, dynamic>),
    ],
  );

  @override
  Future<void> observe(List<Map<String, dynamic>> works) =>
      _send('POST', '/observations', body: {'works': works});

  @override
  Future<ImportPreview> previewImport(List<ImportWork> works) => _shaped(
    () async => ImportPreview.fromJson(
      await _object(
        'POST',
        '/library/import',
        body: {'works': works.map(_importJson).toList(), 'dryRun': true},
      ),
    ),
  );

  @override
  Future<ImportDone> importWorks(List<ImportWork> works, {Shelf? shelf}) =>
      _shaped(
        () async => ImportDone.fromJson(
          await _object(
            'POST',
            '/library/import',
            body: {
              'works': works.map(_importJson).toList(),
              'status': ?_shelfName(shelf),
            },
          ),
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
    Duration? within,
  }) async {
    final answer = await _send(
      method,
      path,
      query: query,
      body: body,
      auth: auth,
      within: within,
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
    Duration? within,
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
      response = await () async {
        final http.BaseResponse coming = await _http.send(request);
        _answeredFrom = coming is http.BaseResponseWithUrl ? coming.url : null;
        return await http.Response.fromStream(coming as http.StreamedResponse);
      }().timeout(within ?? patience);
    } on Exception catch (e) {
      // (No answer in time is one of these.)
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
          // (Asked as one sign-in, answered when another is held.)
          overtaken: auth && token != this.token,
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

/// The name the reading log has for reading on this kind of device: the
/// names it has always had ('web' for the app in a browser, 'android' for
/// the app on an Android phone), so that a log reads the same from its
/// first line to its last.
String readingInHere() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => 'app',
  };
}

/// [at] as the server reads a time: UTC, to the millisecond.
String _stamp(DateTime at) => DateTime.fromMillisecondsSinceEpoch(
  at.millisecondsSinceEpoch,
  isUtc: true,
).toIso8601String();
