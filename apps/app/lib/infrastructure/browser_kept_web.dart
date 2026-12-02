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
