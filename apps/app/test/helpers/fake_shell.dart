import 'package:fic_hoard/application/account/old_shell.dart';

/// The Android app before this one, as a page shown inside it finds it.
class FakeShell implements OldShell {
  new({this.reads = true, this.refuses = false});

  @override
  final String version = '0.13.0';

  @override
  final String server = 'https://hoard.example';

  @override
  final bool reads;

  /// True for one that throws when told who is signed in.
  final bool refuses;

  /// Every sign-in it was told, in order. Null: nobody.
  final told = <String?>[];

  /// How many times it was asked to choose another server.
  int changed = 0;

  @override
  void signedIn(String? token) {
    if (refuses) throw StateError('no reader here');
    told.add(token);
  }

  @override
  void changeServer() => changed++;
}
