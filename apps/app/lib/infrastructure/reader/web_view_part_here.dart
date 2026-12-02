import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('app.fichoard/site');

/// What a store knows the part by, where the phone names none that can be
/// used: Android's own.
const _usual = 'com.google.android.webview';

final _name = RegExp(r'^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$');

/// What shows a web page inside an app on this phone, asked of the app's
/// own Android code. Null: nothing answers (this is not Android), or the
/// phone has none to name.
Future<WebViewPart?> webViewPartHere() async {
  try {
    return webViewPartFrom(await _channel.invokeMethod<Object?>('webView'));
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

/// The part [said] names: `{package: com.google.android.webview, version:
/// 124.0.6367.123}`. Its version is the number that leads.
WebViewPart? webViewPartFrom(Object? said) {
  if (said is! Map) return null;
  final package = said['package'];
  final version = said['version'];
  final leads = version is String
      ? RegExp(r'^\s*(\d{1,6})').firstMatch(version)?.group(1)
      : null;
  return WebViewPart(
    package: package is String && _name.hasMatch(package) ? package : _usual,
    version: leads == null ? 0 : int.parse(leads),
  );
}
