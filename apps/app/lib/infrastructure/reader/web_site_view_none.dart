import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/infrastructure/reader/stand_ins.dart';
import 'package:flutter/widgets.dart';

/// In a browser there is no window on a fic site's pages to be had: one
/// site's page is not let look into another's.
Future<({SiteView view, Widget window}) Function()?> siteWindowHere({
  StandIns? standIns,
}) async => null;
