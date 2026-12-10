import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// A phone's web view standing in for the real one: what the app asks of
/// it is kept, and a test makes it do what a page would.
class FakeWebPlatform extends WebViewPlatform {
  new();

  /// One put in the place of the phone's own.
  factory use() {
    final platform = FakeWebPlatform();
    WebViewPlatform.instance = platform;
    return platform;
  }

  /// The web view the app last made.
  late FakeWeb web;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => web = FakeWeb(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) => FakeNavigation(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => _FakeWindow(params);
}

class FakeNavigation extends PlatformNavigationDelegate {
  new(super.params) : super.implementation();

  NavigationRequestCallback? request;
  PageEventCallback? started;
  PageEventCallback? finished;
  HttpResponseErrorCallback? refused;

  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback on) async =>
      request = on;

  @override
  Future<void> setOnPageStarted(PageEventCallback on) async => started = on;

  @override
  Future<void> setOnPageFinished(PageEventCallback on) async => finished = on;

  @override
  Future<void> setOnHttpError(HttpResponseErrorCallback on) async =>
      refused = on;
}

class FakeWeb extends PlatformWebViewController {
  new(super.params) : super.implementation();

  FakeNavigation? navigation;
  JavaScriptMode? scripts;
  Color? background;
  Future<void> Function(JavaScriptAlertDialogRequest)? alert;
  Future<bool> Function(JavaScriptConfirmDialogRequest)? confirm;

  /// The pages loaded, the one showing last.
  final history = <String>[];

  /// Every script run in a page, in order.
  final ran = <String>[];

  /// What the page showing answers a script asked of it: as the phone
  /// hands it back.
  Object Function(String script) answers = (_) => '';

  /// True: pages opened from now on do not finish loading until
  /// [finish].
  bool slow = false;

  /// True: the page is gone, and a script cannot be run in it.
  bool gone = false;

  /// Called while a script is being answered: lets a test have the page
  /// change meanwhile.
  void Function()? whileAnswering;

  /// The page showing tries to go to [url], as a link pressed in it or a
  /// script of its own would. True: it was let.
  Future<bool> go(String url, {bool mainFrame = true}) async {
    final decision = await navigation!.request!(
      NavigationRequest(url: url, isMainFrame: mainFrame),
    );
    final let = decision == NavigationDecision.navigate;
    if (let && mainFrame) _show(url);
    return let;
  }

  /// The page showing finishes loading.
  void finish() => navigation?.finished?.call(history.last);

  /// The site answers what was asked of it at [url] (a page, or something
  /// a page loads) with [status], a refusal: said as Android's web view
  /// says it, with the address asked and the number, and nothing more.
  void refuse(String url, int status) => navigation?.refused?.call(
    HttpResponseError(
      request: WebResourceRequest(uri: Uri.parse(url)),
      response: WebResourceResponse(uri: null, statusCode: status),
    ),
  );

  void _show(String url) {
    history.add(url);
    navigation?.started?.call(url);
    if (!slow) finish();
  }

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async =>
      scripts = javaScriptMode;

  @override
  Future<void> setBackgroundColor(Color color) async => background = color;

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async => navigation = handler as FakeNavigation;

  @override
  Future<void> setOnJavaScriptAlertDialog(
    Future<void> Function(JavaScriptAlertDialogRequest request)
    onJavaScriptAlertDialog,
  ) async => alert = onJavaScriptAlertDialog;

  @override
  Future<void> setOnJavaScriptConfirmDialog(
    Future<bool> Function(JavaScriptConfirmDialogRequest request)
    onJavaScriptConfirmDialog,
  ) async => confirm = onJavaScriptConfirmDialog;

  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      _show('${params.uri}');

  @override
  Future<String?> currentUrl() async => history.lastOrNull;

  @override
  Future<bool> canGoBack() async => history.length > 1;

  @override
  Future<void> goBack() async {
    history.removeLast();
    _show(history.removeLast());
  }

  @override
  Future<void> runJavaScript(String javaScript) async {
    if (gone) throw PlatformException(code: 'gone');
    ran.add(javaScript);
  }

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    if (gone) throw PlatformException(code: 'gone');
    ran.add(javaScript);
    final answer = answers(javaScript);
    whileAnswering?.call();
    return answer;
  }
}

class _FakeWindow extends PlatformWebViewWidget {
  new(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.expand(key: Key('the web view'));
}
