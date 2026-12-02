import 'package:fic_hoard/core/api/api_failure.dart';
import 'package:fic_hoard/core/api/hoard_api.dart';
import 'package:fic_hoard/core/api/models.dart';
import 'package:fic_hoard/core/app_store.dart';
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
    await _store.write(StoreKey.server, '$address');
    await _store.write(StoreKey.token, null);
    _become(SessionStage.signedOut);
  });

  /// Forgets the server (and the sign-in to it) on this device.
  Future<void> forgetServer() => _ask(() async {
    _api?.close();
    _api = null;
    _account = null;
    _health = null;
    for (final key in StoreKey.values) {
      await _store.write(key, null);
    }
    _become(SessionStage.needsServer);
  });

  Future<void> signIn({required String username, required String password}) =>
      _ask(() async {
        await _take(
          await _api!.signIn(
            username: username,
            password: password,
            device: 'Fic Hoard app',
          ),
        );
      });

  Future<void> createAccount({
    required String username,
    required String password,
    String? invite,
  }) => _ask(() async {
    await _take(
      await _api!.createAccount(
        username: username,
        password: password,
        invite: invite,
      ),
    );
  });

  /// Signs out here. The sign-in is ended on the server when it can be
  /// reached, and forgotten on this device either way.
  Future<void> signOut() => _ask(() async {
    try {
      await _api!.signOut();
    } on ApiFailure {
      // Nothing more can be done about a server that is not there.
    }
    await _forget();
  });

  /// What a screen calls when the server refuses a request of its own
  /// because the sign-in is no longer good.
  Future<void> signedOutElsewhere() => _ask(_forget);

  /// What the Account screen calls when the reader has deleted their
  /// account: nothing of it stays on this device.
  Future<void> accountGone() => _ask(_forget);

  /// Asks again who the sign-in is for: what an account may do (how many
  /// invites it has left) changes as it is used. A server that does not
  /// answer changes nothing.
  Future<void> refreshAccount() async {
    try {
      _account = await _api!.account();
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
  /// how they had their hoard shown, not their answers.
  Future<void> _forget() async {
    _api!.token = null;
    _account = null;
    for (final key in StoreKey.values) {
      if (key != StoreKey.server) await _store.write(key, null);
    }
    _become(SessionStage.signedOut);
  }

  /// Asks the server how it lets people in and, if a sign-in is held, who
  /// it is for.
  Future<void> _look() async {
    final api = _api!;
    try {
      _health = await api.health();
      if (api.token == null) return _become(SessionStage.signedOut);
      _account = await api.account();
      _become(SessionStage.signedIn);
    } on ApiFailure catch (e) {
      if (e is ApiError && e.signedOut) return await _forget();
      // Whether the sign-in is still good is not known: it is kept.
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
    _api?.close();
    super.dispose();
  }
}
