import 'package:fic_hoard/application/account/session.dart';
import 'package:fic_hoard/application/app_store.dart';
import 'package:fic_hoard/application/updates/check_device.dart';
import 'package:fic_hoard/domain/hoard/entry.dart';
import 'package:fic_hoard/domain/updates/check_plan.dart';
import 'package:fic_hoard/domain/updates/check_record.dart';
import 'package:flutter/foundation.dart';

/// The reader's choice to have the phone check their fics for new chapters
/// while the app is closed, and what came of the last check. Off until
/// they turn it on. Kept on this phone.
class UpdateChecks extends ChangeNotifier {
  new({required this._store, required this._device});

  final AppStore _store;
  final CheckDevice _device;

  /// Has [device] check no more once [session]'s reader is signed out,
  /// however that is found out (a cold start included). Called before
  /// [session] first asks the server anything.
  static void belongTo(Session session, CheckDevice device) =>
      session.alsoForget(({required byServer}) => device.stop());

  bool get on => _on;
  bool _on = false;

  /// Whether it may check over mobile data too.
  bool get overMobile => _overMobile;
  bool _overMobile = false;

  /// Whether the phone lets the app notify. (True until it is known: a
  /// problem is not said before there is one.)
  bool get mayNotify => _mayNotify;
  bool _mayNotify = true;

  /// The last check. Null: there has been none.
  CheckRecord? get last => _last;
  CheckRecord? _last;

  Future<void> load() async {
    _on = await _store.read(StoreKey.checkFics) == 'on';
    _overMobile = await _store.read(StoreKey.checkOverMobile) == 'on';
    await look();
    // (Said at each start: a phone can lose what it was asked to do, and a
    // reader who signs in again has their choice back.)
    if (_on && !_disposed) await _device.keep(mobile: _overMobile);
  }

  /// Looks again at what may have changed while the app was not in front:
  /// a check may have run, and the phone's settings been changed.
  Future<void> look() async {
    _last = CheckRecord.fromJson(await _store.read(StoreKey.lastCheck));
    if (_on) _mayNotify = await _device.mayNotify();
    _changed();
  }

  /// Turned on, the phone asks at that moment whether the app may notify.
  /// Where it may not, the checks are made all the same: what is new is on
  /// Home.
  Future<void> choose({required bool on}) async {
    _on = on;
    _changed();
    await _store.write(StoreKey.checkFics, on ? 'on' : null);
    _shown = null;
    if (!on) return await _device.stop();
    await _device.keep(mobile: _overMobile);
    _mayNotify = await _device.askToNotify();
    _changed();
  }

  Future<void> chooseMobile({required bool on}) async {
    _overMobile = on;
    _changed();
    await _store.write(StoreKey.checkOverMobile, on ? 'on' : null);
    if (_on) await _device.keep(mobile: on);
  }

  /// Home shows the reader the news in [entries]: they have been told, and
  /// no notification tells them again.
  Future<void> shown(List<Entry> entries) async {
    if (!_on || identical(entries, _shown)) return;
    _shown = entries;
    final kept = await _device.told();
    final now = Told.of(entries);
    final all = (Told.fromJson(kept)?.and(now) ?? now).toJson();
    if (all != kept) await _device.remember(all, after: kept);
  }

  List<Entry>? _shown;

  Future<void> openNotifySettings() => _device.openNotifySettings();

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
