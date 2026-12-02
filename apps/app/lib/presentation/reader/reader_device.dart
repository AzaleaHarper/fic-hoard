import 'package:fic_hoard/application/reader/site_view.dart';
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
}
