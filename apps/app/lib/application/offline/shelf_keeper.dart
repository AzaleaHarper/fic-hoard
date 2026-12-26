import 'dart:async';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/offline/downloads.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:flutter/foundation.dart';

/// The reader's choice to keep their Reading shelf downloaded: every fic on
/// it is downloaded, and its new chapters as they are posted, on Wi-Fi, and
/// over mobile data only where they chose that too. Kept on this phone, as
/// the downloads are.
class ShelfKeeper extends ChangeNotifier {
  new({
    required this._store,
    required this._downloads,
    required this._onWifi,
    required this._online,
    this._now = DateTime.now,
    this.every = const Duration(minutes: 15),
  });

  final AppStore _store;
  final Downloads _downloads;
  final Future<bool> Function() _onWifi;
  final Future<bool> Function() _online;
  final DateTime Function() _now;

  /// How long after one look at the shelf the next is taken, unless what
  /// is on it changed: a site is not asked over and over for a chapter it
  /// has not posted yet.
  final Duration every;

  bool get on => _on;
  bool _on = false;

  /// Whether it may be over mobile data too.
  bool get overMobile => _overMobile;
  bool _overMobile = false;

  DateTime? _looked;
  Set<String> _seen = const {};

  Future<void> load() async {
    final on = await _store.read(StoreKey.keepReading) == 'on';
    final overMobile = await _store.read(StoreKey.downloadOverMobile) == 'on';
    if (_disposed) return;
    _on = on;
    _overMobile = overMobile;
    notifyListeners();
  }

  Future<void> choose({required bool on}) async {
    _on = on;
    _looked = null;
    notifyListeners();
    await _store.write(StoreKey.keepReading, on ? 'on' : null);
  }

  Future<void> chooseMobile({required bool on}) async {
    _overMobile = on;
    _looked = null;
    notifyListeners();
    await _store.write(StoreKey.downloadOverMobile, on ? 'on' : null);
  }

  Future<bool> _mayDownload() async =>
      await _onWifi() || _overMobile && await _online();

  /// Looks at the shelf as it is now ([entries], the whole hoard): what is
  /// on Reading and not downloaded, or has new chapters, is downloaded,
  /// where the phone is on a connection it may use for it.
  Future<void> look(Iterable<Entry>? entries) async {
    if (!_on || entries == null) return;
    final reading = [
      for (final entry in entries)
        if (entry.status == Shelf.reading) entry,
    ];
    final now = _now();
    final seen = {for (final e in reading) '${e.key} ${e.work.chaptersPosted}'};
    final last = _looked;
    if (last != null &&
        now.difference(last) < every &&
        setEquals(seen, _seen)) {
      return;
    }
    // (Ended while it waited to hear: the reader signed out, and nothing
    // of theirs is downloaded after that.)
    if (!await _mayDownload() || _disposed) return;
    _looked = now;
    _seen = seen;
    _downloads.keepUpToDate(reading);
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
