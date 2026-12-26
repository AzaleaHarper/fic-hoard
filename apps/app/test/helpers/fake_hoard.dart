import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:fic_hoard/domain/discover/catalogue.dart';
import 'package:fic_hoard/domain/discover/filters.dart';
import 'package:fic_hoard/domain/discover/saved_search.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/hoard/import_work.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/work/names.dart';
import 'package:fic_hoard/domain/work/series.dart';
import 'package:fic_hoard/domain/work/steer.dart';
import 'package:fic_hoard/domain/work/work.dart';

/// A Fic Hoard server that lives in the test: no network, no clock of its
/// own, every answer ready as soon as it is asked for.
///
/// Screens are tested against this. It follows the rules of the real server
/// (`apps/server/src/library.ts`, `discover.ts`) and is kept honest by
/// `test/contract`,
/// which puts the same questions to this and to the real server and expects
/// the same answers: what is not asked there is not promised here.
class FakeHoard {
  new({
    this.signup = Signup.open,
    this.contact,
    this.admins = const {},
    this.invitesPerUser = 0,
    DateTime? now,
  }) : now = now ?? DateTime.utc(2026, 6, 15, 12) {
    _everyHoard.add(this);
  }

  /// How this server lets people in. Whoever runs one can change it.
  Signup signup;
  final String? contact;

  /// The usernames (in small letters) of the people who run this server.
  final Set<String> admins;

  /// How many invites someone who does not run the server may make.
  int invitesPerUser;

  /// What time it is on this server. A test moves it; nothing else does.
  DateTime now;

  /// When set, every request fails as if the server could not be reached.
  bool unreachable = false;

  /// When set, every request fails with it: something in front of the
  /// server answering in its place, or the server saying it cannot now.
  ApiFailure? failing;

  void _fail() {
    if (failing case final failure?) throw failure;
    if (unreachable) throw const Unreachable('no route to the fake');
  }

  /// When set, the server has moved here from the address a device asks
  /// it at: a device that asks whether it is there learns so.
  Uri? movedTo;

  /// While set, a request made waits for it before it is answered: how a
  /// test sees what the app does while an answer is on its way, and what
  /// it does with an answer that arrives late.
  Completer<void>? holding;

  /// Every search of the catalogue this server worked out an answer to,
  /// in the order they came: the words and filters of each, as one line.
  final searches = <String>[];

  /// The fics of which a report older than what is held came in (a site's
  /// cached copy, which says nothing; see [observe]) without the test
  /// having said it means one, one line for each.
  ///
  /// A made-up page that is behind its made-up hoard without the test
  /// meaning it is found by these: the page says five chapters are out,
  /// the hoard has heard of seven, and what the screen then says depends
  /// on which of the two it asked. Every test ends with none of them
  /// ([noOldCopiesUnmeant]).
  final oldCopies = <String>[];

  /// Set by a test (or by what stocks its hoard) while a report older
  /// than what the hoard holds is what it means to make.
  bool oldCopiesMeant = false;

  /// The same, said by a test that reaches its hoard only through what it
  /// is asked with: of every stand-in made in the test.
  static void meanOldCopies() {
    for (final hoard in _everyHoard) {
      hoard.oldCopiesMeant = true;
    }
  }

  static final _everyHoard = <FakeHoard>[];

  /// Fails the test that is ending if a page older than what its hoard
  /// held was reported in it, and the test had not said it meant one. Run
  /// after every test (`test/flutter_test_config.dart`).
  static void noOldCopiesUnmeant() {
    final unmeant = {for (final hoard in _everyHoard) ...hoard.oldCopies};
    _everyHoard.clear();
    if (unmeant.isEmpty) return;
    throw StateError(
      'A made-up page says less than its made-up hoard holds: '
      '${unmeant.join('; ')}. '
      'The hoard takes such a page for a cached copy and what it says for '
      'nothing, so the screen can say one number and the page another. '
      'Build the page from the fic as the hoard last heard of it (for The '
      'Long Way Round: longWayNow), or, in a test that is about an old '
      'copy, set oldCopiesMeant on its hoard before the page is read.',
    );
  }

  final _users = <String, _User>{};
  final _tokens = <String, _Token>{};
  final _invites = <_Invite>[];
  final _hoards = <String, Map<String, _Held>>{};
  final _moves = <String, List<Move>>{};
  final _catalogue = <String, _Known>{};
  final _said = <String, Map<String, _Said>>{};
  final _never = <String, List<String>>{};
  final _kept = <String, List<Map<String, Object?>>>{};
  // FanFiction.Net's fandoms as the devices read them (the server's
  // `names`), in the order told: each one's section, name, page (its
  // address's path) and keys.
  final _ffnFandoms =
      <
        ({String section, String name, String path, String key, String? also})
      >[];
  // When each list was last read whole: a section's (by its name), or a
  // fandom's form (by its page's path).
  final _ffnRead = <String, DateTime>{};
  // Every language and character each fandom's form has offered, by its
  // page's path, in the order first offered: whether it offers it still.
  final _ffnChoices = <String, Map<(String, String, String), bool>>{};

  /// How long a section's list read on FanFiction.Net is taken to say which
  /// fandoms it does not have (the server's `LIST_KEPT_DAYS`).
  static const ffnListKept = Duration(days: 7);
  var _made = 0;
  var _sayings = 0;

  /// A client of this server, as a device would hold one. [server] is the
  /// address the device believes it is at.
  HoardApi client({Uri? server, String? token}) =>
      _FakeApi(this, server ?? _origin, token);

  /// Ends every sign-in, as "sign out everywhere" on another device does.
  void endSignIns() => _tokens.clear();

  /// Makes an account without going through the app, and signs it in.
  String join(String username, {String password = 'correct horse battery'}) {
    _enrol(username, password);
    return _issue(username, name: 'sign-up');
  }

  /// Makes an invite as the server's command line does: nobody's, and not
  /// counted against anyone. Answers its code.
  String invite({String? code, String? note}) => _invite(null, note, code);

  void _enrol(String username, String password, {String? invitedBy}) {
    _users[username] = _User(
      password: password,
      createdAt: _stamp,
      invitedBy: invitedBy,
    );
    _hoards[username] = {};
  }

  String _invite(String? by, String? note, [String? code]) {
    final made = _Invite(
      id: ++_made,
      code: code ?? 'hoard-invite-${_made.toRadixString(36)}',
      note: note,
      createdAt: _stamp,
      by: by,
    );
    _invites.add(made);
    return made.code;
  }

  bool _isAdmin(String username) => admins.contains(username.toLowerCase());

  /// Everyone let in by [username], directly or through those they
  /// invited.
  List<String> _downstream(String username) {
    final found = <String>[];
    var from = [username];
    while (from.isNotEmpty) {
      from = [
        for (final MapEntry(key: name, value: user) in _users.entries)
          if (from.contains(user.invitedBy) && !found.contains(name)) name,
      ];
      found.addAll(from);
    }
    return found;
  }

  /// Erases an account: the person, their hoard, what they said, the
  /// searches they saved, their tokens and the invites of theirs nobody has
  /// used.
  void _erase(String username) {
    final gone = _users.remove(username);
    // Those they let in answer to whoever let them in.
    for (final user in _users.values) {
      if (user.invitedBy == username) user.invitedBy = gone?.invitedBy;
    }
    _invites.removeWhere((invite) => invite.by == username && !invite.used);
    for (final invite in _invites) {
      if (invite.by == username) invite.by = null;
      if (invite.usedBy == username) invite.usedBy = null;
    }
    _tokens.removeWhere((_, token) => token.username == username);
    _hoards.remove(username);
    _moves.remove(username);
    _said.remove(username);
    _never.remove(username);
    _kept.remove(username);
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
    if (before != null && after != null && after.compareTo(before) < 0) {
      if (oldCopiesMeant) return;
      oldCopies.add(
        '${meta['title'] ?? key} (the page: ${meta['chaptersPosted']} '
        'chapters, of $after; the hoard: ${known.posted}, of $before)',
      );
      return;
    }
    final first = known.observedAt == null;
    final was = (known.posted, held['words'], known.complete);
    // What a report leaves out is kept as it was.
    known
      ..meta = {...held, ...meta}
      ..observedAt = _stamp;
    // How long the fic was at each number of chapters is remembered: it
    // is what says how many words have been posted since.
    final words = known.meta['words'];
    if (first || was != (known.posted, words, known.complete)) {
      known.lengths.add((chapters: known.posted, words: words as int?));
    }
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

  String _issue(String username, {required String name, bool api = false}) {
    final id = ++_made;
    // The shape of a real one: a connection code is built from it.
    final token = 'fh_${'stand-in-token-$id'.padRight(32, 'x')}';
    _tokens[token] = _Token(
      id: id,
      username: username,
      name: name,
      api: api,
      createdAt: _stamp,
    );
    return token;
  }
}

/// Someone with an account.
class _User {
  new({required this.password, required this.createdAt, this.invitedBy})
    : signedInAt = createdAt;

  String password;
  final String createdAt;
  String? invitedBy;
  bool suspended = false;

  /// When they last signed in from the one place this server knows of (it
  /// is asked from nowhere else): at first, when the account was made.
  String signedInAt;
}

/// A sign-in, or a token made for a device.
class _Token {
  new({
    required this.id,
    required this.username,
    required this.name,
    required this.api,
    required this.createdAt,
  });

  final int id;
  final String username;
  final String name;

  /// True for a device token: it works in the hoard only.
  final bool api;
  final String createdAt;
  String? lastUsedAt;
}

/// An invite, used or not.
class _Invite {
  new({
    required this.id,
    required this.code,
    required this.createdAt,
    this.note,
    this.by,
  });

  final int id;
  final String code;
  final String? note;
  final String createdAt;

  /// Who made it. Null: the command line, or an account that has gone.
  String? by;
  String? usedBy;
  bool used = false;
}

final Uri _origin = Uri.parse('http://fake.hoard');

/// What the catalogue holds about one fic.
class _Known {
  Map<String, dynamic> meta = {};
  String? observedAt;

  /// Its length each time it was seen to have changed, oldest first.
  final lengths = <({int? chapters, int? words})>[];

  /// The words posted after chapter [chapter], where what has been seen
  /// of the fic says: its words now, less its words when it had that many
  /// chapters.
  int? wordsAfter(int chapter) {
    final posted = this.posted;
    if (posted == null) return null;
    if (chapter >= posted) return 0;
    final words = meta['words'] as int?;
    if (words == null) return null;
    if (chapter == 0) return words;
    for (final then in lengths.reversed) {
      final had = then.words;
      if (then.chapters == chapter && had != null) {
        return math.max(0, words - had);
      }
    }
    return null;
  }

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
  String? startedAt;
  String? finishedAt;
  String? progressAt;

  /// Where the reader stopped inside a chapter not yet read.
  int? placeChapter;
  double placeFraction = 0;
  String? placeAt;
}

/// What one reader has said about one fic to steer what is suggested.
class _Said {
  new({required this.signal, required this.aspects, required this.hidden});

  final Steer? signal;
  final List<String> aspects;
  final bool hidden;

  /// Later sayings have higher numbers.
  int order = 0;
}

/// What a reader's shelves and sayings make of one tag.
class _Taste {
  new(this.because);

  double score = 0;
  String because;
  double strength = 0;
  bool explicit = false;
}

class _FakeApi implements HoardApi {
  new(this._at, this.server, this.token);

  final FakeHoard _at;

  @override
  Uri server;

  @override
  String? token;

  /// Every answer comes a turn later, as an answer from a server does.
  Future<T> _answer<T>(T Function() answer) async {
    await null;
    final hold = _at.holding;
    if (hold == null) {
      _at._fail();
      return answer();
    }
    // Held back on its way: what arrives is what was so when it was asked,
    // as with a real server that is slow to be heard from.
    late final T result;
    ApiFailure? failed;
    final sent = token;
    try {
      _at._fail();
      result = answer();
    } on ApiFailure catch (failure) {
      failed = failure;
    }
    await hold.future;
    // (As the app's own client has it: a refusal that comes when another
    // sign-in is held is of the one it was asked with.)
    if (failed case ApiError(status: 401) when sent != token) {
      throw ApiError(
        status: failed.status,
        code: failed.code,
        message: failed.message,
        overtaken: true,
      );
    }
    if (failed != null) throw failed;
    return result;
  }

  _Token get _with {
    final held = _at._tokens[token];
    if (held == null) {
      throw const ApiError(
        status: 401,
        code: 'unauthorized',
        message: 'Sign in, or send a valid API token.',
      );
    }
    // To the day: enough to say when it was last used.
    final now = _at._stamp;
    if (held.lastUsedAt?.substring(0, 10) != now.substring(0, 10)) {
      held.lastUsedAt = now;
    }
    return held;
  }

  String get _reader => _with.username;

  /// The reader, signed in with their password: a device token works in
  /// the hoard only.
  String get _signedIn {
    final held = _with;
    if (held.api) {
      throw const ApiError(
        status: 403,
        code: 'not_allowed',
        message: 'A device token cannot do that. Sign in with your password.',
      );
    }
    return held.username;
  }

  /// The reader, who must be one of the people who run the server.
  String get _admin {
    final reader = _signedIn;
    if (!_at._isAdmin(reader)) {
      throw const ApiError(
        status: 403,
        code: 'not_allowed',
        message: 'Only the people who run this server can do that.',
      );
    }
    return reader;
  }

  /// The account an admin means to act on: not their own, not another
  /// admin's.
  String _target(String username) {
    final admin = _admin;
    if (!_at._users.containsKey(username)) {
      throw const ApiError(
        status: 404,
        code: 'not_found',
        message: 'No such account.',
      );
    }
    if (username == admin) {
      throw const ApiError(
        status: 403,
        code: 'not_allowed',
        message: 'Use the Account screen for your own account.',
      );
    }
    if (_at._isAdmin(username)) {
      throw const ApiError(
        status: 403,
        code: 'not_allowed',
        message:
            'That account helps run this server. Remove it from the admin '
            'list first.',
      );
    }
    return username;
  }

  void _checkPassword(String reader, String given) {
    if (_at._users[reader]!.password != given) {
      throw const ApiError(
        status: 401,
        code: 'bad_credentials',
        message: 'Wrong password.',
      );
    }
  }

  static String _text(String value, String name, int max, {int min = 1}) {
    final text = value.trim();
    if (text.length < min || text.length > max) {
      throw ApiError(
        status: 400,
        code: 'invalid',
        message: '"$name" must be $min-$max characters.',
      );
    }
    return text;
  }

  int _signOutEverywhere(String username, {_Token? except}) {
    final before = _at._tokens.length;
    _at._tokens.removeWhere(
      (_, held) =>
          held.username == username &&
          (except == null || (held.id != except.id && !held.api)),
    );
    return before - _at._tokens.length;
  }

  int _invitesBy(String username) =>
      _at._invites.where((invite) => invite.by == username).length;

  Map<String, _Held> get _hoard => _at._hoards[_reader]!;

  @override
  Future<Health> health() => _answer(() {
    server = _at.movedTo ?? server;
    return Health(ok: true, signup: _at.signup, contact: _at.contact);
  });

  @override
  Future<SignedIn> signIn({
    required String username,
    required String password,
    String? device,
  }) => _answer(() {
    final user = _at._users[username];
    if (user == null || user.password != password) {
      throw const ApiError(
        status: 401,
        code: 'bad_credentials',
        message: 'Wrong username or password.',
      );
    }
    if (user.suspended) {
      throw const ApiError(
        status: 403,
        code: 'suspended',
        message:
            'This account has been suspended by the people who run this '
            'server.',
      );
    }
    user.signedInAt = _at._stamp;
    return SignedIn(
      username: username,
      token: _at._issue(username, name: device ?? 'sign-in'),
    );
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
    if (_at.signup == Signup.invite) {
      if (invite == null) {
        throw const ApiError(
          status: 400,
          code: 'invalid',
          message: '"invite" must be text.',
        );
      }
      _text(invite, 'invite', 100);
    }
    if (!RegExp(r'^[A-Za-z0-9_-]+$')
        .hasMatch(_text(username, 'username', 30, min: 3))) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"username" may use letters, digits, "_" and "-".',
      );
    }
    _text(password, 'password', 200, min: 10);
    // Only a server that asks for invites looks at one.
    final invited = _at.signup != Signup.invite
        ? null
        : _at._invites
              .where((held) => held.code == invite?.trim() && !held.used)
              .firstOrNull;
    if (_at.signup == Signup.invite && invited == null) {
      throw const ApiError(
        status: 403,
        code: 'bad_invite',
        message: 'That invite code is not valid, or has been used.',
      );
    }
    // A name on the admin list carries the running of the server with it:
    // it goes to the first account of a new server, or to an invite made
    // from the command line, not to whoever asks first.
    final reserved =
        _at._isAdmin(username) &&
        (invited == null || invited.by != null) &&
        _at._users.isNotEmpty;
    if (_at._users.containsKey(username) || reserved) {
      throw const ApiError(
        status: 409,
        code: 'username_taken',
        message: 'That username is taken.',
      );
    }
    _at._enrol(username, password, invitedBy: invited?.by);
    invited
      ?..used = true
      ..usedBy = username;
    return SignedIn(
      username: username,
      token: _at._issue(username, name: 'sign-up'),
    );
  });

  @override
  Future<void> signOut() {
    // As a request does: it carries the sign-in it was sent with, whatever
    // the app does with its own copy meanwhile.
    final sent = token;
    return _answer(() {
      if (_at._tokens.remove(sent) == null) {
        throw const ApiError(
          status: 401,
          code: 'unauthorized',
          message: 'Sign in, or send a valid API token.',
        );
      }
    });
  }

  @override
  Future<Account> account() => _answer(() {
    final reader = _reader;
    return Account(
      username: reader,
      admin: _at._isAdmin(reader),
      createdAt: _at._users[reader]!.createdAt,
      invitesLeft: _at._isAdmin(reader)
          ? null
          : math.max(0, _at.invitesPerUser - _invitesBy(reader)),
    );
  });

  @override
  Future<Access> access() => _answer(() {
    final reader = _signedIn;
    final mine = _at._tokens.values.where((held) => held.username == reader);
    return Access(
      tokens: [
        for (final held in mine)
          if (held.api)
            DeviceToken(
              id: held.id,
              name: held.name,
              createdAt: held.createdAt,
              lastUsedAt: held.lastUsedAt,
            ),
      ],
      sessions: [
        for (final held in mine)
          if (!held.api)
            OpenSignIn(
              id: held.id,
              name: held.name,
              createdAt: held.createdAt,
              lastUsedAt: held.lastUsedAt,
              current: identical(held, _at._tokens[token]),
            ),
      ],
    );
  });

  @override
  Future<NewToken> createToken(String name) => _answer(() {
    final reader = _signedIn;
    final named = _text(name, 'name', 100);
    final made = _at._issue(reader, name: named, api: true);
    return NewToken(id: _at._tokens[made]!.id, name: named, token: made);
  });

  @override
  Future<void> removeToken(int id) => _answer(() {
    final reader = _signedIn;
    final before = _at._tokens.length;
    _at._tokens.removeWhere(
      (_, held) => held.id == id && held.username == reader && held.api,
    );
    if (_at._tokens.length == before) {
      throw const ApiError(
        status: 404,
        code: 'not_found',
        message: 'No such token.',
      );
    }
  });

  @override
  Future<int> signOutElsewhere() =>
      _answer(() => _signOutEverywhere(_signedIn, except: _with));

  @override
  Future<({int ended, int withdrawn})> changePassword({
    required String current,
    required String password,
    required bool withdrawTokens,
  }) => _answer(() {
    final reader = _signedIn;
    _checkPassword(reader, _text(current, 'current', 200));
    _at._users[reader]!.password = _text(password, 'password', 200, min: 10);
    final ended = _signOutEverywhere(reader, except: _with);
    final before = _at._tokens.length;
    if (withdrawTokens) {
      _at._tokens.removeWhere((_, held) => held.username == reader && held.api);
    }
    return (ended: ended, withdrawn: before - _at._tokens.length);
  });

  @override
  Future<List<Invite>> invites() => _answer(() {
    final reader = _signedIn;
    return [
      for (final held in _at._invites.reversed)
        if (_at._isAdmin(reader) || held.by == reader)
          Invite(
            id: held.id,
            note: held.note,
            createdAt: held.createdAt,
            used: held.used,
            by: held.by,
            usedBy: held.usedBy,
          ),
    ];
  });

  @override
  Future<NewInvite> createInvite({String? note}) => _answer(() {
    final reader = _signedIn;
    if (!_at._isAdmin(reader) && _invitesBy(reader) >= _at.invitesPerUser) {
      throw ApiError(
        status: 403,
        code: 'not_allowed',
        message: _at.invitesPerUser > 0
            ? 'You have used all your invites.'
            : 'Only the people who run this server can invite.',
      );
    }
    final kept = note == null || note.isEmpty ? null : _text(note, 'note', 100);
    return NewInvite(code: _at._invite(reader, kept), note: kept);
  });

  @override
  Future<void> withdrawInvite(int id) => _answer(() {
    final reader = _signedIn;
    final before = _at._invites.length;
    _at._invites.removeWhere(
      (held) =>
          held.id == id &&
          !held.used &&
          (_at._isAdmin(reader) || held.by == reader),
    );
    if (_at._invites.length == before) {
      throw const ApiError(
        status: 404,
        code: 'not_found',
        message: 'No unused invite with that id.',
      );
    }
  });

  @override
  Future<Map<String, dynamic>> exportData() => _answer(() {
    final reader = _signedIn;
    final user = _at._users[reader]!;
    // As it comes off the wire: lists and maps of plain values.
    return jsonDecode(
      jsonEncode({
        'user': {
          'username': reader,
          'email': null,
          'recOptIn': 0,
          'createdAt': user.createdAt,
          'invitedBy': user.invitedBy,
        },
        'tokens': [
          for (final held in _at._tokens.values)
            if (held.username == reader)
              {
                'kind': held.api ? 'api' : 'session',
                'name': held.name,
                'createdAt': held.createdAt,
                'lastUsedAt': held.lastUsedAt,
              },
        ],
        'invites': [
          for (final held in _at._invites)
            if (held.by == reader)
              {
                'note': held.note,
                'createdAt': held.createdAt,
                'usedAt': held.used ? held.createdAt : null,
                'usedBy': held.usedBy,
              },
        ],
        'library': [
          for (final MapEntry(:key, value: held) in _hoard.entries)
            _entry(key, held).toJson(),
        ],
        'reads': <Object?>[],
        'signals': <Object?>[],
        'exclusions': _at._never[reader] ?? <String>[],
        'savedSearches': [...?_at._kept[reader]],
        'signedInFrom': [
          {'at': user.signedInAt},
        ],
      }),
    ) as Map<String, dynamic>;
  });

  @override
  Future<void> deleteAccount(String password) => _answer(() {
    final reader = _signedIn;
    _checkPassword(reader, _text(password, 'password', 200));
    if (_at._isAdmin(reader)) {
      throw const ApiError(
        status: 403,
        code: 'not_allowed',
        message:
            'This account helps run this server. Take it off the admin list '
            'first.',
      );
    }
    _at._erase(reader);
  });

  @override
  Future<List<Person>> people() => _answer(() {
    _admin;
    return [
      for (final MapEntry(key: name, value: user) in _at._users.entries)
        Person(
          username: name,
          createdAt: user.createdAt,
          lastActiveAt: _at._tokens.values
              .where((held) => held.username == name)
              .map((held) => held.lastUsedAt)
              .nonNulls
              .fold<String?>(
                null,
                (last, at) =>
                    last == null || at.compareTo(last) > 0 ? at : last,
              )
              ?.substring(0, 10),
          invitedBy: user.invitedBy,
          invited: _at._downstream(name).length,
          suspended: user.suspended,
          admin: _at._isAdmin(name),
        ),
    ];
  });

  @override
  Future<void> suspend(String username, {required bool suspended}) =>
      _answer(() {
        final who = _target(username);
        _at._users[who]!.suspended = suspended;
        if (!suspended) return;
        _signOutEverywhere(who);
        // An invite already handed out would be their way back in.
        _at._invites.removeWhere((held) => held.by == who && !held.used);
      });

  @override
  Future<int> signOutPerson(String username) =>
      _answer(() => _signOutEverywhere(_target(username)));

  @override
  Future<List<String>> deletePerson(String username, {bool invited = false}) =>
      _answer(() {
        final admin = _admin;
        final who = _target(username);
        final names = [who, if (invited) ..._at._downstream(who)];
        final kept = [
          for (final name in names)
            if (_at._isAdmin(name) || name == admin) name,
        ];
        if (kept.isNotEmpty) {
          throw ApiError(
            status: 403,
            code: 'not_allowed',
            message:
                'That would remove ${kept.join(', ')}, who helps run this '
                'server.',
          );
        }
        names.forEach(_at._erase);
        return names;
      });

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
  Future<Entry> hoard(
    WorkRef work, {
    Shelf? shelf,
    Map<String, dynamic>? meta,
  }) => _answer(() {
    final key = _key(_resolve(work));
    if (meta != null) _at.observe(_sameWork(meta, key));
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
    _log.removeWhere((move) => move.key == _key(work));
  });

  List<Move> get _log => _at._moves[_reader] ??= [];

  @override
  Future<ReadingLog> readingLog() => _answer(
    () => ReadingLog(since: _at._users[_reader]!.createdAt, moves: [..._log]),
  );

  @override
  Future<Entry> progress(
    WorkId work, {
    required int chapter,
    bool reread = false,
    Map<String, dynamic>? meta,
    DateTime? at,
    bool onlyIfHoarded = false,
  }) => _answer(() {
    final key = _key(work);
    // (Refused before anything is taken, as the server's transaction does.)
    if (onlyIfHoarded) _held(work);
    if (meta != null) _at.observe(_sameWork(meta, key));
    // When it was read: told, or now. (Never later than now.)
    final when = at == null || at.isAfter(_at.now)
        ? _at._stamp
        : at.toUtc().toIso8601String();
    return _entry(key, _reach(key, chapter, reread: reread, at: when));
  });

  @override
  Future<List<Entry>> lookup(List<WorkId> works) => _answer(() {
    if (works.length > 200) {
      throw const ApiError(
        status: 400,
        code: 'bad_request',
        message: '"works" must be a list of at most 200 works.',
      );
    }
    return [
      for (final work in works)
        if (_hoard[_key(work)] case final held?) _entry(_key(work), held),
    ];
  });

  @override
  Future<Entry> keepPlace(
    WorkId work, {
    required int chapter,
    required double fraction,
    DateTime? at,
  }) => _answer(() {
    if (chapter < 1 || chapter > 100000) {
      throw const ApiError(
        status: 400,
        code: 'bad_request',
        message: 'Send "chapter": the chapter the place is in.',
      );
    }
    if (!(fraction >= 0 && fraction <= 1)) {
      throw const ApiError(
        status: 400,
        code: 'bad_request',
        message: '"fraction" must be a number from 0 to 1.',
      );
    }
    final held = _held(work);
    // When the reader was there: told, or now. (Never later than now.)
    final when = at == null || at.isAfter(_at.now)
        ? _at._stamp
        : at.toUtc().toIso8601String();
    // The newest report wins; one for a chapter already read is ignored.
    if (chapter > held.lastChapter &&
        (held.placeAt == null || when.compareTo(held.placeAt!) >= 0)) {
      held
        ..placeChapter = chapter
        ..placeFraction = fraction
        ..placeAt = when;
    }
    return _entry(_key(work), held);
  });

  /// What a page said of a fic, as the server takes it: only if it is of
  /// the fic it came with.
  Map<String, dynamic> _sameWork(Map<String, dynamic> meta, String key) {
    if ('${meta['site']}:${meta['siteWorkId']}' != key) {
      throw const ApiError(
        status: 400,
        code: 'bad_request',
        message: '"meta" describes a different work than "work".',
      );
    }
    return meta;
  }

  _Held _reach(
    String key,
    int chapter, {
    bool reread = false,
    String? at,
    String client = 'app',
  }) {
    final when = at ?? _at._stamp;
    final known = _at._catalogue[key];
    final posted = known?.posted;
    final held =
        _hoard[key] ?? _add(key, chapter > 0 ? Shelf.reading : Shelf.toRead);
    final before = held.status;
    final forward = chapter > held.lastChapter;
    // Going back as of when it was done: not past reading reported since.
    final since = held.progressAt;
    final back =
        chapter < held.lastChapter &&
        reread &&
        !(since != null && when.compareTo(since) < 0);
    if (forward || back) {
      final [site, id] = key.split(':');
      _log.add(
        Move(
          site: site,
          siteWorkId: id,
          at: when,
          fromChapter: held.lastChapter,
          toChapter: chapter,
          client: client,
        ),
      );
      held
        ..lastChapter = chapter
        ..progressAt = since != null && since.compareTo(when) > 0 ? since : when
        // Reading past a chapter means having seen that it exists.
        ..seenChapters = math.max(held.seenChapters, chapter);
      // A place inside a chapter that is now read is no longer a place to
      // come back to.
      if ((held.placeChapter ?? chapter + 1) <= chapter) {
        held
          ..placeChapter = null
          ..placeAt = null;
      }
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

  Map<String, _Said> get _sayings => _at._said.putIfAbsent(_reader, () => {});

  /// Changes what the reader has said about a fic, hoarded or not. Each
  /// of [signal] (when [signalGiven]), [aspects] and [hidden] is left as it
  /// was unless given.
  _Said? _say(
    WorkId work, {
    bool signalGiven = false,
    Steer? signal,
    List<String>? aspects,
    bool? hidden,
  }) {
    final key = _key(_resolve(work));
    final before = _sayings[key];
    final next = signalGiven ? signal : before?.signal;
    // Narrowing only means something for "more" and "less".
    final narrowed = next == Steer.more || next == Steer.less
        ? (aspects ?? before?.aspects ?? const <String>[])
        : const <String>[];
    final hide = hidden ?? before?.hidden ?? false;
    if (next == null && !hide) {
      _sayings.remove(key);
      return null;
    }
    return _sayings[key] = _Said(signal: next, aspects: narrowed, hidden: hide)
      ..order = ++_at._sayings;
  }

  @override
  Future<Steering> steer(WorkId work, Steer? signal) => _answer(() {
    final said = _say(work, signalGiven: true, signal: signal);
    return Steering(signal: said?.signal, aspects: said?.aspects ?? const []);
  });

  @override
  Future<Steering> steerBy(WorkId work, List<String> aspects) => _answer(() {
    final said = _say(work, aspects: aspects.toSet().toList());
    return Steering(signal: said?.signal, aspects: said?.aspects ?? const []);
  });

  @override
  Future<Found> hide(WorkId work) => _answer(() {
    _say(work, hidden: true);
    return _found(_key(work));
  });

  @override
  Future<List<Found>> signals() => _answer(() {
    final newestFirst = _sayings.entries.toList()
      ..sort((a, b) => b.value.order.compareTo(a.value.order));
    return [for (final said in newestFirst) _found(said.key)];
  });

  @override
  Future<void> clearSignal(WorkId work) => _answer(() {
    if (_sayings.remove(_key(work)) == null) {
      throw const ApiError(
        status: 404,
        code: 'not_found',
        message: 'You have said nothing about that fic.',
      );
    }
  });

  @override
  Future<List<String>> exclusions() => _answer(() {
    _reader;
    return [...?_at._never[_reader]];
  });

  static const _ffnSections = [
    'anime',
    'book',
    'cartoon',
    'comic',
    'game',
    'misc',
    'movie',
    'play',
    'tv',
  ];

  static ApiError _invalid(String message) =>
      ApiError(status: 400, code: 'invalid', message: message);

  @override
  Future<FfnFandomFound> ffnFandom(String fandom, List<String> sections) =>
      _answer(() {
        _reader;
        if (sections.isEmpty ||
            sections.toSet().length != sections.length ||
            !sections.every(_ffnSections.contains)) {
          throw _invalid(
            '"sections" must be 1-9 of FanFiction.Net\'s sections, each once.',
          );
        }
        final key = fandomKey(_text(fandom, 'name', 300));
        for (final section in sections) {
          final listed = [
            for (final one in _at._ffnFandoms)
              if (one.section == section && (one.key == key || one.also == key))
                one,
          ];
          // (By its whole name before a first title; the first told first.)
          if (listed.where((one) => one.key == key).firstOrNull ??
                  listed.firstOrNull
              case final found?) {
            return FfnFandomAt(
              Uri.parse('https://www.fanfiction.net${found.path}'),
              choices: _at._ffnRead.containsKey(found.path)
                  ? _offeredAt(found.path)
                  : null,
            );
          }
          final read = _at._ffnRead[section];
          if (read == null ||
              _at.now.difference(read) > FakeHoard.ffnListKept) {
            return FfnSectionToRead(section);
          }
        }
        return const FfnFandomNowhere();
      });

  /// What the page at [path] offers in its form now, in the order each
  /// was first offered.
  ListChoices _offeredAt(String path) {
    final offered = [
      for (final MapEntry(key: choice, value: still)
          in (_at._ffnChoices[path] ?? const {}).entries)
        if (still) choice,
    ];
    return ListChoices(
      languages: {
        for (final (kind, name, code) in offered)
          if (kind == 'language') name: code,
      },
      characters: {
        for (final (kind, name, code) in offered)
          if (kind == 'character') name: code,
      },
    );
  }

  static final _ffnPage = RegExp(
    r'^/(anime|book|cartoon|comic|game|misc|movie|play|tv)/[^/?#\s]{1,300}/$',
  );

  @override
  Future<void> ffnListed(
    String section,
    List<({String name, Uri address})> fandoms,
  ) => _answer(() {
    _reader;
    if (!_ffnSections.contains(section)) {
      throw _invalid('"section" must be one of: ${_ffnSections.join(', ')}.');
    }
    // (What the server would refuse, the client leaves out: a name of over
    // 300 characters, or a page that is not a fandom's in the section.)
    var taken = 0;
    for (final (:name, :address) in fandoms) {
      final told = name.trim();
      final path = address.path;
      if (told.isEmpty ||
          told.length > 300 ||
          !_ffnPage.hasMatch(path) ||
          !path.startsWith('/$section/')) {
        continue;
      }
      taken++;
      if (!_at._ffnFandoms.any((one) => one.name == told && one.path == path)) {
        _at._ffnFandoms.add((
          section: section,
          name: told,
          path: path,
          key: fandomKey(told),
          also: firstTitleKey(told),
        ));
      }
    }
    // (Nor a whole list with nothing in it: every section has some.)
    if (taken == 0) {
      throw _invalid(
        '"fandoms" must not be empty in a whole list: every section has some.',
      );
    }
    _at._ffnRead[section] = _at.now;
  });

  @override
  Future<void> ffnOffered(Uri page, ListChoices choices) => _answer(() {
    _reader;
    final path = page.path;
    if (!_ffnPage.hasMatch(path)) {
      throw _invalid(
        '"page" must be a fandom\'s page on FanFiction.Net: /<section>/<name>/.',
      );
    }
    final offered = [
      for (final (kind, plural, each) in [
        ('language', 'languages', choices.languages),
        ('character', 'characters', choices.characters),
      ]) ...[
        if (each.length > ListChoices.mostChoices)
          throw _invalid(
            '"$plural" must be a list of at most ${ListChoices.mostChoices}.',
          ),
        for (final (i, MapEntry(key: name, value: code))
            in each.entries.indexed)
          (
            kind,
            _text(name, '$plural[$i].name', 100),
            _code(code, '$plural[$i].code'),
          ),
      ],
    ];
    // (A page no list has had: nothing kept.)
    if (!_at._ffnFandoms.any((one) => one.path == path)) return;
    if (offered.isNotEmpty) {
      final kept = (_at._ffnChoices[path] ??= {})..updateAll((_, _) => false);
      for (final choice in offered) {
        kept[choice] = true;
      }
    }
    _at._ffnRead[path] = _at.now;
  });

  /// A code a site's form gives a choice, as the server takes it.
  static String _code(String value, String name) {
    final code = _text(value, name, 12);
    if (!RegExp(r'^[1-9]\d{0,11}$').hasMatch(code)) {
      throw _invalid(
        '"$name" must be a number of 1-12 digits, not starting with 0.',
      );
    }
    return code;
  }

  @override
  Future<SavedSearches> savedSearches() =>
      _answer(() => SavedSearches.fromJson([...?_at._kept[_reader]]));

  @override
  Future<SavedSearches> keepSearch(SavedSearch search) => _answer(() {
    final reader = _reader;
    final places = search.places.toList();
    if (places.length > 20) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"places" must be a list of at most 20.',
      );
    }
    final kept = <String, Object?>{
      'name': _text(search.name, 'name', 100),
      'q': _text(search.query.q, 'q', 1000, min: 0),
      'filters': _text(search.query.filters, 'filters', 4000, min: 0),
      'sort': _word(search.query.sort.name, 'sort'),
      'places': [
        ...{
          for (final (i, place) in places.indexed) _word(place, 'places[$i]'),
        },
      ],
    };
    final all = _at._kept.putIfAbsent(reader, () => []);
    final key = (kept['name']! as String).toLowerCase();
    final at = all.indexWhere(
      (each) => (each['name']! as String).toLowerCase() == key,
    );
    if (at >= 0) {
      all[at] = kept;
    } else if (all.length >= 100) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: 'At most 100 searches can be saved: forget one first.',
      );
    } else {
      all.add(kept);
    }
    return SavedSearches.fromJson([...all]);
  });

  @override
  Future<SavedSearches> forgetSearch(String name) => _answer(() {
    final reader = _reader;
    final key = _text(name, 'name', 100).toLowerCase();
    final all = _at._kept[reader]
      ?..removeWhere((each) => (each['name']! as String).toLowerCase() == key);
    return SavedSearches.fromJson([...?all]);
  });

  /// A name the app gives a thing (an order, a place to search), as the
  /// server takes one: letters and digits, at most 30.
  static String _word(String value, String name) {
    if (!RegExp(r'^[A-Za-z0-9]{1,30}$').hasMatch(value)) {
      throw ApiError(
        status: 400,
        code: 'invalid',
        message: '"$name" must be a word of letters and digits.',
      );
    }
    return value;
  }

  @override
  Future<List<String>> exclude(List<String> tags) => _answer(() {
    if (tags.length > 500) {
      throw const ApiError(
        status: 400,
        code: 'invalid',
        message: '"tags" must be a list of at most 500 tags.',
      );
    }
    // Kept once each, whatever the capitals; in the order of the alphabet.
    final kept = <String, String>{};
    for (final tag in tags) {
      kept.putIfAbsent(tag.toLowerCase(), () => tag);
    }
    final sorted = kept.keys.toList()..sort();
    return [
      ..._at._never[_reader] = [for (final key in sorted) kept[key]!],
    ];
  });

  /// The fics anyone can be shown: those whose page somebody has opened.
  Iterable<String> get _seen => _at._catalogue.entries
      .where((known) => known.value.observedAt != null)
      .where((known) => '${known.value.meta['title'] ?? ''}'.isNotEmpty)
      .map((known) => known.key);

  /// A fic's tags as (kind, what its site wrote, the key it is compared
  /// by): the same fandom or tag counts as shared however it is spelled.
  List<(String, String, String)> _tags(String key) {
    final details = Details(_at._catalogue[key]?.meta ?? const {});
    return [
      for (final tag in details.fandoms) ('fandom', tag, _fandomKey(tag)),
      // (Each kind keyed as the server keys it: a person by first name and
      // initial, a pairing in any order.)
      for (final tag in details.relationships)
        ('relationship', tag, pairingKey(tag)),
      for (final tag in details.characters) ('character', tag, personKey(tag)),
      for (final tag in details.tags) ('tag', tag, _fold(tag)),
      for (final tag in details.categories) ('category', tag, _fold(tag)),
      for (final tag in details.warnings) ('warning', tag, _fold(tag)),
      for (final tag in details.authors) ('author', tag, _fold(tag)),
    ];
  }

  /// A fic's tags, and how long it is as one more thing to share.
  List<(String, String, String)> _features(String key) {
    final words = _at._catalogue[key]?.meta['words'];
    final length = words is! int
        ? null
        : words < 5000
        ? 'short'
        : words < 30000
        ? 'medium'
        : words < 100000
        ? 'long'
        : 'very long';
    return [..._tags(key), if (length != null) ('length', length, length)];
  }

  /// The server's rules for suggestions (`recommend` in `discover.ts`).
  /// Each fic on the reader's side weighs: what they said (more +3, less
  /// -3, "do not learn" nothing), else their rating (5 stars +2 … 1 star
  /// -2), else its shelf. Rare tags count for more. A fic is suggested only
  /// when it shares a fandom, pairing or author, or two tags, or something
  /// asked for outright; never when hidden, steered, hoarded, or carrying
  /// a tag the reader excluded.
  @override
  Future<Suggestions> suggestions({int limit = 20, int offset = 0}) =>
      _answer(() {
        final hoard = _hoard;
        final said = _sayings;
        final taste = <String, _Taste>{};
        final sources = {
          ...hoard.keys,
          for (final MapEntry(:key, :value) in said.entries)
            if (value.signal != null) key,
        };
        for (final key in sources) {
          final signal = said[key]?.signal;
          if (signal == Steer.exclude) continue;
          final held = hoard[key];
          final rating = held?.rating;
          final explicit = signal == Steer.more || signal == Steer.less;
          final weight = signal == Steer.more
              ? 3.0
              : signal == Steer.less
              ? -3.0
              : rating != null
              ? rating - 3.0
              : switch (held?.status) {
                  Shelf.finished => 1.0,
                  Shelf.reading || Shelf.waiting => 0.5,
                  Shelf.toRead => 0.25,
                  Shelf.dropped => -1.0,
                  null => 0.0,
                };
          if (weight == 0) continue;
          final aspects = said[key]?.aspects ?? const <String>[];
          final only = explicit && aspects.isNotEmpty
              ? {for (final aspect in aspects) _aspectKinds[aspect]}
              : null;
          final title = '${_at._catalogue[key]?.meta['title'] ?? ''}';
          for (final (kind, _, norm) in _features(key)) {
            if (only != null && !only.contains(kind)) continue;
            final tag = taste.putIfAbsent('$kind\n$norm', () => _Taste(title))
              ..score += weight * (_kindWeight[kind] ?? 0.3);
            if (weight > tag.strength) {
              tag
                ..because = title
                ..strength = weight
                ..explicit = explicit;
            }
          }
        }

        final seen = _seen.toList();
        if (taste.isEmpty) {
          return Suggestions(
            catalogue: seen.length,
            total: 0,
            recommendations: const [],
          );
        }
        // How many fics carry each tag: a rare one shared says more.
        final carried = <String, int>{};
        for (final key in seen) {
          for (final tag in {
            for (final (kind, _, norm) in _tags(key)) '$kind\n$norm',
          }) {
            carried[tag] = (carried[tag] ?? 0) + 1;
          }
        }
        double rarity(String tag) =>
            math.log(1 + seen.length / (carried[tag] ?? 1));

        final never = {...?_at._never[_reader]?.map(_fold)};
        final scored = <({String key, double score, List<Reason> reasons})>[];
        for (final key in seen) {
          if (hoard.containsKey(key) || said.containsKey(key)) continue;
          final features = _features(key);
          if (features.any(
            (f) => never.contains(_fold(f.$2)) || never.contains(f.$3),
          )) {
            continue;
          }
          var score = 0.0;
          final hits = <({double part, Reason reason})>[];
          for (final (kind, tag, norm) in features) {
            final mine = taste['$kind\n$norm'];
            if (mine == null) continue;
            final part =
                mine.score * (kind == 'length' ? 1 : rarity('$kind\n$norm'));
            score += part;
            if (part > 0 && kind != 'length') {
              hits.add((
                part: part,
                reason: Reason(
                  kind: kind,
                  tag: tag,
                  because: mine.because,
                  explicit: mine.explicit,
                ),
              ));
            }
          }
          // A long tag list should not win just by being long.
          score /= math.sqrt(math.max(1, features.length));
          if (score <= 0 || hits.isEmpty) continue;
          final strong = hits.any(
            (hit) =>
                hit.reason.explicit ||
                const {
                  'fandom',
                  'relationship',
                  'author',
                }.contains(hit.reason.kind),
          );
          final tags = hits.where((hit) => hit.reason.kind == 'tag').length;
          if (!strong && tags < 2) continue;
          hits.sort((a, b) => b.part.compareTo(a.part));
          scored.add((
            key: key,
            score: score,
            reasons: [for (final hit in hits.take(3)) hit.reason],
          ));
        }
        scored.sort((a, b) => b.score.compareTo(a.score));
        return Suggestions(
          catalogue: seen.length,
          total: scored.length,
          recommendations: [
            for (final found in scored.skip(offset).take(limit.clamp(1, 50)))
              Suggestion(work: _found(found.key), reasons: found.reasons),
          ],
        );
      });

  @override
  Future<List<FoundPart>> nextParts() => _answer(() {
    final wanted = {
      for (final MapEntry(:key, value: held) in _hoard.entries)
        if (held.status == Shelf.finished && key.startsWith('ao3:'))
          for (final part in Details(_at._catalogue[key]?.meta ?? {}).series)
            if (part.position case final position?) (part.id, position + 1),
    };
    final seen = [
      for (final MapEntry(:key, value: known) in _at._catalogue.entries)
        if (key.startsWith('ao3:') &&
            known.observedAt != null &&
            !_hoard.containsKey(key))
          (key, known.observedAt!),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final next = <(String, int), String>{
      for (final (key, _) in seen)
        for (final part in Details(_at._catalogue[key]!.meta).series)
          if (part.position case final position?
              when wanted.contains((part.id, position)))
            (part.id, position): key,
    };
    return [
      for (final MapEntry(key: (id, position), value: key) in next.entries)
        (series: id, position: position, work: _found(key)),
    ];
  });

  /// A search by plain words (each somewhere in the title, a tag or the
  /// summary; a leading "-" means without), by the filters the form
  /// chooses, as the app keeps what a site lists to them, and by what the
  /// server takes that the form has no place for: by whom, on which site,
  /// a rating left out.
  @override
  Future<SearchPage> search(
    BrowseQuery query, {
    int limit = 20,
    int offset = 0,
  }) => _answer(() {
    _at.searches.add(query.asked);
    final hoard = _hoard;
    final chosen = query.chosen;
    final catalogue = _at._catalogue;
    final aimed = <bool Function(String key)>[];
    final plain = <String>[];
    for (final written in chosen.rest) {
      final m = _aimedWord.firstMatch(written);
      final not = m?.group(1) == '-';
      final value = (m?.group(3) ?? m?.group(4) ?? '').trim();
      final ratings = [for (final one in value.split(',')) Rating.of(one)];
      switch (m?.group(2)?.toLowerCase()) {
        case 'author' || 'by' when value.isNotEmpty:
          final wanted = _fold(value);
          aimed.add(
            (key) =>
                not !=
                _tags(key).any(
                  (tag) =>
                      tag.$1 == 'author' && ' ${tag.$3} '.contains(' $wanted '),
                ),
          );
        case 'site' when _sites.contains(value.toLowerCase()):
          final site = value.toLowerCase();
          aimed.add((key) => not != (catalogue[key]!.meta['site'] == site));
        case 'rating' when not && !ratings.contains(null):
          aimed.add(
            (key) => !ratings.contains(
              Rating.ofSite(Details(catalogue[key]!.meta).rating),
            ),
          );
        default:
          plain.add(written);
      }
    }
    final words =
        [query.q, ...plain].join(' ').toLowerCase().split(RegExp(r'\s+'))
          ..removeWhere((word) => word.isEmpty || word == '-');
    final order = catalogue.keys.toList();
    bool matches(String key) {
      final meta = catalogue[key]!.meta;
      final tags = _tags(key);
      final text = [
        '${meta['title']}',
        '${meta['summary'] ?? ''}',
        for (final (_, tag, norm) in tags) ...[tag, norm],
      ].join('\n').toLowerCase();
      return words.every(
            (word) => word.startsWith('-')
                ? !text.contains(word.substring(1))
                : text.contains(word),
          ) &&
          aimed.every((holds) => holds(key)) &&
          chosen.accepts(_found(key));
    }

    // What is not known (a length, a date) comes last either way; fics
    // that tie come newest to the catalogue first.
    int byKnown<T extends Comparable<T>>(T? a, T? b, {bool down = false}) =>
        a == null || b == null
        ? (a == null ? 1 : 0) - (b == null ? 1 : 0)
        : down
        ? b.compareTo(a)
        : a.compareTo(b);
    T? of<T>(String key, String field) => catalogue[key]!.meta[field] as T?;
    final matching = _seen.where(matches).toList()
      ..sort((a, b) {
        final first = switch (query.sort) {
          BrowseOrder.updated => byKnown(
            of<String>(a, 'updatedAt'),
            of<String>(b, 'updatedAt'),
            down: true,
          ),
          BrowseOrder.published => byKnown(
            of<String>(a, 'publishedAt'),
            of<String>(b, 'publishedAt'),
            down: true,
          ),
          BrowseOrder.liked => byKnown(
            of<int>(a, 'likes'),
            of<int>(b, 'likes'),
            down: true,
          ),
          BrowseOrder.followed => byKnown(
            of<int>(a, 'follows'),
            of<int>(b, 'follows'),
            down: true,
          ),
          BrowseOrder.commented => byKnown(
            of<int>(a, 'comments'),
            of<int>(b, 'comments'),
            down: true,
          ),
          BrowseOrder.read => byKnown(
            of<int>(a, 'hits'),
            of<int>(b, 'hits'),
            down: true,
          ),
          BrowseOrder.longest => byKnown(
            of<int>(a, 'words'),
            of<int>(b, 'words'),
            down: true,
          ),
          BrowseOrder.shortest => byKnown(
            of<int>(a, 'words'),
            of<int>(b, 'words'),
          ),
          BrowseOrder.title =>
            '${of<String>(a, 'title')}'.toLowerCase().compareTo(
              '${of<String>(b, 'title')}'.toLowerCase(),
            ),
        };
        return first != 0 ? first : order.indexOf(b) - order.indexOf(a);
      });
    final shown = matching.where((key) => !hoard.containsKey(key)).toList();
    return SearchPage(
      total: shown.length,
      inLibrary: matching.length - shown.length,
      works: [
        for (final key in shown.skip(offset).take(limit.clamp(1, 50)))
          _found(key),
      ],
    );
  });

  @override
  Future<List<CatalogueName>> names(
    String kind, {
    String? fandom,
    String typed = '',
    int limit = 12,
  }) => _answer(() {
    _reader;
    const kinds = ['character', 'relationship', 'tag', 'category', 'warning'];
    if (!kinds.contains(kind)) {
      throw ApiError(
        status: 400,
        code: 'invalid',
        message: '"kind" must be one of: ${kinds.join(', ')}.',
      );
    }
    // What is typed, keyed as a name of that kind is (the server's
    // `nameKey`).
    final want = switch (kind) {
      'character' => personKey(typed),
      'relationship' => pairingKey(typed),
      _ => _fold(typed),
    };
    final counts = <String, int>{};
    for (final key in _seen) {
      final tags = _tags(key);
      if (fandom != null &&
          !tags.any(
            (tag) => tag.$1 == 'fandom' && tag.$3 == _fandomKey(fandom),
          )) {
        continue;
      }
      for (final name in {
        for (final (each, tag, norm) in tags)
          if (each == kind &&
              (want.isEmpty ||
                  tag.toLowerCase().contains(typed.trim().toLowerCase()) ||
                  norm.contains(want)))
            tag,
      }) {
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
    final sorted = counts.entries.toList()
      ..sort(
        (a, b) => a.value != b.value
            ? b.value - a.value
            : a.key.toLowerCase().compareTo(b.key.toLowerCase()),
      );
    return [
      for (final entry in sorted.take(limit))
        CatalogueName(name: entry.key, works: entry.value),
    ];
  });

  @override
  Future<List<Fandom>> fandoms() => _answer(() {
    _reader;
    // One entry per fandom, however many names the sites have for it,
    // under the name most of its fics use.
    final names = <String, Map<String, int>>{};
    final works = <String, int>{};
    for (final key in _seen) {
      final mine = <String>{};
      for (final (kind, tag, norm) in _tags(key)) {
        if (kind != 'fandom' || norm.isEmpty) continue;
        final counts = names.putIfAbsent(norm, () => {});
        counts[tag] = (counts[tag] ?? 0) + 1;
        mine.add(norm);
      }
      for (final norm in mine) {
        works[norm] = (works[norm] ?? 0) + 1;
      }
    }
    String most(Map<String, int> counts) =>
        (counts.entries.toList()..sort((a, b) {
              if (a.value != b.value) return b.value - a.value;
              if (a.key.length != b.key.length) {
                return a.key.length - b.key.length;
              }
              return a.key.compareTo(b.key);
            }))
            .first
            .key;
    return [
      for (final MapEntry(key: norm, value: counts) in names.entries)
        Fandom(key: norm, fandom: most(counts), works: works[norm]!),
    ]..sort(
      (a, b) =>
          a.works != b.works ? b.works - a.works : a.fandom.compareTo(b.fandom),
    );
  });

  /// A fic of the catalogue as it is shown outside the hoard.
  Found _found(String key) {
    final [site, id] = key.split(':');
    final known = _at._catalogue[key];
    final meta = known?.meta ?? const <String, dynamic>{};
    final said = _sayings[key];
    return Found(
      site: site,
      siteWorkId: id,
      url: _readUrl(site, id, 1),
      title: meta['title'] as String? ?? '',
      complete: known?.complete ?? false,
      chaptersPosted: known?.posted,
      chaptersPlanned: meta['chaptersPlanned'] as int?,
      words: meta['words'] as int?,
      updatedAt: meta['updatedAt'] as String?,
      meta: meta,
      shelf: _hoard[key]?.status,
      signal: said?.signal,
      aspects: said?.aspects ?? const [],
      hidden: said?.hidden ?? false,
    );
  }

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
            _reach(key, chapter, client: 'import');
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
      unreadWords: known?.wordsAfter(held.lastChapter),
      newChapters: math.max(0, posted - held.seenChapters),
      newWords: posted > held.seenChapters && held.seenChapters > 0
          ? known?.wordsAfter(held.seenChapters)
          : null,
      newlyComplete: (known?.complete ?? false) && !held.seenComplete,
      place: switch (held.placeChapter) {
        final int chapter when chapter > held.lastChapter => Place(
          chapter: chapter,
          fraction: held.placeFraction,
          at: held.placeAt ?? held.addedAt,
        ),
        _ => null,
      },
      rating: held.rating,
      note: held.note,
      signal: _sayings[key]?.signal,
      aspects: _sayings[key]?.aspects ?? const [],
      addedAt: held.addedAt,
      startedAt: held.startedAt,
      finishedAt: held.finishedAt,
      progressAt: held.progressAt,
    );
  }
}

String _key(WorkId work) => '${work.site}:${work.siteWorkId}';

/// How much each kind of tag says about taste.
const _kindWeight = {
  'relationship': 1.2,
  'fandom': 1.0,
  'author': 0.8,
  'tag': 0.6,
  'length': 0.3,
  'character': 0.3,
};

/// The kind of tag each part of a fic that can be chosen stands for.
const _aspectKinds = {
  'pairing': 'relationship',
  'tropes': 'tag',
  'fandom': 'fandom',
  'author': 'author',
  'length': 'length',
};

/// A name without its capitals and punctuation: what names are compared
/// by. (The real server also takes accents off and knows more about how
/// sites write people's names: `packages/core/src/names.ts`.)
/// Lower case, no accents, no punctuation (the server's own rule, as the
/// app has it, checked against the same cases).
String _fold(String name) => fold(name);

/// "Sherlock Holmes - Arthur Conan Doyle" and "Sherlock Holmes (TV)" are
/// the fandom "sherlock holmes".
/// (The server's own rule, as the app has it.)
String _fandomKey(String name) => fandomKey(name);

/// An aimed word, as the server reads one: `-key:value` or `key:"two words"`.
final _aimedWord = RegExp(r'^(-?)([A-Za-z]+):(?:"([^"]*)"|(\S+))$');

/// The sites the server knows, as `site:` names them.
const _sites = {'ao3', 'ffn', 'sb', 'sv'};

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
