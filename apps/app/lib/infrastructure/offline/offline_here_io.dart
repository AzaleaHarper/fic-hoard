import 'dart:async';

import 'package:fic_hoard/application/offline/chapter_fetcher.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/infrastructure/offline/device_files.dart';
import 'package:fic_hoard/infrastructure/offline/file_copy_store.dart';
import 'package:fic_hoard/infrastructure/offline/offline_site_view.dart';
import 'package:flutter/foundation.dart';

/// On an Android phone: fics downloaded into the app's own folder, read
/// out of sight in windows of their own ([window] makes one), and what is
/// kept read in their place when there is no connection.
Future<OfflineDevice?> offlineHere({
  required SiteView Function()? window,
  SitePacer? pacer,
}) async {
  if (window == null || defaultTargetPlatform != TargetPlatform.android) {
    return null;
  }
  final store = FileCopyStore(appFolderHere);
  final downloads = Downloads(
    store,
    HiddenChapterFetcher(window, pacer: pacer),
  );
  unawaited(downloads.load());
  return OfflineDevice(
    downloads: downloads,
    store: store,
    online: onlineHere,
    onWifi: unmeteredHere,
    openCopy: (copy, {start = 1}) => OfflineSiteView(store, copy, start: start),
    readKept: (copy, here) => readKept(store, copy, here),
    saveBytes: saveBytesHere,
  );
}
