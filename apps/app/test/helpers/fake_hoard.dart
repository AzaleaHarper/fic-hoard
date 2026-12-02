import 'dart:math' as math;

import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/hoard_api.dart';
import 'package:fic_hoard/core/api/models.dart';

/// A Fic Hoard server that lives in the test: no network, no clock of its
/// own, every answer ready as soon as it is asked for.
///
/// Screens are tested against this. It follows the rules of the real server
/// (`apps/server/src/library.ts`) and is kept honest by `test/contract`,
/// which puts the same questions to this and to the real server and expects
/// the same answers: what is not asked there is not promised here.
class FakeHoard {
  new({this.signup = Signup.open, this.contact, DateTime? now})
    : now = now ?? DateTime.utc(2026, 6, 15, 12);

  final Signup signup;
  final String? contact;

  /// What time it is on this server. A test moves it; nothing else does.
  DateTime now;

  /// When set, every request fails as if the server could not be reached.
  bool unreachable = false;

  /// Invite codes that have not been used yet.
  final Set<String> invites = {};

  final _passwords = <String, String>{};
  final _tokens = <String, String>{};
  final _hoards = <String, Map<String, _Held>>{};
  final _catalogue = <String, _Known>{};
  var _made = 0;

  /// A client of this server, as a device would hold one. [server] is the
  /// address the device believes it is at.
  HoardApi client({Uri? server, String? token}) =>
      _FakeApi(this, server ?? _origin, token);

  /// Ends every sign-in, as "sign out everywhere" on another device does.
  void endSignIns() => _tokens.clear();

  /// Makes an account without going through the app, and signs it in.
  String join(String username, {String password = 'correct horse battery'}) {
    _passwords[username] = password;
    _hoards[username] = {};
    return _issue(username);
  }

  /// What a reader app reports when a fic's page is open: the catalogue
  /// learns its title, its chapters, whether it is complete.
  void observe(Map<String, dynamic> meta) {
    final key = '${meta['site']}:${meta['siteWorkId']}';
    final known = _catalogue.putIfAbsent(key, _Known.new);
    final held = known.meta;
    final before = held['updatedAt'] as String?;
    final after = meta['updatedAt'] as String?;
    // A page older than what is held (a site's cached copy) says nothing.
    if (before != null && after != null && after.compareTo(before) < 0) return;
    final first = known.observedAt == null;
    // What a report leaves out is kept as it was.
    known
      ..meta = {...held, ...meta}
      ..observedAt = _stamp;
    if (!first) return;
    // Learning about a fic for the first time is not news about it.
    for (final hoard in _hoards.values) {
      final mine = hoard[key];
      if (mine == null) continue;
      mine
        ..seenChapters = math.max(mine.seenChapters, known.posted ?? 0)
        ..seenComplete = known.complete;
      final posted = known.posted;
      if (mine.status == Shelf.finished && posted != null) {
        mine
          ..lastChapter = math.max(mine.lastChapter, posted)
          ..progressAt ??= _stamp;
      }
    }
  }

  String get _stamp => now.toIso8601String();

  String _issue(String username) {
    final token = 'token-${++_made}';
    _tokens[token] = username;
    return token;
  }
}

final Uri _origin = Uri.parse('http://fake.hoard');

/// What the catalogue holds about one fic.
class _Known {
  Map<String, dynamic> meta = {};
  String? observedAt;

  int? get posted => meta['chaptersPosted'] as int?;

  bool get complete => meta['complete'] == true;
}

/// One fic in one reader's hoard.
class _Held {
  new({
    required this.status,
    required this.addedAt,
    required this.seenChapters,
    required this.seenComplete,
  });

  Shelf status;
  final String addedAt;
  int lastChapter = 0;
  int seenChapters;
  bool seenComplete;
  int? rating;
  String? note;
  Steer? signal;
  List<String> aspects = const [];
  String? startedAt;
  String? finishedAt;
  String? progressAt;
}

class _FakeApi implements HoardApi {
  new(this._at, this.server, this.token);

  final FakeHoard _at;

  @override
  final Uri server;

  @override
  String? token;

  /// Every answer comes a turn later, as an answer from a server does.
  Future<T> _answer<T>(T Function() answer) async {
    await null;
    if (_at.unreachable) throw const Unreachable('no route to the fake');
    return answer();
  }

  String get _reader {
    final reader = _at._tokens[token];
    if (reader == null) {
      throw const ApiError(
        status: 401,
        code: 'unauthorized',
        message: 'Sign in, or send a valid API token.',
      );
    }
    return reader;
  }

  Map<String, _Held> get _hoard => _at._hoards[_reader]!;

  @override
  Future<Health> health() =>
      _answer(() => Health(ok: true, signup: _at.signup, contact: _at.contact));

  @override
  Future<SignedIn> signIn({
    required String username,
    required String password,
    String? device,
  }) => _answer(() {
    if (_at._passwords[username] != password) {
      throw const ApiError(
        status: 401,
        code: 'bad_credentials',
        message: 'Wrong username or password.',
      );
    }
    return SignedIn(username: username, token: _at._issue(username));
  });

  @override
  Future<SignedIn> createAccount({
    required String username,
    required String password,
    String? invite,
  }) => _answer(() {
    if (_at.signup == Signup.closed) {
      throw const ApiError(
        status: 403,
        code: 'signup_closed',
        message: 'This server is not accepting new accounts.',
      );
    }
    if (password.length < 10) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"password" must be 10-200 characters.',
      );
    }
    if (_at.signup == Signup.invite && !_at.invites.contains(invite)) {
      throw const ApiError(
        status: 403,
        code: 'bad_invite',
        message: 'That invite code is not valid, or has been used.',
      );
    }
    if (_at._passwords.containsKey(username)) {
      throw const ApiError(
        status: 409,
        code: 'username_taken',
        message: 'That username is taken.',
      );
    }
    _at.invites.remove(invite);
    return SignedIn(username: username, token: _at.join(username));
  });

  @override
  Future<void> signOut() => _answer(() {
    _reader;
    _at._tokens.remove(token);
  });

  @override
  Future<Account> account() =>
      _answer(() => Account(username: _reader, admin: false, invitesLeft: 0));

  @override
  Future<List<Entry>> library({Shelf? shelf}) => _answer(() {
    final entries = [
      for (final MapEntry(:key, value: held) in _hoard.entries)
        if (shelf == null || held.status == shelf) _entry(key, held),
    ];
    // Most recently read (or, never read, added) first.
    return entries..sort(
      (a, b) =>
          (b.progressAt ?? b.addedAt).compareTo(a.progressAt ?? a.addedAt),
    );
  });

  @override
  Future<Entry> hoard(WorkRef work, {Shelf? shelf}) => _answer(() {
    final key = _key(_resolve(work));
    final held = _hoard[key];
    if (held == null) {
      _add(key, shelf ?? Shelf.toRead);
      if (shelf != null) _shelve(key, shelf);
    } else if (shelf != null && shelf != held.status) {
      _shelve(key, shelf);
    }
    return _entry(key, _hoard[key]!);
  });

  @override
  Future<Entry> entry(WorkId work) =>
      _answer(() => _entry(_key(work), _held(work)));

  @override
  Future<void> unhoard(WorkId work) => _answer(() {
    _held(work);
    _hoard.remove(_key(work));
  });

  @override
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
  }) => _answer(() {
    final key = _key(work);
    return _entry(key, _reach(key, chapter, reread: reread));
  });

  _Held _reach(String key, int chapter, {bool reread = false}) {
    final known = _at._catalogue[key];
    final posted = known?.posted;
    final held =
        _hoard[key] ?? _add(key, chapter > 0 ? Shelf.reading : Shelf.toRead);
    final before = held.status;
    final forward = chapter > held.lastChapter;
    final back = chapter < held.lastChapter && reread;
    if (forward || back) {
      held
        ..lastChapter = chapter
        ..progressAt = _at._stamp
        // Reading past a chapter means having seen that it exists.
        ..seenChapters = math.max(held.seenChapters, chapter);
    }
    final atEnd = posted != null && chapter >= posted;
    Shelf? shelf;
    if ((known?.complete ?? false) && atEnd && (forward || back)) {
      shelf = Shelf.finished;
    } else if (back && before == Shelf.finished) {
      shelf = Shelf.reading;
    } else if (forward && (before == Shelf.toRead || before == Shelf.dropped)) {
      shelf = Shelf.reading;
    }
    if (shelf != null && shelf != before) _shelve(key, shelf);
    if (shelf == Shelf.finished) held.seenComplete = true;
    return held;
  }

  @override
  Future<Entry> move(WorkId work, Shelf shelf) => _answer(() {
    _held(work);
    _shelve(_key(work), shelf);
    return _entry(_key(work), _held(work));
  });

  @override
  Future<Entry> rate(WorkId work, int? rating) => _answer(() {
    if (rating != null && (rating < 1 || rating > 5)) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"rating" must be a whole number from 1 to 5.',
      );
    }
    final held = _held(work)..rating = rating;
    return _entry(_key(work), held);
  });

  @override
  Future<Entry> annotate(WorkId work, String? note) => _answer(() {
    final held = _held(work)..note = note;
    return _entry(_key(work), held);
  });

  @override
  Future<void> markSeen({List<WorkId>? works}) => _answer(() {
    final hoard = _hoard;
    for (final key in works?.map(_key) ?? hoard.keys.toList()) {
      final held = hoard[key];
      final known = _at._catalogue[key];
      if (held == null || known == null) continue;
      held
        ..seenChapters = known.posted ?? held.seenChapters
        ..seenComplete = known.complete;
    }
  });

  @override
  Future<Steering> steer(WorkId work, Steer? signal) => _answer(() {
    final held = _held(work)..signal = signal;
    // Narrowing only means something for "more" and "less".
    if (signal != Steer.more && signal != Steer.less) held.aspects = const [];
    return Steering(signal: held.signal, aspects: held.aspects);
  });

  @override
  Future<Steering> steerBy(WorkId work, List<String> aspects) => _answer(() {
    final held = _held(work);
    if (held.signal == Steer.more || held.signal == Steer.less) {
      held.aspects = aspects.toSet().toList();
    }
    return Steering(signal: held.signal, aspects: held.aspects);
  });

  @override
  Future<void> observe(List<Map<String, dynamic>> works) => _answer(() {
    works.forEach(_at.observe);
  });

  @override
  Future<ImportPreview> previewImport(List<ImportWork> works) => _answer(() {
    final (:items, :unsupported) = _sorted(works);
    final fresh = <String>{};
    final have = <String>{};
    for (final (key, _) in items) {
      (_hoard.containsKey(key) ? have : fresh).add(key);
    }
    return ImportPreview(
      fresh: [...fresh],
      have: [...have],
      unsupportedCount: unsupported.length,
      unsupported: unsupported.take(50).toList(),
    );
  });

  @override
  Future<ImportDone> importWorks(List<ImportWork> works, {Shelf? shelf}) =>
      _answer(() {
        final (:items, :unsupported) = _sorted(works);
        // What the other place knew about a fic is taken first, so that a
        // fic brought in does not announce what was already there as news.
        for (final (key, item) in items) {
          final meta = item.meta;
          if (meta != null && '${meta['site']}:${meta['siteWorkId']}' == key) {
            _at.observe(meta);
          }
        }
        var added = 0;
        var already = 0;
        final seen = <String>{};
        for (final (key, item) in items) {
          if (!seen.add(key)) continue;
          if (_hoard.containsKey(key)) {
            already++;
            continue;
          }
          final status = item.status;
          final onto = status ?? shelf ?? Shelf.toRead;
          _add(key, onto);
          _shelve(key, onto);
          final chapter = item.chapter ?? 0;
          if (chapter > 0) {
            _reach(key, chapter);
            // Reaching a chapter moves a fic between shelves by itself;
            // the shelf it came with has the last word.
            if (status != null) _shelve(key, status);
          }
          _hoard[key]!
            ..rating = item.rating
            ..note = item.note;
          added++;
        }
        return ImportDone(
          added: added,
          already: already,
          unsupportedCount: unsupported.length,
          unsupported: unsupported.take(50).toList(),
        );
      });

  /// The fics of a list by their keys, and its links that are not fics: a
  /// link to somewhere else in a long list is not a reason to refuse it.
  ({List<(String, ImportWork)> items, List<String> unsupported}) _sorted(
    List<ImportWork> works,
  ) {
    _reader;
    if (works.isEmpty || works.length > 500) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"works" must be a list of 1 to 500 works.',
      );
    }
    final items = <(String, ImportWork)>[];
    final unsupported = <String>[];
    for (final item in works) {
      try {
        items.add((_key(_resolve(item.work)), item));
      } on ApiError {
        unsupported.add(switch (item.work) {
          WorkUrl(:final url) => url,
          WorkId(:final site, :final siteWorkId) => '$site:$siteWorkId',
        });
      }
    }
    return (items: items, unsupported: unsupported);
  }

  @override
  void close() {}

  _Held _add(String key, Shelf shelf) {
    final known = _at._catalogue[key];
    // Everything posted so far counts as seen: a fic just hoarded does not
    // announce itself as news.
    return _hoard[key] = _Held(
      status: shelf,
      addedAt: _at._stamp,
      seenChapters: known?.posted ?? 0,
      seenComplete: known?.complete ?? false,
    );
  }

  /// Puts a fic on [shelf], with the dates that go with it.
  void _shelve(String key, Shelf shelf) {
    final held = _hoard[key]!..status = shelf;
    final now = _at._stamp;
    if (shelf == Shelf.reading || shelf == Shelf.finished) {
      held.startedAt ??= now;
    }
    held.finishedAt = shelf == Shelf.finished ? (held.finishedAt ?? now) : null;
    // Finished says "I have read all of it": everything posted is read.
    final known = _at._catalogue[key];
    final posted = known?.posted;
    if (shelf == Shelf.finished && known != null && posted != null) {
      held
        ..lastChapter = math.max(held.lastChapter, posted)
        ..seenChapters = math.max(held.seenChapters, posted)
        ..seenComplete = known.complete
        ..progressAt ??= now;
    }
  }

  _Held _held(WorkId work) {
    final held = _hoard[_key(work)];
    if (held == null) {
      throw const ApiError(
        status: 404,
        code: 'not_found',
        message: 'That fic is not in your hoard.',
      );
    }
    return held;
  }

  Entry _entry(String key, _Held held) {
    final [site, id] = key.split(':');
    final known = _at._catalogue[key];
    final meta = known?.meta ?? const <String, dynamic>{};
    final posted = known?.posted ?? 0;
    final next = posted > 0
        ? math.min(held.lastChapter + 1, posted)
        : held.lastChapter + 1;
    return Entry(
      work: Work(
        site: site,
        siteWorkId: id,
        url: _workUrl(site, id),
        readUrl: _readUrl(site, id, next),
        title: meta['title'] as String? ?? '',
        complete: known?.complete ?? false,
        chaptersPosted: known?.posted,
        chaptersPlanned: meta['chaptersPlanned'] as int?,
        words: meta['words'] as int?,
        updatedAt: meta['updatedAt'] as String?,
        observedAt: known?.observedAt,
        meta: meta,
      ),
      status: held.status,
      lastChapter: held.lastChapter,
      unreadChapters: math.max(0, posted - held.lastChapter),
      newChapters: math.max(0, posted - held.seenChapters),
      newlyComplete: (known?.complete ?? false) && !held.seenComplete,
      rating: held.rating,
      note: held.note,
      signal: held.signal,
      aspects: held.aspects,
      addedAt: held.addedAt,
      startedAt: held.startedAt,
      finishedAt: held.finishedAt,
      progressAt: held.progressAt,
    );
  }
}

String _key(WorkId work) => '${work.site}:${work.siteWorkId}';

String _workUrl(String site, String id) => site == 'ao3'
    ? 'https://archiveofourown.org/works/$id'
    : 'https://www.fanfiction.net/s/$id/1/';

/// Where to open a fic to carry on at [chapter]. An AO3 chapter's address
/// cannot be worked out from its number: its chapter list is opened instead.
String _readUrl(String site, String id, int chapter) => site == 'ao3'
    ? chapter > 1
          ? '${_workUrl(site, id)}/navigate#chapter-$chapter'
          : _workUrl(site, id)
    : 'https://www.fanfiction.net/s/$id/${math.max(1, chapter)}/';

final _ao3 = RegExp(r'^https?://(?:www\.)?archiveofourown\.org/works/(\d+)');
final _ffn = RegExp(r'^https?://(?:www\.|m\.)?fanfiction\.net/s/(\d+)');

WorkId _resolve(WorkRef work) {
  switch (work) {
    case WorkId(:final site):
      if (site == 'ao3' || site == 'ffn') return work;
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"work.site" must be one of: ao3, ffn.',
      );
    case WorkUrl(:final url):
      final ao3 = _ao3.firstMatch(url)?.group(1);
      if (ao3 != null) return WorkId(site: 'ao3', siteWorkId: ao3);
      final ffn = _ffn.firstMatch(url)?.group(1);
      if (ffn != null) return WorkId(site: 'ffn', siteWorkId: ffn);
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"work.url" is not a work on a supported site.',
      );
  }
}
