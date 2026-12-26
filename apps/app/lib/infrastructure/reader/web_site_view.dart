import 'dart:async';
import 'dart:convert';

import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';
import 'package:fic_hoard/domain/reader/site_page.dart';
import 'package:fic_hoard/domain/reader/story_site.dart';
import 'package:fic_hoard/infrastructure/reader/chapter_reader.dart';
import 'package:fic_hoard/infrastructure/reader/site_guard.dart';
import 'package:fic_hoard/infrastructure/reader/site_page_reader.dart';
import 'package:fic_hoard/infrastructure/reader/stand_ins.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// A fic site's page in the phone's own web view.
///
/// Only pages of the fic sites are ever loaded in it: anything else a page
/// tries to go to is stopped, and said to [events]. The page is asked
/// about itself through the page script (`packages/content/src/page.ts`),
/// which is put into each page once it has loaded; what it answers is read
/// as something a stranger wrote (see `sitePageFrom`, `chapterFrom`).
class WebSiteView implements SiteView {
  new({
    required this._script,
    this._androidView = androidViewOf,
    this._standIns,
  }) {
    _setUp = _prepare();
  }

  /// The paper colour of the reader, shown while a page has nothing to
  /// show yet.
  static const _paper = Color(0xFFFBF7EF);

  final String _script;
  final int? Function(WebViewController web) _androidView;

  /// In the app's own tests on a device: where the sites' pages come
  /// from in place of the sites.
  final StandIns? _standIns;
  final _web = WebViewController();
  SiteGuard? _guard;
  late final Future<void> _setUp;

  /// What the site refused since the last page finished, and with which
  /// number: "429 Too Many Requests", or that there is no such page
  /// ("404", "410"). The page loading may be among them. (The phone says
  /// so of everything a page loads, and of the page itself sometimes
  /// before it says the page has started.)
  final _refused = <Uri, int>{};

  /// The page showing, where the site answered it so. (Known from one
  /// "finished" to the next: a page that only goes to another place in
  /// itself is told as finished again, and is then read as any page.)
  Uri? _tooOften;
  Duration? _wait;

  /// The same of a page that is not there.
  Uri? _gone;

  /// What a page is known by, whichever way the phone tells of it
  /// ([told]): its address on its site, without a place in the page.
  Uri _page(Uri told) => (_standIns?.real(told) ?? told).removeFragment();

  @override
  SiteEvents? events;

  @override
  SiteDialogs? dialogs;

  /// The page itself, to be put on screen.
  Widget get window => WebViewWidget(controller: _web);

  Future<void> _prepare() async {
    await _web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _web.setBackgroundColor(_paper);
    await _web.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: _decide,
        onPageStarted: (_) => events?.pageStarted(),
        onPageFinished: (address) {
          final told = Uri.tryParse(address);
          final page = told == null ? null : _page(told);
          final refused = _refused[page];
          _tooOften = refused == 429 ? page : null;
          _wait = refused == 429 ? _guard?.wait(address) : null;
          _gone = refused == 404 || refused == 410 ? page : null;
          _refused.clear();
          unawaited(_loaded());
        },
        onHttpError: (refusal) {
          final asked = refusal.request?.uri;
          final number = refusal.response?.statusCode;
          if (asked != null && const {404, 410, 429}.contains(number)) {
            _refused[_page(asked)] = number!;
          }
        },
      ),
    );
    await _web.setOnJavaScriptAlertDialog(
      (request) async => await dialogs?.say(request.message),
    );
    await _web.setOnJavaScriptConfirmDialog(
      (request) async => await dialogs?.ask(request.message) ?? false,
    );
    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      // A page of a site has no business with the phone's files, nor
      // with anything fetched unprotected into a protected page.
      await platform.setAllowFileAccess(false);
      await platform.setAllowContentAccess(false);
      await platform.setMixedContentMode(MixedContentMode.neverAllow);
      // A page made for a wide screen (FanFiction.Net's, for a computer)
      // is laid out as wide as it was made for and fitted to the screen,
      // to be pinched larger: what a browser does with it.
      await platform.setUseWideViewPort(true);
    }
    // (After the web view has been told what to ask before a page goes
    // anywhere: the guard stands in front of that.)
    final view = _androidView(_web);
    if (view != null) {
      _guard = await SiteGuard.over(
        view,
        onDied: () => events?.pageDied(),
        // (In a test on a device, the sites' stand-ins. A link there to
        // a site itself is still asked about here: it is taken to the
        // stand-in.)
        allowed:
            _standIns?.origins ??
            [for (final host in storyHosts) 'https://$host'],
      );
    }
  }

  NavigationDecision _decide(NavigationRequest request) {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final asked = Uri.tryParse(request.url);
    if (asked != null && (_standIns?.standsInFor(asked) ?? false)) {
      // A test's page leads to the site itself: to its stand-in.
      unawaited(_web.loadRequest(_standIns!.shown(asked)));
      return NavigationDecision.prevent;
    }
    final to = asked == null ? null : _standIns?.real(asked) ?? asked;
    if (to != null && isStorySite(to)) return NavigationDecision.navigate;
    if (to != null) {
      events?.wentOutside(to, pressed: _guard?.pressed(request.url));
    }
    return NavigationDecision.prevent;
  }

  Future<void> _loaded() async {
    try {
      await _web.runJavaScript(_script);
    } on PlatformException {
      // The page went before it could be asked: the next one is.
    }
    events?.pageFinished();
  }

  @override
  Future<Uri?> address() async {
    final at = await _web.currentUrl();
    final address = at == null ? null : Uri.tryParse(at);
    return address == null ? null : _standIns?.real(address) ?? address;
  }

  /// What the page script is told to read the page as: nothing (it is
  /// where it is), or in a test the address its stand-in is standing for.
  String _as(Uri at) => _standIns == null ? 'null' : jsonEncode('$at');

  @override
  Future<SitePage?> look() async {
    final at = await _storyAddress();
    if (at == null) return null;
    // What the site answered the page with comes before anything the
    // page says of itself.
    if (at.removeFragment() == _tooOften) return TooOften(wait: _wait);
    final gone = at.removeFragment() == _gone;
    final answer = await _ask(
      "typeof FicHoardPage==='undefined'?'':FicHoardPage.read(${_as(at)})",
    );
    // An answer is about the page that gave it: not about one gone to
    // while it was given.
    if (answer == null || await address() != at) return null;
    return switch (sitePageFrom(
      _standIns?.realIn(answer) ?? answer,
      address: at,
    )) {
      OtherPage(:final ofFic, :final forward) when gone => OtherPage(
        ofFic: ofFic,
        forward: forward,
        gone: true,
      ),
      final page => page,
    };
  }

  @override
  Future<Chapter?> chapter() async => (await chapterToKeep())?.chapter;

  @override
  Future<KeepableChapter?> chapterToKeep() async {
    final at = await _storyAddress();
    if (at == null) return null;
    final told = await _ask('FicHoardPage.chapter(${_as(at)})');
    if (told == null || await address() != at) return null;
    final answer = _standIns?.realIn(told) ?? told;
    final chapter = chapterFrom(answer, address: at);
    return chapter == null ? null : (answer: answer, chapter: chapter);
  }

  Future<Uri?> _storyAddress() async {
    final at = await address();
    return at != null && isStorySite(at) ? at : null;
  }

  /// What [expression] comes to in the page, where that is words.
  Future<String?> _ask(String expression) async {
    final Object result;
    try {
      result = await _web.runJavaScriptReturningResult(
        "(function(){try{return $expression}catch(e){return ''}})()",
      );
    } on PlatformException {
      return null;
    }
    if (result is! String) return null;
    // Android hands words back written as JSON, quotes and all; iOS as
    // they are. What is asked for here never begins with a quote itself.
    if (!result.startsWith('"')) return result;
    try {
      final words = jsonDecode(result);
      return words is String ? words : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> _do(String statement) async {
    try {
      await _web.runJavaScript('(function(){try{$statement}catch(e){}})()');
    } on PlatformException {
      // The page went meanwhile.
    }
  }

  @override
  Future<void> goTo(double fraction) async {
    if (!(fraction >= 0 && fraction <= 1)) return;
    await _do('FicHoardPage.goTo($fraction)');
  }

  @override
  Future<void> mark(Map<String, ListingMark> marks) =>
      _do('FicHoardPage.mark(${jsonEncode(jsonEncode(marks))})');

  @override
  Future<void> open(Uri address) async {
    if (!isStorySite(address)) return;
    await _setUp;
    await _web.loadRequest(_standIns?.shown(address) ?? address);
  }

  @override
  Future<void> replace(Uri address) async {
    if (!isStorySite(address)) return;
    final to = _standIns?.shown(address) ?? address;
    await _do('location.replace(${jsonEncode('$to')})');
  }

  @override
  Future<bool> back() async {
    if (!await _web.canGoBack()) return false;
    await _web.goBack();
    return true;
  }
}

/// The number Android knows the web view of [web] by, or null where it is
/// not Android's.
int? androidViewOf(WebViewController web) {
  final platform = web.platform;
  return platform is AndroidWebViewController
      ? platform.webViewIdentifier
      : null;
}

/// What makes a window on a fic site's pages on this device, or null where
/// there is no web view to make one of (a desktop).
Future<({SiteView view, Widget window}) Function()?> siteWindowHere({
  AssetBundle? from,
  StandIns? standIns,
}) async {
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return null;
  }
  final script = await (from ?? rootBundle).loadString('assets/reader-page.js');
  return () {
    final view = WebSiteView(script: script, standIns: standIns);
    return (view: view, window: view.window);
  };
}
