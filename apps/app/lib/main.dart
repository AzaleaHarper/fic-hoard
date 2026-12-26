import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/old_android_app.dart';
import 'package:fic_hoard/application/account/old_shell.dart';
import 'package:fic_hoard/application/account/old_web_app.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/hoard_api.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/application/updates/fic_check.dart';
import 'package:fic_hoard/application/updates/fic_reader.dart';
import 'package:fic_hoard/application/updates/update_checks.dart';
import 'package:fic_hoard/generated/app_localizations.dart';
import 'package:fic_hoard/infrastructure/api_client.dart';
import 'package:fic_hoard/infrastructure/browser_kept_stub.dart'
    if (dart.library.js_interop) 'package:fic_hoard/infrastructure/browser_kept_web.dart';
import 'package:fic_hoard/infrastructure/device_checks.dart';
import 'package:fic_hoard/infrastructure/device_links.dart';
import 'package:fic_hoard/infrastructure/device_old_app.dart';
import 'package:fic_hoard/infrastructure/device_shares.dart';
import 'package:fic_hoard/infrastructure/device_store.dart';
import 'package:fic_hoard/infrastructure/offline/device_files.dart';
import 'package:fic_hoard/infrastructure/offline/offline_here.dart'
    if (dart.library.io) 'package:fic_hoard/infrastructure/offline/offline_here_io.dart';
import 'package:fic_hoard/infrastructure/old_shell_stub.dart'
    if (dart.library.js_interop) 'package:fic_hoard/infrastructure/old_shell_web.dart';
import 'package:fic_hoard/infrastructure/pick_file.dart';
import 'package:fic_hoard/infrastructure/reader/stand_ins.dart';
import 'package:fic_hoard/infrastructure/reader/web_site_view_none.dart'
    if (dart.library.io) 'package:fic_hoard/infrastructure/reader/web_site_view.dart';
import 'package:fic_hoard/infrastructure/reader/web_view_part_here.dart';
import 'package:fic_hoard/infrastructure/real_links.dart';
import 'package:fic_hoard/infrastructure/save_file.dart';
import 'package:fic_hoard/presentation/reader/reader_device.dart';
import 'package:fic_hoard/presentation/updates/news_notice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // In a browser: plain addresses (/hoard, not /#/hoard), and the page
  // described to screen readers from the start. A browser draws a Flutter
  // app as a picture; that description is what makes it a page to anything
  // that cannot see the picture.
  usePathUrlStrategy();
  // The app's own tests on a device show it invented pages in place of
  // the fic sites' (`--dart-define=STAND_INS=…`). The app people install
  // is built without that: there, a fic site is the fic site.
  final standIns = kReleaseMode
      ? null
      : StandIns.from(const String.fromEnvironment('STAND_INS'));
  // (A build made to be looked at from outside the app, through what the
  // phone is told is on the screen, tells it from the start, as a browser
  // is told: `--dart-define=SCREEN_DESCRIBED=true`, never in the app
  // people install.)
  if (kIsWeb ||
      (!kReleaseMode && const bool.fromEnvironment('SCREEN_DESCRIBED'))) {
    SemanticsBinding.instance.ensureSemantics();
  }
  final store = DeviceStore(plain: kIsWeb && !browserIsSecure());
  // Someone who used the web app before this one stays signed in.
  final browser = browserKept();
  if (browser != null) await adoptOldWebApp(store, browser);
  // And so does someone whose phone had the Android app before this one.
  final before = oldAppHere();
  if (before != null) await adoptOldAndroidApp(store, before);
  final session = Session(
    store: store,
    connect: (server) => ApiClient(server: server, readingIn: readingInHere()),
    // In a browser the app is a page of its server: that server, always.
    home: kIsWeb ? Uri.parse(Uri.base.origin) : null,
  );
  // A phone that still has the Android app before this one shows this
  // page inside it: its reader is kept told who is signed in.
  final shell = oldShellHere();
  if (shell != null) tellOldShell(session, shell);
  // Whatever on the device opens such an address: the browser, a site's
  // own app, the mail.
  Future<void> outside(Uri address) async {
    final opened = await launchUrl(
      address,
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      throw PlatformException(code: 'nothing_opens', message: '$address');
    }
  }

  // The app's own version: a page in a browser has none (it is its
  // server's), and a device that will not say is not asked twice.
  String? version;
  if (!kIsWeb) {
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } on Object {
      version = null;
    }
  }
  final site = await siteWindowHere(standIns: standIns);
  // Fics downloaded for reading where there is no connection: read out of
  // sight in windows of their own, as Browse reads the sites.
  // (Whatever reads a site out of sight keeps its pages apart by this.)
  final pacer = SitePacer();
  final offline = await offlineHere(
    window: site == null ? null : () => site().view,
    pacer: pacer,
  );
  // On Android the phone can check the reader's fics for new chapters while
  // the app is closed. It asks the app itself while that is open: what it
  // reads is then kept apart from whatever else the app asks the sites.
  final checks = site == null ? null : checksHere();
  checks?.checkWith(() {
    final api = session.stage == SessionStage.signedIn ? session.api : null;
    return api == null
        ? null
        : _check(
            api,
            store: store,
            device: checks,
            window: () => site!().view,
            pacer: pacer,
          );
  });
  // Fics downloaded are one reader's own: they go whenever that reader is
  // signed out, however it is found out, a cold start included. So this is
  // in place before the session first asks the server anything.
  offline?.belongsTo(session);
  if (checks != null) UpdateChecks.belongTo(session, checks);
  unawaited(session.start());
  final links = openedLinksHere();
  runApp(
    FicHoardApp(
      session: session,
      // A fic opens on its own site: in the reader on a phone, and in a
      // tab of the browser where the app is a page itself.
      openLink: outside,
      // In a browser every link is a link like any other on the web.
      links: kIsWeb ? realLink : null,
      version: version,
      reader: site == null
          ? null
          : ReaderDevice(
              openSite: site,
              openOutside: outside,
              // On Android the phone's browser is asked for by name: the
              // reader may have set this app to open a fic site's links.
              openInBrowser: links?.openInBrowser ?? outside,
              // On Android, what shows a site's page is a part of the
              // phone that can be too old to read one with.
              webView: webViewPartHere,
              // Windows of their own, never shown, for Browse to read the
              // sites' searches in.
              lister: HiddenSiteLister(
                () => site().view,
                webView: webViewPartHere,
                pacer: pacer,
              ),
              offline: offline,
              pacer: pacer,
              checks: checks,
            ),
      openedLinks: links,
      pickFile: pickListFile,
      // (The window the old Android app shows a page in can neither
      // open a file nor save one.)
      saveFile: shell == null ? saveFileHere() : null,
      oldShell: shell,
      sharedLinks: sharedLinksHere(),
    ),
  );
}

/// One check of the reader's fics on [server] for new chapters.
FicCheck _check(
  HoardApi server, {
  required AppStore store,
  required DeviceChecks device,
  required SiteView Function() window,
  required SitePacer pacer,
}) => FicCheck(
  fics: server,
  catalogue: server,
  store: store,
  device: device,
  reader: HiddenFicReader(window, pacer: pacer, webView: webViewPartHere),
  online: onlineHere,
  // (In the phone's language, where the app has it.)
  words: (news) => newsNotice(
    lookupAppLocalizations(
      basicLocaleListResolution(
        PlatformDispatcher.instance.locales,
        AppLocalizations.supportedLocales,
      ),
    ),
    news,
  ),
);

/// What the phone runs when a check is due and the app is not open: the
/// check, with nothing shown. (Started by `Checks.kt`, by this name.)
@pragma('vm:entry-point')
Future<void> checkWhileClosed() async {
  WidgetsFlutterBinding.ensureInitialized();
  CheckEnd? how;
  try {
    how = await _checkNow();
  } finally {
    await DeviceChecks.ended(how);
  }
}

Future<CheckEnd?> _checkNow() async {
  final store = DeviceStore();
  final kept = await store.read(StoreKey.server);
  final server = kept == null ? null : Uri.tryParse(kept);
  final token = await store.read(StoreKey.token);
  if (server == null || token == null) return CheckEnd.signedOut;
  final site = await siteWindowHere(
    standIns: kReleaseMode
        ? null
        : StandIns.from(const String.fromEnvironment('STAND_INS')),
  );
  if (site == null) return null;
  return await _check(
    ApiClient(server: server, token: token, readingIn: readingInHere()),
    store: store,
    device: DeviceChecks(),
    window: () => site().view,
    pacer: SitePacer(),
  ).run();
}
