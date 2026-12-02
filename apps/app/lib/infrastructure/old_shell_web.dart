import 'dart:js_interop';

import 'package:fic_hoard/application/account/old_shell.dart';

/// What the Android app before this one puts into the pages it shows.
@JS('FicHoardApp')
external _Bridge? get _bridge;

extension type _Bridge._(JSObject _) implements JSObject {
  external String version();
  external String server();
  external JSFunction? get session;
  @JS('session')
  external void tell(String token);
  external void changeServer();
}

/// The Android app before this one, when this page is shown inside it.
OldShell? oldShellHere() {
  try {
    final bridge = _bridge;
    return bridge == null ? null : _InOldShell(bridge);
  } on Object {
    return null;
  }
}

class _InOldShell implements OldShell {
  new(this._bridge);

  final _Bridge _bridge;

  @override
  late final String version = _bridge.version();

  @override
  late final String server = _bridge.server();

  @override
  bool get reads => _bridge.session != null;

  // (Nobody is said as an empty sign-in.)
  @override
  void signedIn(String? token) => _bridge.tell(token ?? '');

  @override
  void changeServer() => _bridge.changeServer();
}
