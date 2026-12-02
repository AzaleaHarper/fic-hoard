import 'package:fic_hoard/application/account/old_web_app.dart';
import 'package:web/web.dart' as web;

/// What this browser keeps for this page (its local storage).
BrowserKept? browserKept() => const _LocalStorage();

class _LocalStorage implements BrowserKept {
  const new();

  @override
  String? read(String name) => web.window.localStorage.getItem(name);

  @override
  void remove(String name) => web.window.localStorage.removeItem(name);
}

/// True when the page came over a protected connection (or from this
/// computer itself): only then does a browser let a page use its secure
/// storage.
bool browserIsSecure() => web.window.isSecureContext;
