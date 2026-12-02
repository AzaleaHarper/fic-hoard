import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/hoard_api.dart';
import 'package:fic_hoard/core/api/models.dart';

/// A Fic Hoard server that lives in the test: no network, no clock, every
/// answer ready as soon as it is asked for.
///
/// Screens are tested against this. It is kept honest by
/// `test/contract`, which puts the same questions to this and to the real
/// server and expects the same answers: what is not asked there is not
/// promised here.
class FakeHoard {
  new({this.signup = Signup.open, this.contact});

  final Signup signup;
  final String? contact;

  /// When set, every request fails as if the server could not be reached.
  bool unreachable = false;

  /// Invite codes that have not been used yet.
  final Set<String> invites = {};

  final _passwords = <String, String>{};
  final _tokens = <String, String>{};
  final _hoards = <String, Map<String, Entry>>{};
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

  String _issue(String username) {
    final token = 'token-${++_made}';
    _tokens[token] = username;
    return token;
  }
}

final Uri _origin = Uri.parse('http://fake.hoard');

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
  Future<List<Entry>> library({Shelf? shelf}) => _answer(
    () => [
      for (final entry in _at._hoards[_reader]!.values)
        if (shelf == null || entry.status == shelf) entry,
    ],
  );

  @override
  Future<Entry> hoard(WorkRef work, {Shelf? shelf}) => _answer(() {
    final hoard = _at._hoards[_reader]!;
    final id = _resolve(work);
    final key = '${id.site}:${id.siteWorkId}';
    final held = hoard[key];
    return hoard[key] = held == null
        ? _unseen(id, shelf ?? Shelf.toRead)
        : held.copyWith(status: shelf ?? held.status);
  });

  @override
  Future<Entry> entry(WorkId work) => _answer(() => _held(work));

  @override
  Future<void> unhoard(WorkId work) => _answer(() {
    _held(work);
    _at._hoards[_reader]!.remove('${work.site}:${work.siteWorkId}');
  });

  @override
  void close() {}

  Entry _held(WorkId work) {
    final entry = _at._hoards[_reader]!['${work.site}:${work.siteWorkId}'];
    if (entry == null) {
      throw const ApiError(
        status: 404,
        code: 'not_found',
        message: 'That fic is not in your hoard.',
      );
    }
    return entry;
  }
}

final _ao3 = RegExp(r'^https?://(?:www\.)?archiveofourown\.org/works/(\d+)');
final _ffn = RegExp(r'^https?://(?:www\.|m\.)?fanfiction\.net/s/(\d+)');

WorkId _resolve(WorkRef work) {
  switch (work) {
    case WorkId():
      return work;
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

/// A fic nobody has opened yet: known only by where it is.
Entry _unseen(WorkId id, Shelf shelf) {
  final url = id.site == 'ao3'
      ? 'https://archiveofourown.org/works/${id.siteWorkId}'
      : 'https://www.fanfiction.net/s/${id.siteWorkId}/1/';
  return Entry(
    work: Work(
      site: id.site,
      siteWorkId: id.siteWorkId,
      url: url,
      readUrl: url,
      title: '',
      complete: false,
    ),
    status: shelf,
    lastChapter: 0,
    unreadChapters: 0,
    newChapters: 0,
    newlyComplete: false,
    addedAt: '2026-01-01T00:00:00.000Z',
  );
}
