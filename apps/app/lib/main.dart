import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/application/account/old_android_app.dart';
import 'package:fic_hoard/application/account/old_shell.dart';
import 'package:fic_hoard/application/account/old_web_app.dart';
import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/infrastructure/api_client.dart';
import 'package:fic_hoard/infrastructure/browser_kept_stub.dart'
    if (dart.library.js_interop) 'package:fic_hoard/infrastructure/browser_kept_web.dart';
import 'package:fic_hoard/infrastructure/device_links.dart';
import 'package:fic_hoard/infrastructure/device_old_app.dart';
import 'package:fic_hoard/infrastructure/device_shares.dart';
import 'package:fic_hoard/infrastructure/device_store.dart';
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
  // Fics downloaded are one reader's own: they go whenever that reader is
  // signed out, however it is found out, a cold start included. So this is
  // in place before the session first asks the server anything.
  offline?.belongsTo(session);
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
