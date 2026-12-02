import 'package:fic_hoard/application/account/old_shell.dart';

/// What this app is on this device, for the screens that say so.
class AboutApp {
  const new({
    this.version,
    this.android = false,
    this.takesShares = false,
    this.reads = false,
    this.shell,
  });

  /// The app's version ("1.2.3"). Null where it is not known: a page in
  /// a browser is its server's, and has none of its own.
  final String? version;

  /// True for the Android app.
  final bool android;

  /// True when other apps can share a link to this one ("Add to Fic
  /// Hoard" in the phone's Share list).
  final bool takesShares;

  /// True when fics open inside the app, in its reader.
  final bool reads;

  /// The Android app before this one, when this app is a page shown
  /// inside it: that app chose the server, and can neither open a file
  /// nor save one.
  final OldShell? shell;
}
