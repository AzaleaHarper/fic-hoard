import 'dart:io';

import 'package:flutter/services.dart';

/// On Android, the app's own Android code (`SiteGuard.kt`) stands between
/// a web view and what shows a fic site's page in it, for two things the
/// web view does not otherwise tell the app:
///
/// * that the page's own process died (the phone wanted its memory, or the
///   page brought it down). Left to itself, that takes the whole app down
///   with it;
/// * whether somewhere a page is going is somewhere the reader pressed a
///   link to go to, or somewhere the page is going by itself.
///
/// And for how long a site that would not give a page says to wait before
/// it is asked again.
class SiteGuard {
  new _(this._onDied);

  static const _channel = MethodChannel('app.fichoard/site');

  // Every guard that stands, by the web view it is over. Held loosely: a
  // web view that is gone takes its guard with it.
  static final _over = <int, WeakReference<SiteGuard>>{};

  final void Function() _onDied;
  String? _asked;
  bool _pressed = false;
  (String, String)? _wait;

  /// Stands guard over the web view Android knows as [view]: [onDied] is
  /// called if the process of its page dies. Null where there is nothing
  /// to stand guard (the app's own Android code is not under this app).
  ///
  /// [allowed] is whose pages its page may go on to (`https://host`):
  /// those goings are left to the web view itself, so that a page put in
  /// another's place is in its place, and Back does not return to the
  /// one it replaced.
  static Future<SiteGuard?> over(
    int view, {
    required void Function() onDied,
    required List<String> allowed,
  }) async {
    _channel.setMethodCallHandler(_told);
    _over.removeWhere((_, guard) => guard.target == null);
    final guard = SiteGuard._(onDied);
    // Before it is asked for: what it says from its first moment is heard.
    _over[view] = WeakReference(guard);
    try {
      final stands = await _channel.invokeMethod<bool>('guard', {
        'view': view,
        'allowed': allowed,
      });
      if (stands ?? false) return guard;
    } on MissingPluginException {
      // Nothing answers: no guard.
    }
    _over.remove(view);
    return null;
  }

  static Future<void> _told(MethodCall call) async {
    final said = call.arguments;
    if (said is! Map) return;
    final view = said['view'];
    final guard = view is int ? _over[view]?.target : null;
    if (guard == null) return;
    switch (call.method) {
      case 'died':
        guard._onDied();
      case 'asked':
        final url = said['url'];
        final pressed = said['pressed'];
        if (url is String && pressed is bool) {
          guard
            .._asked = url
            .._pressed = pressed;
        }
      case 'wait':
        final url = said['url'];
        final after = said['after'];
        if (url is String && after is String) guard._wait = (url, after);
    }
  }

  /// How long the site said to wait when it refused the page at [url]
  /// ("Retry-After": a number of seconds, or the moment itself). Null: it
  /// did not say, or not so that it can be read. (Answered once.)
  Duration? wait(String url, {DateTime Function() now = DateTime.now}) {
    final said = _wait;
    if (said == null || said.$1 != url) return null;
    _wait = null;
    final after = said.$2.trim();
    if (RegExp(r'^\d{1,9}$').hasMatch(after)) {
      return Duration(seconds: int.parse(after));
    }
    try {
      final left = HttpDate.parse(after).difference(now());
      return left.isNegative ? null : left;
    } on HttpException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Whether the reader pressed a link to go to [url], which the page has
  /// just asked to go to. Null: nothing was said of it. (Answered once: a
  /// press is for one going.)
  bool? pressed(String url) {
    if (_asked != url) return null;
    _asked = null;
    return _pressed;
  }
}
