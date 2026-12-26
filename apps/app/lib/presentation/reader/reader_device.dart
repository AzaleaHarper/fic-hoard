import 'package:fic_hoard/application/discover/site_lister.dart';
import 'package:fic_hoard/application/offline/offline_device.dart';
import 'package:fic_hoard/application/reader/site_pacer.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/application/updates/check_device.dart';
import 'package:fic_hoard/domain/reader/web_view_part.dart';
import 'package:fic_hoard/presentation/shared/attempt.dart';
import 'package:flutter/widgets.dart';

/// Says when the reader has been closed: what was read in it is news to
/// the screens it was opened over.
class ReaderClosed extends ChangeNotifier {
  var _over = false;

  /// Says a reader has just been closed. (Nothing, once the app itself
  /// is: the last reader may close with it.)
  void closed() {
    if (!_over) notifyListeners();
  }

  @override
  void dispose() {
    _over = true;
    super.dispose();
  }
}

/// A fic site's page inside the app: what is asked of it, and what puts
/// it on screen.
typedef SiteWindow = ({SiteView view, Widget window});

/// What a device that can show a fic site's page inside the app gives the
/// reader. A browser cannot (one site's page is not let look into
/// another's), and there the app has no reader: a fic opens in a tab.
class ReaderDevice {
  const new({
    required this.openSite,
    required this.openOutside,
    required this.openInBrowser,
    this.webView,
    this.lister,
    this.offline,
    this.pacer,
    this.checks,
  });

  /// Makes a window for a site's pages: one for each time the reader is
  /// opened.
  final SiteWindow Function() openSite;

  /// Opens an address that is not a fic site's, in whatever on the device
  /// opens such addresses.
  final OpenLink openOutside;

  /// Opens a fic site's page in the device's browser: not in this app,
  /// even where it is the one set to open such links.
  final OpenLink openInBrowser;

  /// What shows a site's page inside the app on this device, where that
  /// is a part of the device with a version of its own (Android's), asked
  /// each time a fic is opened: it may have been updated since. Null: it
  /// is not such a part.
  final Future<WebViewPart?> Function()? webView;

  /// What reads a site's search out of sight, for Browse to search the
  /// sites with the catalogue. Null: the device does not.
  final SiteLister? lister;

  /// Fics downloaded for reading where there is no connection. Null: the
  /// device keeps none.
  final OfflineDevice? offline;

  /// What keeps the pages asked of one site apart, whoever asks for them:
  /// the one [lister] and [offline] ask through, for a list the reader
  /// has gone through by itself to ask through too. Null: nothing else
  /// asks the sites here.
  final SitePacer? pacer;

  /// What checks the reader's fics for new chapters while the app is
  /// closed. Null: the device does not.
  final CheckDevice? checks;
}
