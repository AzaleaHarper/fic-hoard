import 'dart:async';

import 'package:fic_hoard/app.dart';
import 'package:fic_hoard/core/api/api_client.dart';
import 'package:fic_hoard/core/app_store.dart';
import 'package:fic_hoard/core/pick_file.dart';
import 'package:fic_hoard/core/save_file.dart';
import 'package:fic_hoard/core/session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // In a browser: plain addresses (/hoard, not /#/hoard), and the page
  // described to screen readers from the start. A browser draws a Flutter
  // app as a picture; that description is what makes it a page to anything
  // that cannot see the picture.
  usePathUrlStrategy();
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  final session = Session(
    store: DeviceStore(),
    connect: (server) => ApiClient(server: server),
    // In a browser the app is a page of its server: that server, always.
    home: kIsWeb ? Uri.parse(Uri.base.origin) : null,
  );
  unawaited(session.start());
  runApp(
    FicHoardApp(
      session: session,
      // A fic opens on its own site: in the browser, or the site's app.
      openLink: (address) =>
          launchUrl(address, mode: LaunchMode.externalApplication),
      pickFile: pickListFile,
      saveFile: saveFileHere(),
    ),
  );
}
