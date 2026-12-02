import 'package:fic_hoard/application/account/old_web_app.dart';

/// Not in a browser: there is nothing a browser kept.
BrowserKept? browserKept() => null;

/// Not in a browser: the device's own secure storage is there.
bool browserIsSecure() => true;
