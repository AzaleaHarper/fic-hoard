import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';

/// Where the app keeps no fics for reading offline (a browser).
Future<OfflineDevice?> offlineHere({
  required SiteView Function()? window,
  SitePacer? pacer,
}) async => null;
