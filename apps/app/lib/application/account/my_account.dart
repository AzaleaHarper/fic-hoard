import 'dart:convert';

import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/account/account_repository.dart';
import 'package:fic_hoard/domain/account/people_repository.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:flutter/foundation.dart';

/// The one string that connects the browser script to an account on a
/// server (`parseConnectionCode` in `packages/content`): the server's
/// origin and a device token, in the letters of a web address.
String connectionCode(Uri server, String token) {
  final json = jsonEncode({'s': server.origin, 't': token});
  return 'fichoard1.${base64Url.encode(utf8.encode(json)).replaceAll('=', '')}';
}

/// The reader's own account: what can act as them (sign-ins, device
/// tokens), the invites they have made, and what they can do about each.
/// Kept while they are signed in, so that a code shown once is still on
/// the screen when they come back from pasting it into another app: it
/// goes when they go to another screen of this one ([putAway]).
class MyAccount extends ChangeNotifier {
  new({required this._account, required this._server, required this._session});

  final AccountRepository _account;

  /// The server's address: what its links are made from.
  final Uri _server;
  final Session _session;

  /// The device tokens and sign-ins. Null until the server has answered.
  Access? get access => _access;
  Access? _access;

  /// The invites the reader has made (all of them, for someone who runs
  /// the server), newest first. Null until the server has answered.
  List<Invite>? get invites => _invites;
  List<Invite>? _invites;

  /// Why the account could not be fetched, while nothing of it is known.
  ApiFailure? get problem => _problem;
  ApiFailure? _problem;

  /// True while it is being fetched.
  bool get loading => _loading;
  bool _loading = false;

  /// A connection code just made. It cannot be asked for again.
  String? get newCode => _newCode;
  String? _newCode;

  /// A device token just made. It cannot be asked for again.
  NewToken? get newToken => _newToken;
  NewToken? _newToken;

  /// An invite just made. Its code cannot be asked for again.
  NewInvite? get newInvite => _newInvite;
  NewInvite? _newInvite;

  /// Takes what was shown once off the screen for good: the reader has
  /// gone elsewhere in the app, and was told it would not be shown again.
  void putAway() {
    if (_newCode == null && _newToken == null && _newInvite == null) return;
    _newCode = null;
    _newToken = null;
    _newInvite = null;
    if (!_disposed) notifyListeners();
  }

  /// How many other places are signed in to this account.
  int get elsewhere =>
      _access?.sessions.where((each) => !each.current).length ?? 0;

  /// The link that takes someone to this server with [invite] filled in.
  Uri inviteLink(NewInvite invite) =>
      _server.replace(path: '/', queryParameters: {'invite': invite.code});

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Fetches the account. What was known stays on the screen until the
  /// answer arrives, and if none does.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    // A screen asks while it is being drawn: what follows changes what is
    // drawn, so it waits for that to be done.
    await null;
    _problem = null;
    _changed();
    try {
      final access = await _account.access();
      _invites = await _account.invites();
      _access = access;
    } on ApiFailure catch (failure) {
      if (failure is ApiError && failure.signedOut) {
        await _session.signedOutElsewhere();
      } else if (_access == null) {
        _problem = failure;
      }
    } finally {
      _loading = false;
      _changed();
    }
  }

  /// Makes a device token for the browser script, and the code that
  /// carries it there.
  ///
  /// Like every change here, it answers whether it was made: false when
  /// another is still on its way (a second press of a button is not a
  /// second request). A refusal is thrown.
  Future<bool> createCode() => _change(() async {
    final made = await _account.createToken('Browser script');
    _newCode = connectionCode(_server, made.token);
  });

  /// Makes a device token called [name].
  Future<bool> createToken(String name) => _change(() async {
    _newToken = await _account.createToken(name);
  });

  /// Removes [token]: the device using it stops syncing.
  Future<bool> removeToken(DeviceToken token) => _change(() async {
    await _account.removeToken(token.id);
    if (_newToken?.id == token.id) _newToken = null;
  });

  /// Ends every other sign-in. Answers how many there were (null: not
  /// done, another change was on its way).
  Future<int?> signOutElsewhere() async {
    int? ended;
    await _change(() async => ended = await _account.signOutElsewhere());
    return ended;
  }

  /// Changes the password, which ends every other sign-in and, with
  /// [withdrawTokens], withdraws every device token. Answers how many of
  /// each (null: not done, another change was on its way).
  Future<({int ended, int withdrawn})?> changePassword({
    required String current,
    required String password,
    required bool withdrawTokens,
  }) async {
    ({int ended, int withdrawn})? done;
    await _change(
      () async => done = await _account.changePassword(
        current: current,
        password: password,
        withdrawTokens: withdrawTokens,
      ),
    );
    return done;
  }

  /// Makes an invite, with [note] as a reminder of who it is for.
  Future<bool> createInvite(String note) => _change(() async {
    final reminder = note.trim();
    _newInvite = await _account.createInvite(
      note: reminder.isEmpty ? null : reminder,
    );
    // How many more may be made has changed.
    await _session.refreshAccount();
  });

  /// Withdraws [invite], which nobody has used.
  Future<bool> withdrawInvite(Invite invite) => _change(() async {
    await _account.withdrawInvite(invite.id);
    await _session.refreshAccount();
  });

  /// Everything the server holds about the reader, as text to keep.
  Future<String> export() async =>
      const JsonEncoder.withIndent('  ')
          .convert(await _guarded(_account.exportData));

  /// Deletes the account, and with it the sign-in on this device.
  Future<void> delete(String password) async {
    await _guarded(() => _account.deleteAccount(password));
    await _session.accountGone();
  }

  /// True while a change is on its way to the server.
  bool get changing => _changing;
  bool _changing = false;

  /// Does [change], then fetches what it changed. A refusal is thrown.
  /// One at a time: false, and nothing done, while another is on its way.
  Future<bool> _change(Future<void> Function() change) async {
    if (_changing) return false;
    _changing = true;
    try {
      await _guarded(change);
      _changed();
      try {
        final access = await _account.access();
        _invites = await _account.invites();
        _access = access;
      } on ApiFailure catch (failure) {
        // The change was made; the lists are fetched at the next visit.
        if (failure is ApiError && failure.signedOut) {
          await _session.signedOutElsewhere();
        }
      }
      return true;
    } finally {
      _changing = false;
      _changed();
    }
  }

  Future<T> _guarded<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on ApiError catch (e) {
      if (e.signedOut) await _session.signedOutElsewhere();
      rethrow;
    }
  }
}

/// Everyone on the server, for the people who run it.
class People extends ChangeNotifier {
  new({required this._people, required this._session});

  final PeopleRepository _people;
  final Session _session;

  /// Everyone with an account, in the order they joined. Null until the
  /// server has answered.
  List<Person>? get everyone => _everyone;
  List<Person>? _everyone;

  /// Why the list could not be fetched, while nothing of it is known.
  ApiFailure? get problem => _problem;
  ApiFailure? _problem;

  bool get loading => _loading;
  bool _loading = false;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    await null;
    _problem = null;
    _changed();
    try {
      _everyone = await _people.people();
    } on ApiFailure catch (failure) {
      if (failure is ApiError && failure.signedOut) {
        await _session.signedOutElsewhere();
      } else if (_everyone == null) {
        _problem = failure;
      }
    } finally {
      _loading = false;
      _changed();
    }
  }

  /// Ends every sign-in and device token of [person]. Answers how many.
  Future<int> signOut(Person person) async {
    late int ended;
    await _change(
      () async => ended = await _people.signOutPerson(person.username),
    );
    return ended;
  }

  /// Suspends [person], or lifts it.
  Future<void> suspend(Person person, {required bool suspended}) =>
      _change(() => _people.suspend(person.username, suspended: suspended));

  /// Deletes [person]; with [invited], also everyone they let in. Answers
  /// who was deleted.
  Future<List<String>> delete(Person person, {bool invited = false}) async {
    late List<String> deleted;
    await _change(
      () async => deleted = await _people.deletePerson(
        person.username,
        invited: invited,
      ),
    );
    return deleted;
  }

  Future<void> _change(Future<void> Function() change) async {
    try {
      await change();
    } on ApiError catch (e) {
      if (e.signedOut) await _session.signedOutElsewhere();
      rethrow;
    }
    try {
      _everyone = await _people.people();
    } on ApiFailure {
      // The change was made; the list is fetched at the next visit.
    }
    _changed();
  }
}
