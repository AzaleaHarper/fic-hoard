import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/account/old_android_app.dart';
import 'package:fic_hoard/application/account/old_web_app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Runs [script] in an empty page that counts as one of the pages of
/// [origin], and answers what it gave.
typedef RunInPageOf = Future<Object?> Function(Uri origin, String script);

/// What the Android app before this one left on the phone, read by this
/// app's own Android code (`MainActivity.kt`): the two are the same app
/// to Android, so what the first kept is this one's to take.
class DeviceOldApp implements OldAppKept {
  const new({this._run = runInPageOf});

  final RunInPageOf _run;

  static const _channel = MethodChannel('app.fichoard/before');

  @override
  Future<Map<String, Object?>> take() async =>
      await _channel.invokeMapMethod<String, Object?>('take') ?? const {};

  @override
  Future<void> forget() => _channel.invokeMethod<void>('forget');

  /// The old app showed the server's pages in a web view, and this app's
  /// web views keep their things in the same place on the phone: an empty
  /// page given the server's address reads what those pages kept.
  @override
  Future<Map<String, String?>> takePages(Uri server) async {
    const names = oldWebAppNames;
    final wanted = [names.prefs, names.asked, names.ao3Name];
    final all = [names.token, ...wanted];
    var given = await _run(Uri.parse(server.origin), '''
(function () {
  var wanted = ${jsonEncode(wanted)}, all = ${jsonEncode(all)};
  var kept = wanted.map(function (name) { return localStorage.getItem(name); });
  all.forEach(function (name) { localStorage.removeItem(name); });
  return JSON.stringify(kept);
})()''');
    // (A web view answers with what the script gave written out once
    // more, as text.)
    for (var i = 0; i < 2 && given is String; i++) {
      given = jsonDecode(given);
    }
    if (given is! List || given.length != wanted.length) return const {};
    return {
      for (final (i, name) in wanted.indexed)
        name: given[i] is String ? given[i] as String : null,
    };
  }
}

/// With one of the phone's own web views, which is never shown.
Future<Object?> runInPageOf(Uri origin, String script) async {
  final loaded = Completer<void>();
  final view = WebViewController();
  await view.setJavaScriptMode(JavaScriptMode.unrestricted);
  await view.setNavigationDelegate(
    NavigationDelegate(
      onPageFinished: (_) {
        if (!loaded.isCompleted) loaded.complete();
      },
    ),
  );
  // Nothing is fetched: the page is these few letters, and only counts
  // as the server's.
  await view.loadHtmlString(
    '<!doctype html><title></title>',
    baseUrl: '${origin.origin}/',
  );
  await loaded.future.timeout(const Duration(seconds: 5));
  return await view
      .runJavaScriptReturningResult(script)
      .timeout(const Duration(seconds: 5));
}

/// Null where there was never such an app: anywhere but Android.
OldAppKept? oldAppHere() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? const DeviceOldApp()
    : null;
