import 'dart:convert';

import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/domain/reader/text_look.dart';
import 'package:flutter/foundation.dart';

/// How the reader has the reader view set, kept on the device: the look
/// of the text, and whether a chapter opens in the reader view or as the
/// site's own page.
class ReaderSettings extends ChangeNotifier {
  new _(this._store, this._look, this._prefersReaderView);

  /// What [store] has kept; the usual where it has kept nothing, or
  /// something that cannot be read.
  static Future<ReaderSettings> load(AppStore store) async {
    var look = const TextLook();
    try {
      final kept = jsonDecode(await store.read(StoreKey.readerLook) ?? '');
      if (kept is Map<String, dynamic>) look = TextLook.fromJson(kept);
    } on FormatException {
      // Nothing kept, or not what this keeps: the usual.
    }
    final view = await store.read(StoreKey.readerView);
    final hint = await store.read(StoreKey.menuHint);
    return ReaderSettings._(store, look, view != 'site')
      .._menuHinted = hint != null;
  }

  final AppStore _store;

  TextLook get look => _look;
  TextLook _look;

  /// True: a chapter opens in the reader view. False: as its site shows
  /// it.
  bool get prefersReaderView => _prefersReaderView;
  bool _prefersReaderView;

  /// True once the reader has been told that touching the page brings the
  /// menu: it is said once on a device.
  bool get menuHinted => _menuHinted;
  var _menuHinted = false;

  /// The reader has been told it. (Nothing to redraw: only kept.)
  void hintedMenu() {
    if (_menuHinted) return;
    _menuHinted = true;
    _write(StoreKey.menuHint, 'shown');
  }

  /// Completes when the last change has been kept.
  Future<void> get kept => _kept;
  Future<void> _kept = Future.value();

  set look(TextLook to) {
    if (to == _look) return;
    _look = to;
    _keep(StoreKey.readerLook, jsonEncode(to.toJson()));
  }

  set prefersReaderView(bool to) {
    if (to == _prefersReaderView) return;
    _prefersReaderView = to;
    _keep(StoreKey.readerView, to ? null : 'site');
  }

  void _keep(StoreKey key, String? value) {
    notifyListeners();
    _write(key, value);
  }

  // One after another: the last change is the one that stays kept. A
  // write the device refuses (it has no room left) is that one change not
  // kept, and no more: it holds while the app is open, and the next
  // change is written all the same.
  void _write(StoreKey key, String? value) {
    _kept = _kept.then((_) async {
      try {
        await _store.write(key, value);
      } on Object {
        // (Nothing more to do with it: see above.)
      }
    });
  }
}
