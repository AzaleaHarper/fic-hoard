import 'package:fic_hoard/app.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // In a browser: plain addresses (/hoard, not /#/hoard), and the page
  // described to screen readers from the start. A browser draws a Flutter
  // app as a picture; that description is what makes it a page to anything
  // that cannot see the picture.
  usePathUrlStrategy();
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  runApp(const FicHoardApp());
}
