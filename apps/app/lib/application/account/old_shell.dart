import 'package:fic_hoard/application/account/session.dart';

/// The Android app before this one, where this app is a page shown
/// inside it: that app was a window onto its server's pages, with a
/// reader of its own beside them. A phone that still has it shows this
/// app in that window until it is updated, and nothing it did is lost
/// meanwhile.
abstract interface class OldShell {
  /// Its version ("0.13.0").
  String get version;

  /// The server it was told to show.
  String get server;

  /// True when it has a reader: that reader keeps the reader's place,
  /// and has to be told who is signed in to do it.
  bool get reads;

  /// Tells its reader who is signed in, by their sign-in. Null: nobody.
  void signedIn(String? token);

  /// Has it forget its server and ask for another.
  void changeServer();
}

/// Keeps [shell] told who is signed in to [session], from now on. What
/// is returned stops it.
void Function() tellOldShell(Session session, OldShell shell) {
  String? told;
  var first = true;
  void tell() {
    // Signed in is a sign-in the server has said is somebody's.
    final token = session.account == null ? null : session.api?.token;
    if (!first && token == told) return;
    first = false;
    told = token;
    try {
      shell.signedIn(token);
    } on Object {
      // (One without a reader has nobody to tell.)
    }
  }

  tell();
  session.addListener(tell);
  return () => session.removeListener(tell);
}
