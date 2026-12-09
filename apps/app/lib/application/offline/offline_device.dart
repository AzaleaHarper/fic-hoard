import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/application/reader/site_view.dart';
import 'package:fic_hoard/domain/offline/kept_copy.dart';
import 'package:fic_hoard/domain/reader/chapter.dart';

/// Saves [bytes] as a file called [name], of the kind [type], where the
/// reader chooses. False: they chose not to.
typedef SaveBytes = Future<bool> Function({
  required String name,
  required List<int> bytes,
  required String type,
});

/// What a phone that keeps fics for reading offline gives the app: the
/// fics downloaded, where their text is kept, and what it can tell of its
/// connection. (A browser keeps none.)
class OfflineDevice {
  const new({
    required this.downloads,
    required this.store,
    required this.online,
    required this.onWifi,
    required this.openCopy,
    required this.readKept,
    this.saveBytes,
  });

  final Downloads downloads;
  final CopyStore store;

  /// Whether the phone is on a connection now.
  final Future<bool> Function() online;

  /// Whether it is on one that costs nothing to use (Wi-Fi, as a rule):
  /// what downloads kept up to date by themselves wait for.
  final Future<bool> Function() onWifi;

  /// The reader's window on a downloaded fic, in place of its site: an
  /// address that does not say which chapter opens chapter `start`.
  final SiteView Function(KeptCopy copy, {int start}) openCopy;

  /// Chapter `here` of a downloaded fic, as the app draws it. Null: it is
  /// not kept.
  final Future<Chapter?> Function(KeptCopy copy, int here) readKept;

  /// Saves a file of bytes (an EPUB) where the reader chooses. Null: the
  /// phone cannot.
  final SaveBytes? saveBytes;

  /// Makes the fics downloaded [session]'s reader's own: they go from the
  /// phone whenever that reader is signed out, however it is found out (a
  /// cold start included). Called before [session] first asks the server
  /// anything.
  void belongsTo(Session session) =>
      session.alsoForget(({required byServer}) => downloads.forgetAll());
}
