import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/application/offline/outbox.dart';
import 'package:fic_hoard/domain/account/account.dart';
import 'package:fic_hoard/domain/api_failure.dart';
import 'package:flutter/foundation.dart';

/// Where the app stands with its server.
enum SessionStage {
  /// Finding out: nothing to show yet but the app's name.
  starting,

  /// No server has been chosen on this device.
  needsServer,

  /// A server is chosen; nobody is signed in to it.
  signedOut,

  /// Signed in, and the server has said who as.
  signedIn,

  /// The server could not be asked. Not "signed out": a sign-in that is
  /// held is kept.
  unreachable,
}

/// The address a reader typed, made into one the app can use. Null when
/// nothing usable was typed. `hoard.example` means `https://hoard.example`.
Uri? serverAddress(String typed) {
  var text = typed.trim();
  if (text.isEmpty) return null;
  if (!RegExp('^https?://', caseSensitive: false).hasMatch(text)) {
    text = 'https://$text';
  }
  final uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty) return null;
  return Uri(
    scheme: uri.scheme.toLowerCase(),
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
  );
}

/// Which server the app talks to and who is signed in: the one place that
/// knows, and that every screen listens to.
///
/// How the reader came to the way in, when that needs saying.
enum SessionNotice {
  /// They signed out, and the server knows.
  signedOut,

  /// They signed out here, and the server could not be told: the sign-in
  /// may still be good for someone who holds it.
  signedOutUntold,

  /// The server ended the sign-in: somewhere else, or because it was old.
  wasSignedOut,
}

/// Each method is a `Future` that completes when the server has answered
/// and this object has taken the answer in. [busy] is true in between.
class Session extends ChangeNotifier {
  new({required this._store, required this._connect, this._home});

  final AppStore _store;
  final HoardApi Function(Uri server) _connect;

  /// In a browser: the server the page came from. There the reader never
  /// chooses a server; the page is the server's own.
  final Uri? _home;

  SessionStage get stage => _stage;
  SessionStage _stage = SessionStage.starting;

  /// What the device keeps between runs.
  AppStore get store => _store;

  /// The chosen server. Null until one is.
  HoardApi? get api => _api;
  HoardApi? _api;

  /// What the server said about itself when it was last asked.
  Health? get health => _health;
  Health? _health;

  /// Who is signed in.
  Account? get account => _account;
  Account? _account;

  /// True while a question to the server is unanswered.
  bool get busy => _asking > 0;
  int _asking = 0;

  /// What the way in has to say about how the reader came to it. Gone at
  /// the next attempt to sign in.
  SessionNotice? get notice => _notice;
  SessionNotice? _notice;

  /// Why the server could not be asked, while [stage] is
  /// [SessionStage.unreachable].
  ApiFailure? get unreachableWhy => _why;
  ApiFailure? _why;

  /// Completes when the server's answer to the last sign-out is in (or it
  /// is known that none comes).
  Future<void> get told => _telling ?? Future<void>.value();
  Future<void>? _telling;

  var _over = false;

  /// What on this device is one reader's own, and goes when they sign
  /// out. (How the reader view's text is set is the device's: it stays.
  /// So does the name on Archive of Our Own typed for Import, as it did in
  /// the app before this one: whoever signs in next finds it filled in.)
  static const List<StoreKey> _ofReader = [
    StoreKey.token,
    StoreKey.hoardView,
    StoreKey.asked,
    StoreKey.seriesPassed,
    StoreKey.keepReading,
    StoreKey.downloadOverMobile,
    StoreKey.checkFics,
    StoreKey.checkOverMobile,
    StoreKey.checkMemory,
    StoreKey.lastCheck,
    StoreKey.outbox,
  ];

  final _alsoForgotten = <Future<void> Function({required bool byServer})>[];

  /// Adds [what] to what goes from this device whenever the reader signs
  /// out or is signed out, however that happens (here, elsewhere, found out
  /// at a cold start): run inside the forgetting itself, so nothing that
  /// listens late can miss it. It is told whether the server ended the
  /// sign-in (`byServer`) and not the reader: then what they read with no
  /// connection and had not told it is still kept on the device (see
  /// [_forget]), and what holds a copy of that reads it again. Returns
  /// what takes it off again.
  VoidCallback alsoForget(
    Future<void> Function({required bool byServer}) what,
  ) {
    _alsoForgotten.add(what);
    return () => _alsoForgotten.remove(what);
  }

  final _reread = <VoidCallback>[];

  /// Adds [what] to what is told when the device's store holds another
  /// reader's things than a moment ago (connecting back to a server puts
  /// back what was kept for its reader): what holds a copy of them in
  /// memory reads them again. Returns what takes it off again.
  VoidCallback alsoReread(VoidCallback what) {
    _reread.add(what);
    return () => _reread.remove(what);
  }

  /// True when a sign-in is kept on this device, good or not.
  bool get holdsSignIn => _api?.token != null;

  /// True when the reader chooses the server themselves (not in a browser).
  bool get choosesServer => _home == null;

  /// Reads what the device kept and asks the server where things stand.
  Future<void> start() => _ask(() async {
    final kept = _home ?? _parse(await _store.read(StoreKey.server));
    if (kept == null) return _become(SessionStage.needsServer);
    _api = _connect(kept)..token = await _store.read(StoreKey.token);
    await _look();
  });

  /// Asks again after the server could not be reached.
  Future<void> retry() => _ask(_look);

  /// Takes [typed] as the server to use, if a Fic Hoard server answers
  /// there. Throws [FormatException] when nothing usable was typed and
  /// [Unreachable] when no Fic Hoard server answered.
  Future<void> chooseServer(String typed) => _ask(() async {
    final address = serverAddress(typed);
    if (address == null) throw const FormatException('no address');
    final candidate = _connect(address);
    try {
      _health = await candidate.health();
    } on ApiFailure catch (e) {
      candidate.close();
      throw e is Unreachable ? e : Unreachable(e);
    }
    _api?.close();
    _api = candidate;
    // (Where the server answered from: it may have moved to https.)
    final origin = candidate.server.origin;
    await _store.write(StoreKey.server, origin);
    // Someone who was signed in to this server when the device was
    // disconnected from it is signed in to it still.
    final kept = await _keptFor(origin, take: true);
    for (final key in _ofReader) {
      await _store.write(key, kept[key.name]);
    }
    for (final what in [..._reread]) {
      what();
    }
    candidate.token = kept[StoreKey.token.name];
    if (candidate.token == null) return _become(SessionStage.signedOut);
    await _look();
  });

  /// Disconnects this device from the server. A sign-in to it stays with
  /// its address, with how its reader had things: connecting to that
  /// server again finds them. Nothing changes on the server.
  Future<void> forgetServer() => _ask(() async {
    final api = _api;
    if (api != null) {
      // (With nobody signed in there is nothing of a reader's here, but
      // for what one whom the server signed out had not told it: that
      // stays with the server's address too, for when they are back.)
      final theirs = <String, String>{};
      for (final key in _ofReader) {
        final value = await _store.read(key);
        if (value != null) theirs[key.name] = value;
      }
      if (theirs.isNotEmpty) await _keepFor(api.server.origin, theirs);
    }
    api?.close();
    _api = null;
    _account = null;
    _health = null;
    for (final key in [StoreKey.server, ..._ofReader]) {
      await _store.write(key, null);
    }
    // (What is kept above for the reconnect is theirs to have back; what
    // is only on this device, such as downloads, goes, as at a sign-out:
    // the next server's reader must not find it.)
    await _forgetTheRest(byServer: false);
    _become(SessionStage.needsServer);
  });

  /// What is kept for the server at [origin]. With [take], it is kept no
  /// longer.
  Future<Map<String, String>> _keptFor(
    String origin, {
    bool take = false,
  }) async {
    final all = await _kept();
    final theirs = all[origin] ?? const <String, String>{};
    if (take && all.remove(origin) != null) await _keep(all);
    return theirs;
  }

  Future<void> _keepFor(String origin, Map<String, String> theirs) async {
    final all = await _kept();
    all[origin] = theirs;
    await _keep(all);
  }

  Future<void> _keep(Map<String, Map<String, String>> all) =>
      _store.write(StoreKey.signIns, all.isEmpty ? null : jsonEncode(all));

  Future<Map<String, Map<String, String>>> _kept() async {
    try {
      final read = jsonDecode(await _store.read(StoreKey.signIns) ?? '{}');
      return {
        for (final MapEntry(:key, :value) in (read as Map).entries)
          if (key is String && value is Map)
            key: {
              for (final MapEntry(:key, :value) in value.entries)
                if (key is String && value is String) key: value,
            },
      };
    } on Object {
      // Not what this app wrote: as if nothing were kept.
      return {};
    }
  }

  /// How the server lets people in, asked now where it had not answered
  /// when the way in was shown.
  Future<void> _knowServer() async => _health ??= await _api!.health();

  Future<void> signIn({required String username, required String password}) =>
      _ask(() async {
        _notice = null;
        await _knowServer();
        await _take(
          await _api!.signIn(
            username: username,
            password: password,
            device: _home == null ? 'Fic Hoard app' : 'Fic Hoard in a browser',
          ),
        );
      });

  Future<void> createAccount({
    required String username,
    required String password,
    String? invite,
  }) => _ask(() async {
    _notice = null;
    await _knowServer();
    await _take(
      await _api!.createAccount(
        username: username,
        password: password,
        invite: invite,
      ),
    );
  });

  /// Signs out here, at once: this device forgets the sign-in whatever
  /// happens to the request. The server is told behind that ([told]): if
  /// it cannot be, or has not answered within [patience], what the way in
  /// says changes to say so.
  Future<void> signOut({Duration patience = const Duration(seconds: 8)}) =>
      _ask(() async {
        // Sent with the sign-in it is about, before that is forgotten.
        _telling = _tell(_api!.signOut().timeout(patience));
        await _forget(notice: SessionNotice.signedOut);
      });

  Future<void> _tell(Future<void> telling) async {
    try {
      await telling;
    } on ApiError {
      // Refused: the sign-in was no longer good, which is what was wanted.
    } on ApiFailure {
      _untold();
    } on TimeoutException {
      _untold();
    }
  }

  void _untold() {
    // (Not when the reader has gone on to sign in again meanwhile.)
    if (_over || _notice != SessionNotice.signedOut) return;
    _notice = SessionNotice.signedOutUntold;
    notifyListeners();
  }

  /// Forgets the sign-in on this device without a word to the server: the
  /// way out when the server does not answer.
  Future<void> signOutHere() =>
      _ask(() => _forget(notice: SessionNotice.signedOutUntold));

  /// What a screen calls when the server refuses a request of its own
  /// because the sign-in is no longer good. (Nothing, for someone who was
  /// not signed in.)
  Future<void> signedOutElsewhere() async {
    if (!holdsSignIn) return;
    await _ask(() => _forget(notice: SessionNotice.wasSignedOut));
  }

  /// What the Account screen calls when the reader has deleted their
  /// account: nothing of it stays on this device.
  Future<void> accountGone() => _ask(_forget);

  /// Asks again who the sign-in is for: what an account may do (how many
  /// invites it has left) changes as it is used. A server that does not
  /// answer changes nothing.
  Future<void> refreshAccount() async {
    final api = _api!;
    final asked = api.token;
    try {
      final account = await api.account();
      // (Whose it is may have changed while the answer was on its way:
      // it is not the account of whoever is signed in now.)
      if (!identical(api, _api) || api.token != asked) return;
      _account = account;
      notifyListeners();
    } on ApiFailure catch (e) {
      if (e is ApiError && e.signedOut) await signedOutElsewhere();
    }
  }

  Future<void> _take(SignedIn signedIn) async {
    _api!.token = signedIn.token;
    await _store.write(StoreKey.token, signedIn.token);
    await _look();
  }

  /// Nothing of the last reader stays on the device: not the sign-in, not
  /// how they had their hoard shown, not their answers. How the reader
  /// view's text is set is the device's, and stays, and so does the name
  /// typed for Import.
  ///
  /// One thing more stays when it was the server that ended the sign-in
  /// ([SessionNotice.wasSignedOut]) and not the reader: what they read
  /// with no connection and had not yet told it ([Outbox.untoldOf]). They
  /// did not choose to leave, and would lose it; it is told when they sign
  /// in again, and to nobody else.
  Future<void> _forget({SessionNotice? notice}) async {
    final byServer = notice == SessionNotice.wasSignedOut;
    _api!.token = null;
    _account = null;
    _notice = notice;
    final untold = byServer
        ? Outbox.untoldOf(await _store.read(StoreKey.outbox))
        : null;
    for (final key in _ofReader) {
      await _store.write(key, key == StoreKey.outbox ? untold : null);
    }
    await _forgetTheRest(byServer: byServer);
    _become(SessionStage.signedOut);
  }

  /// What else is the reader's (see [alsoForget]) goes from the device.
  Future<void> _forgetTheRest({required bool byServer}) async {
    for (final what in [..._alsoForgotten]) {
      try {
        await what(byServer: byServer);
      } on Object catch (error, stack) {
        // (Said, never swallowed: the rest still goes.)
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'session',
            context: ErrorDescription('while forgetting a signed-out reader'),
          ),
        );
      }
    }
  }

  /// Asks the server how it lets people in and, if a sign-in is held, who
  /// it is for.
  Future<void> _look() async {
    final api = _api!;
    try {
      _health = await api.health();
      _why = null;
      // A server that has moved from http to https: where it lives now is
      // remembered, and the sign-in stays with it.
      final origin = api.server.origin;
      if (_home == null && await _store.read(StoreKey.server) != origin) {
        await _store.write(StoreKey.server, origin);
      }
      if (api.token == null) return _become(SessionStage.signedOut);
      _account = await api.account();
      _become(SessionStage.signedIn);
    } on ApiFailure catch (e) {
      if (e is ApiError && e.signedOut) {
        return await _forget(notice: SessionNotice.wasSignedOut);
      }
      // Nobody is signed in here: the way in is shown, as the app before
      // this one showed it, and says what is wrong when it is tried.
      if (api.token == null) {
        _health = null;
        return _become(SessionStage.signedOut);
      }
      // Whether the sign-in is still good is not known: it is kept.
      _why = e;
      _become(SessionStage.unreachable);
    }
  }

  Future<void> _ask(Future<void> Function() question) async {
    _asking++;
    notifyListeners();
    try {
      await question();
    } finally {
      _asking--;
      notifyListeners();
    }
  }

  void _become(SessionStage stage) {
    _stage = stage;
    notifyListeners();
  }

  static Uri? _parse(String? kept) => kept == null ? null : Uri.tryParse(kept);

  @override
  void dispose() {
    _over = true;
    _api?.close();
    super.dispose();
  }
}
